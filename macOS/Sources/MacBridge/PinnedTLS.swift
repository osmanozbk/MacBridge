import Foundation
import CryptoKit
import Network
import Security

/// Exact leaf pin plus platform SSL policy; no global trust-store modification.
enum PinnedTLS {
    static func verify(_ trust: sec_trust_t, fingerprint: Data, name: String) -> ProbeFailure? {
        let reference = sec_trust_copy_ref(trust).takeRetainedValue()
        guard SecTrustSetNetworkFetchAllowed(reference, false) == errSecSuccess,
              let certificates = SecTrustCopyCertificateChain(reference) as? [SecCertificate],
              let leaf = certificates.first else { return ProbeFailure("Alıcının sertifikası okunamadı.") }
        guard Data(SHA256.hash(data: SecCertificateCopyData(leaf) as Data)) == fingerprint else {
            return ProbeFailure("Alıcının sertifika parmak izi verilen parmak iziyle eşleşmedi.")
        }
        guard SecTrustSetPolicies(reference, SecPolicyCreateSSL(true, name as CFString)) == errSecSuccess,
              SecTrustSetAnchorCertificates(reference, [leaf] as CFArray) == errSecSuccess,
              SecTrustSetAnchorCertificatesOnly(reference, true) == errSecSuccess else {
            return ProbeFailure("Sertifika doğrulama politikası kurulamadı.")
        }
        var error: CFError?
        guard SecTrustEvaluateWithError(reference, &error) else {
            return ProbeFailure("Sertifika kimliği eşleşti, ancak macOS doğrulaması reddetti: \(error.map { ($0 as Error).localizedDescription } ?? "Bilinmeyen trust hatası.")")
        }
        return nil
    }
}
