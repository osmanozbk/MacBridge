import Foundation
import Network
import Security

struct BrowserAccess: Sendable {
    let host: String
    let bind: String
    let pagePort: UInt16
    let videoPort: UInt16
    let rtc: Bool
    let tls: Bool
    let token: String
    var origin: String { "\(tls ? "https" : "http")://\(host):\(pagePort)" }
    var socketURL: String { "\(tls ? "wss" : "ws")://\(host):\(videoPort)" }
    var pageURL: String { "\(origin)/#\(token)" }

    init(arguments: [String], token: String) throws {
        func value(_ key: String, _ fallback: String) -> String {
            arguments.first(where: { $0.hasPrefix(key + "=") }).map { String($0.dropFirst(key.count + 1)) } ?? fallback
        }
        host = value("--browser-host", "127.0.0.1")
        bind = value("--browser-bind", "127.0.0.1")
        guard host.utf8.count <= 253, !host.isEmpty,
              host.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 45 || $0 == 46 }),
              let address = IPv4Address(bind),
              let page = UInt16(value("--browser-port", "8780")), page >= 1024, page < 65535
        else { throw ProbeFailure("Tarayıcı adresi/portu geçersiz; açık bir IPv4 bağlama adresi gerekli.") }
        let bytes = [UInt8](address.rawValue)
        let local = bytes[0] == 127
        let privateLAN = bytes[0] == 10 || (bytes[0] == 192 && bytes[1] == 168) || (bytes[0] == 172 && (16...31).contains(bytes[1]))
        rtc = arguments.contains("--browser-webrtc")
        tls = arguments.contains("--browser-tls")
        guard local || (privateLAN && (tls || rtc)), tls || rtc || host == "127.0.0.1" else {
            throw ProbeFailure("Şifresiz deney yalnızca 127.0.0.1 üzerinde; yerel ağ için --browser-tls ve güvenilir HTTPS kimliği gerekli.")
        }
        guard ((rtc && token.count == 6 && token.utf8.allSatisfy({ (48...57).contains($0) })) || (token.count == 64 && token.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }))) else {
            throw ProbeFailure("Tarayıcı oturum anahtarı geçersiz.")
        }
        pagePort = page; videoPort = page + 1; self.token = token
    }

    func authorizes(protocols: [String], headers: [(name: String, value: String)]) -> Bool {
        let protocols = protocols.map { $0.trimmingCharacters(in: .whitespaces) }
        let origins = headers.filter { $0.name.lowercased() == "origin" }
        return origins.count == 1 && origins[0].value.trimmingCharacters(in: .whitespaces) == origin && protocols.count == 2 &&
            protocols.contains("macbridge-v1") && protocols.contains("auth." + token)
    }

    static func randomJoinCode() -> String { String(format: "%06u", UInt32.random(in: 0...999999)) }

    static func randomToken() throws -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw ProbeFailure("Güvenli oturum anahtarı oluşturulamadı.")
        }
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    /// Explicit developer-owned RSA identity, in memory only. No Keychain/trust mutation.
    static func tlsIdentity(environment: [String: String]) throws -> SecIdentity {
        guard let certificatePath = environment["MACBRIDGE_BROWSER_CERT_DER"],
              let keyPath = environment["MACBRIDGE_BROWSER_KEY_DER"] else {
            throw ProbeFailure("MACBRIDGE_BROWSER_CERT_DER ve MACBRIDGE_BROWSER_KEY_DER gerekli; sertifika URL adına uygun ve tarayıcıda güvenilir olmalı.")
        }
        func read(_ path: String, privateKey: Bool) throws -> Data {
            let url = URL(fileURLWithPath: path)
            let attributes = try FileManager.default.attributesOfItem(atPath: path)
            let size = (attributes[.size] as? NSNumber)?.intValue ?? 0
            guard size > 0, size <= 65536 else { throw ProbeFailure("HTTPS kimlik dosyası boyutu geçersiz.") }
            if privateKey {
                let mode = (attributes[.posixPermissions] as? NSNumber)?.intValue ?? 0
                guard mode & 0o077 == 0 else { throw ProbeFailure("HTTPS özel anahtarı yalnız sahibine açık olmalı (chmod 600).") }
            }
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            let data = try file.read(upToCount: 65537) ?? Data()
            guard data.count <= 65536 else { throw ProbeFailure("HTTPS kimlik dosyası çok büyük.") }
            return data
        }
        let certificateData = try read(certificatePath, privateKey: false)
        let keyData = try read(keyPath, privateKey: true)
        guard let certificate = SecCertificateCreateWithData(nil, certificateData as CFData),
              let key = SecKeyCreateWithData(keyData as CFData,
                [kSecAttrKeyType: kSecAttrKeyTypeRSA, kSecAttrKeyClass: kSecAttrKeyClassPrivate,
                 kSecAttrIsPermanent: false] as CFDictionary, nil),
              let identity = SecIdentityCreate(nil, certificate, key) else {
            throw ProbeFailure("Eşleşen DER sertifika ve PKCS#1 RSA özel anahtarı gerekli.")
        }
        return identity
    }
}
