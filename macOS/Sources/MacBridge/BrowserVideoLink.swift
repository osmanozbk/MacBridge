import CoreMedia
import Foundation
import Network

/// One authenticated browser and one encoded frame until decoder output ACK.
final class BrowserVideoLink: VideoFrameSink, @unchecked Sendable {
    let collectTimings = false
    let queue = DispatchQueue(label: "local.macbridge.browser-video", qos: .userInitiated)
    private let lock = NSLock()
    private var connection: NWConnection?
    private var ready = false
    private var closed = false
    private var failure: String?
    private var ticket: UInt64?
    private var nextTicket: UInt64 = 0
    private var pendingSequence: UInt64?
    private var sequence: UInt64 = 0
    private var origin = CMTime.invalid
    private var creditHandler: (@Sendable () -> Void)?
    private var waiter: CheckedContinuation<Void, any Error>?
    private var timer: DispatchSourceTimer?
    private var acknowledged = 0
    private var deadlineNanoseconds: UInt64 = 0

    var hasReservedFrame: Bool { lock.withLock { ticket != nil && !closed } }
    var failureMessage: String? { lock.withLock { failure } }
    var frames: Int { lock.withLock { acknowledged } }
    func setCreditHandler(_ handler: @escaping @Sendable () -> Void) { lock.withLock { creditHandler = handler } }

    func waitUntilReady() async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                lock.withLock {
                    if ready { continuation.resume() }
                    else if closed { continuation.resume(throwing: ProbeFailure(failure ?? "Tarayıcı kapandı.")) }
                    else if waiter != nil { continuation.resume(throwing: ProbeFailure("Tarayıcı bekleyicisi zaten var.")) }
                    else { waiter = continuation }
                }
            }
        } onCancel: { self.close() }
    }

    /// Only called for the single connection whose WebSocket handshake was accepted.
    func attach(_ connection: NWConnection) {
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.setEventHandler { [weak self] in
            guard let self, lock.withLock({ !closed && pendingSequence != nil && deadlineNanoseconds > 0 && DispatchTime.now().uptimeNanoseconds >= deadlineNanoseconds }) else { return }
            close("Tarayıcı kare onayı zaman aşımı.")
        }
        timer.schedule(deadline: .distantFuture)
        timer.resume()
        let admitted = lock.withLock {
            guard !closed else { return false }
            self.connection = connection; self.timer = timer; ready = true
            waiter?.resume(); waiter = nil
            return true
        }
        guard admitted else { timer.cancel(); connection.cancel(); return }
        receive()
    }

    func reserveFrame() -> UInt64? {
        lock.withLock {
            guard ready, !closed, ticket == nil else { return nil }
            nextTicket += 1; ticket = nextTicket
            return nextTicket
        }
    }
    func releaseFrame(_ value: UInt64) { lock.withLock { if ticket == value && pendingSequence == nil { ticket = nil } } }

    func submit(_ sample: CMSampleBuffer, ticket value: UInt64) {
        do {
            let packet: (bytes: Data, connection: NWConnection)? = try lock.withLock {
                guard ready, !closed, ticket == value, pendingSequence == nil, let connection else { return nil }
                if !origin.isNumeric { origin = sample.presentationTimeStamp }
                let packet = try VideoPacket.encode(sample, sequence: sequence, origin: origin)
                pendingSequence = sequence; sequence += 1
                let due = DispatchTime.now() + (sequence == 1 ? DispatchTimeInterval.seconds(2) : .milliseconds(250))
                deadlineNanoseconds = due.uptimeNanoseconds
                timer?.schedule(deadline: due)
                return (packet, connection)
            }
            guard let packet else { return }
            let context = NWConnection.ContentContext(identifier: "video", metadata: [NWProtocolWebSocket.Metadata(opcode: .binary)])
            packet.connection.send(content: packet.bytes, contentContext: context, isComplete: true, completion: .contentProcessed { [weak self] error in
                if let error { self?.close(error.localizedDescription) }
            })
        } catch { close(error.localizedDescription) }
    }

    private func receive() {
        connection?.receiveMessage { [weak self] data, context, complete, error in
            guard let self, !lock.withLock({ closed }) else { return }
            let metadata = context?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata
            guard error == nil, complete, metadata?.opcode == .binary, let data else {
                close(error?.localizedDescription ?? "Tarayıcı mesajı geçersiz: complete=\(complete), opcode=\(String(describing: metadata?.opcode)), bytes=\(data?.count ?? 0)."); return
            }
            let result: (valid: Bool, credit: (@Sendable () -> Void)?) = lock.withLock {
                guard data.count == 12, data.prefix(4) == Data("MBA1".utf8),
                      let pendingSequence, data.dropFirst(4).reduce(UInt64(0), { ($0 << 8) | UInt64($1) }) == pendingSequence else { return (false, nil) }
                acknowledged += 1; self.pendingSequence = nil; ticket = nil; deadlineNanoseconds = 0
                timer?.schedule(deadline: .distantFuture)
                return (true, creditHandler)
            }
            guard result.valid else { close("Tarayıcı onay mesajı/sırası geçersiz."); return }
            receive()
            result.credit?()
        }
    }

    deinit { timer?.cancel(); connection?.cancel() }

    func close(_ message: String = "Tarayıcı oturumu kapandı.") {
        lock.withLock {
            guard !closed else { return }
            closed = true; ready = false; failure = message
            ticket = nil; pendingSequence = nil; creditHandler = nil; deadlineNanoseconds = 0
            waiter?.resume(throwing: ProbeFailure(message)); waiter = nil
        }
        queue.async { [weak self] in
            self?.timer?.cancel(); self?.timer = nil
            self?.connection?.cancel(); self?.connection = nil
        }
    }
}
