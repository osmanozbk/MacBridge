import AppKit
import CryptoKit
import Network
import Security

struct ReceiverProbeOptions: Sendable {
    let host: String
    let port: UInt16
    let fingerprint: Data

    init(arguments: [String]) throws {
        let prefixes = ["--host=", "--fingerprint=", "--port="]
        guard !arguments.contains(where: {
            $0.hasPrefix("--") && $0 != "--probe-receiver" && $0 != "--mutual" && !prefixes.contains(where: $0.hasPrefix)
        }) else { throw ProbeFailure("Bilinmeyen bağlantı deneyi seçeneği.") }
        func value(_ prefix: String) throws -> String? {
            let matches = arguments.filter { $0.hasPrefix(prefix) }
            guard matches.count <= 1 else { throw ProbeFailure("Yinelenen bağlantı seçeneği.") }
            return matches.first.map { String($0.dropFirst(prefix.count)) }
        }
        guard let host = try value("--host="), let address = IPv4Address(host) else {
            throw ProbeFailure("Alıcının yerel IPv4 adresini belirtin.")
        }
        let bytes = Array(address.rawValue)
        guard bytes[0] == 10 || bytes[0] == 127 ||
                (bytes[0] == 172 && (16...31).contains(bytes[1])) ||
                (bytes[0] == 192 && bytes[1] == 168) else {
            throw ProbeFailure("Deney yalnızca özel yerel IPv4 veya loopback adresine bağlanır.")
        }
        guard let port = UInt16(try value("--port=") ?? "54433"), port > 0 else {
            throw ProbeFailure("Geçersiz TCP portu.")
        }
        guard let raw = try value("--fingerprint="), raw.utf8.count <= 256 else {
            throw ProbeFailure("Windows’ta gösterilen SHA-256 parmak izi gerekli.")
        }
        let compact = raw.filter { !$0.isWhitespace && $0 != ":" }
        guard compact.utf8.count == 64, compact.utf8.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0) }) else { throw ProbeFailure("Parmak izi 64 hexadecimal karakter olmalı.") }
        var decoded = Data()
        var index = compact.startIndex
        while index < compact.endIndex {
            let end = compact.index(index, offsetBy: 2)
            guard let byte = UInt8(compact[index..<end], radix: 16) else {
                throw ProbeFailure("Parmak izi geçersiz karakter içeriyor.")
            }
            decoded.append(byte)
            index = end
        }
        self.host = host
        self.port = port
        fingerprint = decoded
    }
}

struct ProbeFailure: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

/// One-shot diagnostic. All mutable state is confined to queue, including timeout.
/// No pixels, capture session, retries or background discovery.
final class ReceiverProbe: @unchecked Sendable {
    private let queue = DispatchQueue(label: "local.macbridge.tls-probe")
    private var connection: NWConnection?
    private var completion: CheckedContinuation<Void, any Error>?
    private var received = Data()
    private var waitingError: NWError?
    private var verificationFailure: ProbeFailure?
    private var identityVerified = false
    private let reply: Data

    init(options: ReceiverProbeOptions, clientIdentity: SecIdentity? = nil) throws {
        reply = Data((clientIdentity == nil ? "MBP1" : "MBP2").utf8)
        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_tls_resumption_enabled(tls.securityProtocolOptions, false)
        sec_protocol_options_set_min_tls_protocol_version(tls.securityProtocolOptions, .TLSv12)
        sec_protocol_options_set_tls_server_name(tls.securityProtocolOptions, "macbridge.receiver.local")
        let expected = options.fingerprint
        let expectedHost = clientIdentity == nil ? options.host : "macbridge.receiver.local"
        if let clientIdentity {
            guard let identity = sec_identity_create(clientIdentity) else { throw ProbeFailure("Mac TLS kimliği kullanılamadı.") }
            sec_protocol_options_set_local_identity(tls.securityProtocolOptions, identity)
        }
        sec_protocol_options_set_verify_block(tls.securityProtocolOptions, { [weak self] _, trust, done in
            guard let self else { done(false); return }
            func reject(_ message: String) {
                identityVerified = false
                verificationFailure = ProbeFailure(message)
                done(false)
            }
            let reference = sec_trust_copy_ref(trust).takeRetainedValue()
            guard SecTrustSetNetworkFetchAllowed(reference, false) == errSecSuccess,
                  let certificates = SecTrustCopyCertificateChain(reference) as? [SecCertificate],
                  let leaf = certificates.first else {
                reject("Alıcının sertifikası okunamadı.")
                return
            }
            guard Data(SHA256.hash(data: SecCertificateCopyData(leaf) as Data)) == expected else {
                reject("Alıcının sertifika parmak izi verilen parmak iziyle eşleşmedi.")
                return
            }
            guard SecTrustSetPolicies(reference, SecPolicyCreateSSL(true, expectedHost as CFString)) == errSecSuccess,
                  SecTrustSetAnchorCertificates(reference, [leaf] as CFArray) == errSecSuccess,
                  SecTrustSetAnchorCertificatesOnly(reference, true) == errSecSuccess else {
                reject("Sertifika doğrulama politikası kurulamadı.")
                return
            }
            var error: CFError?
            let trusted = SecTrustEvaluateWithError(reference, &error)
            if !trusted {
                let detail = error.map { ($0 as Error).localizedDescription } ?? "Bilinmeyen trust hatası."
                verificationFailure = ProbeFailure("Sertifika kimliği eşleşti, ancak macOS doğrulaması reddetti: \(detail)")
            }
            identityVerified = trusted
            done(trusted)
        }, queue)
        connection = NWConnection(host: NWEndpoint.Host(options.host), port: NWEndpoint.Port(rawValue: options.port)!,
                                  using: NWParameters(tls: tls, tcp: NWProtocolTCP.Options()))
    }

    func run() async throws {
        defer { withExtendedLifetime(self) {} }
        try await withCheckedThrowingContinuation { continuation in
            queue.async { [self] in
                completion = continuation
                connection?.stateUpdateHandler = { [weak self] state in
                    guard let self else { return }
                    switch state {
                    case .ready:
                        waitingError = nil
                        receiveReply()
                    case .failed(let error): finish(.failure(error))
                    case .waiting(let error): waitingError = error
                    case .cancelled: finish(.failure(ProbeFailure("Bağlantı iptal edildi.")))
                    default: break
                    }
                }
                connection?.start(queue: queue)
                queue.asyncAfter(deadline: .now() + 10) { [weak self] in
                    guard let self else { return }
                    if let waitingError { finish(.failure(waitingError)) }
                    else { finish(.failure(ProbeFailure("TLS deneyi zaman aşımına uğradı."))) }
                }
            }
        }
    }

    private func receiveReply() {
        guard completion != nil else { return }
        let remaining = reply.count - received.count
        connection?.receive(minimumIncompleteLength: 1, maximumLength: remaining) { [weak self] data, _, ended, error in
            guard let self, completion != nil else { return }
            if let data { received.append(data) }
            if let error { finish(.failure(error)) }
            else if received.count == reply.count {
                finish(received == reply ? .success(()) : .failure(ProbeFailure("Beklenmeyen TLS deney yanıtı.")))
            } else if ended { finish(.failure(ProbeFailure("TLS deneyi eksik yanıtla kapandı."))) }
            else { receiveReply() }
        }
    }

    private func finish(_ result: Result<Void, any Error>) {
        guard let completion else { return }
        self.completion = nil
        connection?.stateUpdateHandler = nil
        connection?.cancel()
        if let verificationFailure {
            completion.resume(throwing: verificationFailure)
        } else if case .success = result, !identityVerified {
            completion.resume(throwing: ProbeFailure("Alıcı kimliği doğrulanmadan başarı kabul edilmedi."))
        } else {
            completion.resume(with: result)
        }
    }
}

@MainActor
enum ReceiverProbeRun {
    static func run(arguments: [String]) async {
        var failure: String?
        do {
            let options = try ReceiverProbeOptions(arguments: arguments)
            if arguments.contains("--mutual") {
                guard let identity = try PairingStore.identity() else { throw ProbeFailure("Mac kimliği henüz hazırlanmadı.") }
                try await ReceiverProbe(options: options, clientIdentity: identity).run()
            } else { try await ReceiverProbe(options: options).run() }
        } catch { failure = error.localizedDescription }
        struct Report: Encodable {
            let type = "receiver-probe"
            let passed: Bool
            let error: String?
        }
        if let encoded = try? JSONEncoder().encode(Report(passed: failure == nil, error: failure)) {
            FileHandle.standardOutput.write(encoded)
            FileHandle.standardOutput.write(Data("\n".utf8))
        }
        NSApplication.shared.terminate(nil)
    }
}
