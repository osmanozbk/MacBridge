import Foundation
import CryptoKit
import Network
import Security

/// Validates the approved leaf certificate with the platform SSL policy.
enum PinnedTLS {
    static func verify(_ trust: sec_trust_t, fingerprint: Data, name: String) -> ProbeFailure? {
        let reference = sec_trust_copy_ref(trust).takeRetainedValue()
        guard SecTrustSetNetworkFetchAllowed(reference, false) == errSecSuccess,
              let certificates = SecTrustCopyCertificateChain(reference) as? [SecCertificate],
              let leaf = certificates.first else { return ProbeFailure(L10n.s("Could not read the receiver's certificate.")) }
        guard Data(SHA256.hash(data: SecCertificateCopyData(leaf) as Data)) == fingerprint else {
            return ProbeFailure(L10n.s("The receiver certificate does not match the approved fingerprint."))
        }
        guard SecTrustSetPolicies(reference, SecPolicyCreateSSL(true, name as CFString)) == errSecSuccess,
              SecTrustSetAnchorCertificates(reference, [leaf] as CFArray) == errSecSuccess,
              SecTrustSetAnchorCertificatesOnly(reference, true) == errSecSuccess else {
            return ProbeFailure(L10n.s("Could not configure certificate validation."))
        }
        var error: CFError?
        guard SecTrustEvaluateWithError(reference, &error) else {
            return ProbeFailure(L10n.s("The certificate identity matched, but macOS validation rejected it: \(error.map { ($0 as Error).localizedDescription } ?? L10n.s("Unknown trust error."))"))
        }
        return nil
    }
}
