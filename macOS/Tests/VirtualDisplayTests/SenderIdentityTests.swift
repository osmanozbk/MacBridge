import Foundation
import Security
import Testing
@testable import MacBridge

struct SenderIdentityTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_PAIRING_LIBRARY"] != nil))
    func generatedIdentityImportsInMemoryAndHasClientPurpose() throws {
        let path = try #require(ProcessInfo.processInfo.environment["MACBRIDGE_PAIRING_LIBRARY"])
        guard #available(macOS 15, *) else { return }
        var bundle = try SenderIdentity.generate(libraryURL: URL(filePath: path))
        defer { bundle.pfx.resetBytes(in: 0..<bundle.pfx.count) }
        var imported: CFArray?
        #expect(SecPKCS12Import(bundle.pfx as CFData,
            [kSecImportExportPassphrase: bundle.password, kSecImportToMemoryOnly: true] as CFDictionary, &imported) == errSecSuccess)
        let items = try #require(imported as? [[String: Any]])
        let value = try #require(items.first?[kSecImportItemIdentity as String])
        #expect(CFGetTypeID(value as CFTypeRef) == SecIdentityGetTypeID())
        let identity = value as! SecIdentity
        var certificate: SecCertificate?
        #expect(SecIdentityCopyCertificate(identity, &certificate) == errSecSuccess)
        let leaf = try #require(certificate)
        for (server, accepted) in [(false, true), (true, false)] {
            var trust: SecTrust?
            #expect(SecTrustCreateWithCertificates(leaf, SecPolicyCreateSSL(server, nil), &trust) == errSecSuccess)
            let reference = try #require(trust)
            #expect(SecTrustSetNetworkFetchAllowed(reference, false) == errSecSuccess)
            #expect(SecTrustSetAnchorCertificates(reference, [leaf] as CFArray) == errSecSuccess)
            #expect(SecTrustSetAnchorCertificatesOnly(reference, true) == errSecSuccess)
            #expect(SecTrustEvaluateWithError(reference, nil) == accepted)
        }
        var rejected: CFArray?
        #expect(SecPKCS12Import(bundle.pfx as CFData,
            [kSecImportExportPassphrase: "wrong", kSecImportToMemoryOnly: true] as CFDictionary, &rejected) != errSecSuccess)
    }
}
