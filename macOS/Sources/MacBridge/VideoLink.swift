import CoreMedia
import Foundation
import Network
import Security

/// One reserved raw/encoded frame until the receiver acknowledges decoder input.
/// A reused deadline source bounds stalls without polling or per-frame tasks.
final class VideoLink: @unchecked Sendable {
    private let queue = DispatchQueue(label: "local.macbridge.video-network", qos: .userInitiated)
    private let lock = NSLock()
    let collectTimings: Bool
    private let hello: Data
    private let deadline: DispatchSourceTimer
    private var connection: NWConnection?
    private var continuation: CheckedContinuation<Void, any Error>?
    private var drained: CheckedContinuation<Void, Never>?
    private var verified = false
    private var ready = false
    private var closed = false
    private var failure: String?
    private var failureDiagnostic: VideoFailureDiagnostic?
    private var sendCompletedSequence: UInt64?
    private var sendCompletedAt: UInt64?
    private var creditHandler: (@Sendable () -> Void)?
    private var reservation: UInt64?
    private var nextReservation: UInt64 = 0
    private var deadlineNanoseconds: UInt64 = 0
    private var pending: (sequence: UInt64, bytes: Int, sentAt: UInt64, mediaTime: Double)?
    private var sequence: UInt64 = 0
    private var origin = CMTime.invalid
    private var sent = 0
    private var sentBytes = 0
    private var reservedAt: UInt64 = 0
    private var firstReservedAt: UInt64 = 0
    private var lastAcknowledgedAt: UInt64 = 0
    private var lastMediaTime = 0.0
    private var packetTiming = DurationAccumulator()
    private var sendTiming = DurationAccumulator()
    private var acknowledgementTiming = DurationAccumulator()
    private var cycleTiming = DurationAccumulator()
    var hasReservedFrame: Bool { lock.withLock { reservation != nil && !closed } }
    func setCreditHandler(_ handler: @escaping @Sendable () -> Void) { lock.withLock { creditHandler = handler } }
    var failureMessage: String? { lock.withLock { failure } }
    var statistics: VideoTransferStatistics { lock.withLock {
        let active = lastAcknowledgedAt > firstReservedAt && firstReservedAt > 0
            ? Double(lastAcknowledgedAt - firstReservedAt) / 1_000_000_000 : 0
        return VideoTransferStatistics(frames: sent, bytes: sentBytes, activeSeconds: active,
            acknowledgedFramesPerSecond: active > 0 ? Double(sent) / active : 0,
            mediaSpanSeconds: lastMediaTime,
            mediaFramesPerSecond: lastMediaTime > 0 ? Double(max(0, sent - 1)) / lastMediaTime : 0,
            packetPreparation: packetTiming.snapshot, sendProcessing: sendTiming.snapshot, acknowledgementRoundTrip: acknowledgementTiming.snapshot,
            reservationCycle: cycleTiming.snapshot, failureDiagnostic: failureDiagnostic)
    } }

    init(options: ReceiverProbeOptions, identity: SecIdentity, frameRate: Int = 60, collectTimings: Bool = false) throws {
        self.collectTimings = collectTimings
        hello = try VideoPacket.hello(frameRate: frameRate)
        guard let local = sec_identity_create(identity) else { throw ProbeFailure(L10n.s("The Mac TLS identity could not be used.")) }
        deadline = DispatchSource.makeTimerSource(queue: queue)
        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tls.securityProtocolOptions, local)
        sec_protocol_options_set_tls_resumption_enabled(tls.securityProtocolOptions, false)
        sec_protocol_options_set_min_tls_protocol_version(tls.securityProtocolOptions, .TLSv12)
        sec_protocol_options_set_tls_server_name(tls.securityProtocolOptions, "macbridge.receiver.local")
        sec_protocol_options_set_verify_block(tls.securityProtocolOptions, { [weak self] _, trust, done in
            guard let self else { done(false); return }
            let error = PinnedTLS.verify(trust, fingerprint: options.fingerprint, name: "macbridge.receiver.local")
            lock.withLock { verified = error == nil; if let error { failure = error.message } }
            done(error == nil)
        }, queue)
        connection = NWConnection(host: NWEndpoint.Host(options.host), port: NWEndpoint.Port(rawValue: options.port)!,
                                  using: NWParameters(tls: tls, tcp: Self.tcpOptions()))
        deadline.schedule(deadline: .distantFuture)
        deadline.setEventHandler { [weak self] in
            guard let self, lock.withLock({ !closed && pending != nil && DispatchTime.now().uptimeNanoseconds >= deadlineNanoseconds }) else { return }
            fail(L10n.s("Windows did not acknowledge the frame in time; streaming was stopped."), timeoutObservedAt: DispatchTime.now().uptimeNanoseconds)
        }
        deadline.resume()
    }

    private static func tcpOptions() -> NWProtocolTCP.Options {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 10
        tcp.keepaliveInterval = 5
        tcp.keepaliveCount = 3
        return tcp
    }

    func connect() async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (pending: CheckedContinuation<Void, any Error>) in
                queue.async { [self] in
                    guard !lock.withLock({ closed }) else { pending.resume(throwing: CancellationError()); return }
                    continuation = pending
                    connection?.stateUpdateHandler = { [weak self] state in
                        guard let self else { return }
                        switch state {
                        case .ready:
                            connection?.send(content: hello, completion: .contentProcessed { [weak self] error in
                                guard let self else { return }
                                if let error { fail(error.localizedDescription) } else { receiveReady() }
                            })
                        case .failed(let error): fail(error.localizedDescription)
                        case .cancelled: finishConnect(.failure(CancellationError()))
                        default: break
                        }
                    }
                    connection?.start(queue: queue)
                    queue.asyncAfter(deadline: .now() + 10) { [weak self] in
                        guard let self, continuation != nil else { return }
                        fail(L10n.s("The video connection was not ready within 10 seconds."))
                    }
                }
            }
        } onCancel: { self.close() }
    }

    private func receiveReady() {
        connection?.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, _, error in
            guard let self else { return }
            guard error == nil, data == Data("MBV1".utf8), lock.withLock({ verified && !closed }) else {
                fail(error?.localizedDescription ?? L10n.s("The Windows video receiver is not ready.")); return
            }
            lock.withLock { ready = true }
            finishConnect(.success(()))
            receiveAcknowledgement()
        }
    }

    func reserveFrame() -> UInt64? {
        lock.withLock {
            guard ready, !closed, reservation == nil else { return nil }
            nextReservation += 1
            reservation = nextReservation
            if collectTimings {
                reservedAt = DispatchTime.now().uptimeNanoseconds
                if firstReservedAt == 0 { firstReservedAt = reservedAt }
            }
            return nextReservation
        }
    }
    func releaseFrame(_ ticket: UInt64) {
        lock.withLock { if reservation == ticket, pending == nil { reservation = nil } }
    }
    func submit(_ sample: CMSampleBuffer, ticket: UInt64) {
        do {
            let packet: (data: Data, sequence: UInt64)? = try lock.withLock {
                guard ready, !closed, reservation == ticket, pending == nil else { return nil }
                if !origin.isNumeric { origin = sample.presentationTimeStamp }
                let preparationStart = collectTimings ? DispatchTime.now().uptimeNanoseconds : 0
                let packet = try VideoPacket.encode(sample, sequence: sequence, origin: origin)
                let sentAt = DispatchTime.now()
                let mediaTime = collectTimings ? CMTimeGetSeconds(CMTimeSubtract(sample.presentationTimeStamp, origin)) : 0
                pending = (sequence, packet.count, sentAt.uptimeNanoseconds, mediaTime)
                if collectTimings { packetTiming.record(nanoseconds: sentAt.uptimeNanoseconds - preparationStart) }
                // First decode can warm up the driver. Subsequent frames are bounded.
                // Resize/presentation transitions can exceed a frame interval. Keep
                // one credit, but allow a bounded UI/driver stall before disconnecting.
                let due = sentAt + (sequence == 0 ? DispatchTimeInterval.seconds(2) : .seconds(1))
                deadlineNanoseconds = due.uptimeNanoseconds
                deadline.schedule(deadline: due)
                let submittedSequence = sequence
                sequence += 1
                return (packet, submittedSequence)
            }
            if let packet {
                let startedAt = collectTimings ? DispatchTime.now().uptimeNanoseconds : 0
                connection?.send(content: packet.data, completion: .contentProcessed { [weak self] error in
                    guard let self else { return }
                    if collectTimings {
                        let completedAt = DispatchTime.now().uptimeNanoseconds
                        lock.withLock {
                            sendTiming.record(nanoseconds: completedAt - startedAt)
                            if error == nil, self.pending?.sequence == packet.sequence {
                                sendCompletedSequence = packet.sequence; sendCompletedAt = completedAt
                            }
                        }
                    }
                    if let error { fail(error.localizedDescription) }
                })
            }
        } catch { fail(error.localizedDescription) }
    }

    private func receiveAcknowledgement() {
        connection?.receive(minimumIncompleteLength: 12, maximumLength: 12) { [weak self] data, _, _, error in
            guard let self, !lock.withLock({ closed }) else { return }
            guard error == nil, let data, data.count == 12, data.prefix(4) == Data("MBA1".utf8) else {
                fail(error?.localizedDescription ?? L10n.s("Windows closed the video connection or sent an invalid acknowledgement.")); return
            }
            let acknowledged = data.dropFirst(4).reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }
            let accepted = lock.withLock {
                guard let pending, pending.sequence == acknowledged else { return false }
                sent += 1; sentBytes += pending.bytes
                if collectTimings {
                    let now = DispatchTime.now().uptimeNanoseconds
                    acknowledgementTiming.record(nanoseconds: now - pending.sentAt)
                    cycleTiming.record(nanoseconds: now - reservedAt)
                    lastAcknowledgedAt = now
                    lastMediaTime = pending.mediaTime
                }
                self.pending = nil; reservation = nil; deadlineNanoseconds = 0
                deadline.schedule(deadline: .distantFuture)
                return true
            }
            guard accepted else { fail(L10n.s("Invalid video frame acknowledgement sequence.")); return }
            if let drained { self.drained = nil; close(); drained.resume() }
            else {
                receiveAcknowledgement()
                let handler = lock.withLock { creditHandler }
                handler?()
            }
        }
    }

    func finish() async {
        await withCheckedContinuation { pending in
            queue.async { [self] in
                if lock.withLock({ self.pending == nil || closed }) { close(); pending.resume() }
                else { drained = pending }
            }
        }
    }
    private func fail(_ message: String, timeoutObservedAt: UInt64? = nil) {
        lock.withLock {
            if !closed, failure == nil {
                failure = message
                if collectTimings, let pending {
                    failureDiagnostic = VideoFailureDiagnostic(sequence: pending.sequence, packetBytes: pending.bytes,
                        sentAt: pending.sentAt, observedAt: timeoutObservedAt ?? DispatchTime.now().uptimeNanoseconds,
                        timeoutDeadline: timeoutObservedAt == nil ? nil : deadlineNanoseconds,
                        sendCompletedAt: sendCompletedSequence == pending.sequence ? sendCompletedAt : nil)
                }
            }
        }
        close()
    }
    func close() {
        lock.withLock { closed = true; ready = false; creditHandler = nil; reservation = nil; pending = nil; deadlineNanoseconds = 0; deadline.schedule(deadline: .distantFuture) }
        connection?.cancel()
        queue.async { [weak self] in
            guard let self else { return }
            finishConnect(.failure(ProbeFailure(failureMessage ?? L10n.s("The video connection was closed."))))
            if let drained { self.drained = nil; drained.resume() }
        }
    }
    private func finishConnect(_ result: Result<Void, any Error>) {
        guard let pending = continuation else { return }
        continuation = nil
        if case .failure = result, let failureMessage { pending.resume(throwing: ProbeFailure(failureMessage)) }
        else { pending.resume(with: result) }
    }
    deinit { deadline.cancel() }
}
