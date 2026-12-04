import CryptoKit
import Foundation
import Security

@MainActor
enum PairingStore {
    private static let identityService = "local.macbridge.sender-identity.v1"
    private static let peerService = "local.macbridge.receiver-trust.v1"
    private struct Peer: Codable { let version: Int; let sender: String; let receiver: String }

    static func fingerprint(_ identity: SecIdentity) throws -> String {
        var certificate: SecCertificate?
        try check(SecIdentityCopyCertificate(identity, &certificate))
        guard let certificate else { throw ProbeFailure("Mac sertifikası bulunamadı.") }
        return SHA256.hash(data: SecCertificateCopyData(certificate) as Data).map { String(format: "%02X", $0) }.joined()
    }

    static func identity() throws -> SecIdentity? {
        guard let reference = try read(identityService) else { return nil }
        var result: CFTypeRef?
        try check(SecItemCopyMatching([kSecClass: kSecClassIdentity, kSecMatchItemList: [reference],
                                     kSecReturnRef: true, kSecMatchLimit: kSecMatchLimitOne] as CFDictionary, &result))
        guard let result, CFGetTypeID(result) == SecIdentityGetTypeID() else { throw ProbeFailure("Mac kimlik kaydı geçersiz.") }
        return (result as! SecIdentity)
    }

    static func prepareIdentity() async throws -> SecIdentity {
        if let saved = try identity() { return saved }
        var generated = try await Task.detached(priority: .userInitiated) { try SenderIdentity.generate() }.value
        defer { generated.pfx.resetBytes(in: 0..<generated.pfx.count) }
        try Task.checkCancellation()
        // Another pairing window may have completed while generation was off-actor.
        if let saved = try identity() { return saved }
        _ = try importIdentity(pfx: generated.pfx, password: generated.password)
        guard let saved = try identity() else { throw ProbeFailure("Mac kimliği kaydedilemedi.") }
        return saved
    }

    static func importIdentity(pfx: Data, password: String) throws -> String {
        guard try identity() == nil else { throw ProbeFailure("Mac kimliği zaten var; otomatik olarak değiştirilmedi.") }
        var imported: CFArray?
        try check(SecPKCS12Import(pfx as CFData,
            [kSecImportExportPassphrase: password] as CFDictionary, &imported))
        guard let items = imported as? [[String: Any]], items.count == 1,
              let value = items.first?[kSecImportItemIdentity as String], CFGetTypeID(value as CFTypeRef) == SecIdentityGetTypeID()
        else { throw ProbeFailure("Tek bir Mac kimliği gerekli.") }
        let importedIdentity = value as! SecIdentity
        var reference: CFTypeRef?
        try check(SecItemCopyMatching([kSecClass: kSecClassIdentity, kSecMatchItemList: [importedIdentity],
                                     kSecReturnPersistentRef: true] as CFDictionary, &reference))
        guard let data = reference as? Data else { throw ProbeFailure("Kalıcı Mac kimlik referansı alınamadı.") }
        try write(data, service: identityService)
        return try fingerprint(importedIdentity)
    }

    static func receiver() throws -> String? {
        guard let data = try read(peerService) else { return nil }
        guard data.count <= 4096 else { throw ProbeFailure("Eşleştirme kaydı çok büyük.") }
        let peer = try JSONDecoder().decode(Peer.self, from: data)
        guard let local = try identity(), peer.version == 1, peer.sender == (try fingerprint(local)) else {
            throw ProbeFailure("Eşleştirme başka bir Mac kimliğine ait; yeniden onay gerekli.")
        }
        return try normalize(peer.receiver)
    }

    static func approve(receiver: String) throws {
        guard let local = try identity() else { throw ProbeFailure("Önce Mac kimliği hazırlanmalı.") }
        try write(JSONEncoder().encode(Peer(version: 1, sender: fingerprint(local), receiver: normalize(receiver))), service: peerService)
    }

    static func forget() throws {
        let status = SecItemDelete(query(peerService) as CFDictionary)
        if status != errSecItemNotFound { try check(status) }
    }

    nonisolated static func normalize(_ raw: String) throws -> String {
        guard raw.utf8.count <= 256 else { throw ProbeFailure("Parmak izi çok uzun.") }
        let compact = raw.filter { !$0.isWhitespace && $0 != ":" }
        guard compact.utf8.count == 64, compact.utf8.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0) })
        else { throw ProbeFailure("Parmak izi 64 hexadecimal karakter olmalı.") }
        return compact.uppercased()
    }

    private static func query(_ service: String) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: "MacBridge"]
    }
    private static func read(_ service: String) throws -> Data? {
        var request = query(service)
        request[kSecReturnData] = true
        request[kSecMatchLimit] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        try check(status)
        guard let data = result as? Data else { throw ProbeFailure("Keychain kaydı okunamadı.") }
        return data
    }
    private static func write(_ data: Data, service: String) throws {
        let status = SecItemUpdate(query(service) as CFDictionary, [kSecValueData: data] as CFDictionary)
        if status == errSecItemNotFound {
            var request = query(service)
            request[kSecValueData] = data
            try check(SecItemAdd(request as CFDictionary, nil))
        } else { try check(status) }
    }
    private static func check(_ status: OSStatus) throws {
        guard status == errSecSuccess else {
            throw ProbeFailure("Keychain: \(SecCopyErrorMessageString(status, nil) as String? ?? String(status))")
        }
    }
}
