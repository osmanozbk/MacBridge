import AppKit
import SwiftUI

struct PairingView: View {
    @State private var localFingerprint = ""
    @State private var receiverFingerprint = ""
    @State private var message = ""
    @State private var confirming = false
    @State private var forgetting = false

    var body: some View {
        GroupBox(L10n.s("Pair with Windows")) {
            VStack(alignment: .leading, spacing: 12) {
                if localFingerprint.isEmpty {
                    Text(L10n.s("The Mac identity is not ready yet. Complete the development setup."))
                } else {
                    Text(L10n.s("This Mac's SHA-256 fingerprint"))
                    Text(localFingerprint).font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled).accessibilityLabel(L10n.s("Mac fingerprint: \(localFingerprint)"))
                    Button(L10n.s("Copy Mac fingerprint")) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(localFingerprint, forType: .string)
                    }
                    TextField(L10n.s("Windows SHA-256 fingerprint"), text: $receiverFingerprint, axis: .vertical)
                        .lineLimit(2...4)
                    HStack {
                        Button(L10n.s("Approve Windows…")) {
                            do { receiverFingerprint = try PairingStore.normalize(receiverFingerprint); message = ""; confirming = true }
                            catch { message = error.localizedDescription }
                        }
                        Button(L10n.s("Forget pairing…")) { forgetting = true }
                    }
                }
                if !message.isEmpty { Text(message).font(.callout).textSelection(.enabled) }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(8)
        }
        .task { reload() }
        .alert(L10n.s("Approve Windows identity"), isPresented: $confirming) {
            Button(L10n.s("Approve")) {
                do { try PairingStore.approve(receiver: receiverFingerprint); message = L10n.s("The Windows identity was saved to Keychain.") }
                catch { message = error.localizedDescription }
            }
            Button(L10n.s("Cancel"), role: .cancel) { }
        } message: { Text(L10n.s("Verify that Windows shows the same fingerprint:\n\n\(receiverFingerprint)")) }
        .alert(L10n.s("Forget this pairing?"), isPresented: $forgetting) {
            Button(L10n.s("Forget"), role: .destructive) {
                do { try PairingStore.forget(); receiverFingerprint = ""; message = L10n.s("Trust in Windows was removed.") }
                catch { message = error.localizedDescription }
            }
            Button(L10n.s("Cancel"), role: .cancel) { }
        } message: { Text(L10n.s("The Mac identity is kept; Windows must be approved again.")) }
    }

    private func reload() {
        do {
            if let identity = try PairingStore.identity() { localFingerprint = try PairingStore.fingerprint(identity) }
            receiverFingerprint = try PairingStore.receiver() ?? ""
            message = receiverFingerprint.isEmpty ? L10n.s("Compare and approve the fingerprints on both devices.") : L10n.s("Windows identity saved.")
        } catch { message = error.localizedDescription }
    }
}
