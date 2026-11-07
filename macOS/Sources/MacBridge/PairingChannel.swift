import CryptoKit
import Foundation
import Security

private struct PairingIdentityMessage: Codable {
    let version: Int
    let role: String
    let certificate: Data
}

/// All native crypto context operations are serialized off the UI actor.
actor PairingChannel {
    private let socket: PairingSocket
    private var crypto: PairingCrypto?
    private let libraryURL: URL?
    init(host: String, libraryURL: URL? = nil) { socket = PairingSocket(host: host); self.libraryURL = libraryURL }

    func begin() async throws -> String {
        let crypto = try PairingCrypto(libraryURL: libraryURL)
        self.crypto = crypto
        try await socket.connect()
        try await socket.send(crypto.nextMessage())
        try crypto.accept(await socket.receive())
        try await socket.send(crypto.nextMessage())
        return try crypto.verificationCode()
    }

    func finish(localCertificate: Data) async throws -> String {
        guard let crypto else { throw ProbeFailure("Eşleştirme oturumu kapandı.") }
        try crypto.approve()
        let identity = PairingIdentityMessage(version: 1, role: "sender", certificate: localCertificate)
        try await socket.send(crypto.seal(JSONEncoder().encode(identity)))
        let peer = try JSONDecoder().decode(PairingIdentityMessage.self, from: crypto.open(await socket.receive()))
        guard peer.version == 1, peer.role == "receiver", peer.certificate.count <= 4096 else {
            throw ProbeFailure("Alıcı kimliği geçersiz.")
        }
        let fingerprint = try Self.validateCertificate(peer.certificate)
        let receipt = Data("MBPAIR1-confirmed".utf8)
        try await socket.send(crypto.seal(receipt))
        guard try crypto.open(await socket.receive()) == receipt else { throw ProbeFailure("Karşı cihaz eşleştirmeyi tamamlamadı.") }
        return fingerprint
    }
    func close() { socket.close(); crypto = nil }

    private static func validateCertificate(_ data: Data) throws -> String {
        guard let certificate = SecCertificateCreateWithData(nil, data as CFData) else { throw ProbeFailure("Alıcı sertifikası okunamadı.") }
        var reference: SecTrust?
        guard SecTrustCreateWithCertificates(certificate, SecPolicyCreateSSL(true, "macbridge.receiver.local" as CFString), &reference) == errSecSuccess,
              let reference, SecTrustSetNetworkFetchAllowed(reference, false) == errSecSuccess,
              SecTrustSetAnchorCertificates(reference, [certificate] as CFArray) == errSecSuccess,
              SecTrustSetAnchorCertificatesOnly(reference, true) == errSecSuccess,
              SecTrustEvaluateWithError(reference, nil) else { throw ProbeFailure("Alıcı sertifikasının sistem doğrulaması başarısız.") }
        return SHA256.hash(data: data).map { String(format: "%02X", $0) }.joined()
    }
}
