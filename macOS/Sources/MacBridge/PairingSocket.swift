import Foundation
import Network

/// One TCP connection, fixed framing limit, no retries or background scan.
final class PairingSocket: @unchecked Sendable {
    private let connection: NWConnection
    private let queue = DispatchQueue(label: "local.macbridge.pairing")
    private var ready: CheckedContinuation<Void, any Error>?
    private var closed = false

    init(host: String) {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        connection = NWConnection(host: NWEndpoint.Host(host), port: 54434, using: NWParameters(tls: nil, tcp: tcp))
    }
    func connect() async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                queue.async { [self] in
                    guard !closed else { continuation.resume(throwing: CancellationError()); return }
                    ready = continuation
                    connection.stateUpdateHandler = { [weak self] state in
                        guard let self else { return }
                        switch state {
                        case .ready: completeReady(nil)
                        case .failed(let error): completeReady(error)
                        case .cancelled: completeReady(CancellationError())
                        default: break
                        }
                    }
                    connection.start(queue: queue)
                }
            }
        } onCancel: { self.close() }
    }
    private func completeReady(_ error: (any Error)?) {
        guard let ready else { return }
        self.ready = nil
        if let error { ready.resume(throwing: error) } else { ready.resume() }
    }
    func send(_ message: Data) async throws {
        guard !message.isEmpty, message.count <= 16384 else { throw ProbeFailure("Eşleştirme mesajı boyutu geçersiz.") }
        var length = UInt32(message.count).bigEndian
        var framed = withUnsafeBytes(of: &length) { Data($0) }
        framed.append(message)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                connection.send(content: framed, completion: .contentProcessed { error in
                    if let error { continuation.resume(throwing: error) } else { continuation.resume() }
                })
            }
        } onCancel: { self.close() }
    }
    func receive() async throws -> Data {
        let header = try await read(count: 4)
        let length = header.reduce(0) { ($0 << 8) | Int($1) }
        guard (1...16384).contains(length) else { throw ProbeFailure("Eşleştirme mesajı boyutu geçersiz.") }
        return try await read(count: length)
    }
    private func read(count: Int) async throws -> Data {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                connection.receive(minimumIncompleteLength: count, maximumLength: count) { data, _, _, error in
                    if let error { continuation.resume(throwing: error) }
                    else if let data, data.count == count { continuation.resume(returning: data) }
                    else { continuation.resume(throwing: ProbeFailure("Eşleştirme bağlantısı kapandı.")) }
                }
            }
        } onCancel: { self.close() }
    }
    func close() {
        queue.async { [self] in
            closed = true
            connection.cancel()
            completeReady(CancellationError())
        }
    }
}
