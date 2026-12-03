import CoreMedia
import Foundation
import Network

/// One authenticated browser and one encoded frame until decoder output ACK.
final class BrowserVideoLink: VideoFrameSink, @unchecked Sendable {
    let collectTimings = false
    let requiresBaselineProfile: Bool
    private let bind: String
    private var rtc: BrowserRTC?
    private var answered = false
    private var keyFrameRequested = false
    init(rtc: Bool = false, bind: String = "127.0.0.1") { requiresBaselineProfile = rtc; self.bind = bind }
    func consumeKeyFrameRequest() -> Bool { lock.withLock { let value = keyFrameRequested; keyFrameRequested = false; return value } }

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
            guard let self, lock.withLock({ !closed && (!ready || (pendingSequence != nil && deadlineNanoseconds > 0 && DispatchTime.now().uptimeNanoseconds >= deadlineNanoseconds)) }) else { return }
            close(requiresBaselineProfile ? "Tarayıcı görüntü onayı vermedi. Sekmeyi önde tutup yeniden bağlan." : "Tarayıcı kare onayı zaman aşımı.")
        }
        timer.schedule(deadline: .distantFuture)
        timer.resume()
        let admitted = lock.withLock {
            guard !closed else { return false }
            self.connection = connection; self.timer = timer
            if !requiresBaselineProfile { ready = true; waiter?.resume(); waiter = nil }
            return true
        }
        guard admitted else { timer.cancel(); connection.cancel(); return }
        if requiresBaselineProfile {
            do {
                let peer = try BrowserRTC(bind: bind) { [weak self] kind, text, value in self?.rtcEvent(kind, text: text, value: value) }
                lock.withLock { rtc = peer }
                timer.schedule(deadline: .now() + 15)
                try peer.offer()
            } catch { close(error.localizedDescription) }
        }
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
                if requiresBaselineProfile {
                    let time = CMTimeConvertScale(CMTimeSubtract(sample.presentationTimeStamp, origin), timescale: 90000, method: .default).value
                    pendingSequence = UInt64(UInt32(truncatingIfNeeded: time))
                } else { pendingSequence = sequence }
                sequence += 1
                // Presentation callbacks can pause during browser UI/compositor work.
                // Credit stays bounded at one frame throughout this wait.
                let interval: DispatchTimeInterval = requiresBaselineProfile ? .seconds(5) : (sequence == 1 ? .seconds(2) : .milliseconds(250))
                let due = DispatchTime.now() + interval
                deadlineNanoseconds = due.uptimeNanoseconds
                timer?.schedule(deadline: due)
                return (packet, connection)
            }
            guard let packet else { return }
            if requiresBaselineProfile {
                let timestamp = lock.withLock { UInt32(pendingSequence ?? 0) }
                let peer = lock.withLock { rtc }
                try peer?.send(packet.bytes, timestamp: timestamp)
                return
            }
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
            if requiresBaselineProfile {
                guard error == nil, complete, metadata?.opcode == .text, let data, data.count <= 65536, !answered,
                      let value = try? JSONSerialization.jsonObject(with: data) as? [String: String], value["type"] == "answer", let sdp = value["sdp"] else {
                    close("Tarayıcı WebRTC sinyalleşmesini kapattı veya geçersiz yanıt verdi."); return
                }
                do { answered = true; let peer = lock.withLock { rtc }; try peer?.answer(sdp); receive() }
                catch { close(error.localizedDescription) }
                return
            }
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

    private func rtcEvent(_ kind: Int32, text: String?, value: UInt32) {
        switch kind {
        case 1:
            guard let text, let data = try? JSONSerialization.data(withJSONObject: ["type": "offer", "sdp": text]) else { close(); return }
            let connection = lock.withLock { self.connection }
            let context = NWConnection.ContentContext(identifier: "signaling", metadata: [NWProtocolWebSocket.Metadata(opcode: .text)])
            connection?.send(content: data, contentContext: context, isComplete: true, completion: .contentProcessed { [weak self] error in
                if let error { self?.close(error.localizedDescription) }
            })
        case 2:
            guard let text, let host = text.split(separator: ":").first, BrowserRTC.isLocalIPv4(String(host)) else { close("WebRTC eşi yerel IPv4 değil."); return }
            lock.withLock {
                guard !closed else { return }
                ready = true; timer?.schedule(deadline: .distantFuture)
                waiter?.resume(); waiter = nil
            }
        case 4:
            let result: (valid: Bool, handler: (@Sendable () -> Void)?) = lock.withLock {
                if closed { return (true, nil) }
                guard pendingSequence == UInt64(value) else { return (false, nil) }
                acknowledged += 1; pendingSequence = nil; ticket = nil; deadlineNanoseconds = 0
                timer?.schedule(deadline: .distantFuture)
                return (true, creditHandler)
            }
            guard result.valid else { close("WebRTC kare onayı sırası geçersiz."); return }
            result.handler?()
        case 5: lock.withLock { keyFrameRequested = true }
        default: close(text ?? "WebRTC oturumu kapandı.")
        }
    }

    func waitUntilClosed() async {
        await withCheckedContinuation { continuation in queue.async { continuation.resume() } }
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
            guard let self else { return }
            let resources = lock.withLock {
                let result = (rtc, timer, connection)
                rtc = nil; timer = nil; connection = nil
                return result
            }
            resources.0?.close(); resources.1?.cancel(); resources.2?.cancel()
        }
    }
}
