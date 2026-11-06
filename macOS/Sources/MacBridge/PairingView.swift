import AppKit
import SwiftUI

struct PairingView: View {
    @State private var localFingerprint = ""
    @State private var receiverFingerprint = ""
    @State private var message = ""
    @State private var confirming = false
    @State private var forgetting = false

    var body: some View {
        GroupBox("Windows ile eşleştir") {
            VStack(alignment: .leading, spacing: 12) {
                if localFingerprint.isEmpty {
                    Text("Mac kimliği henüz hazırlanmadı. Geliştirme kurulumunu tamamlayın.")
                } else {
                    Text("Bu Mac’in SHA-256 parmak izi")
                    Text(localFingerprint).font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled).accessibilityLabel("Mac parmak izi: \(localFingerprint)")
                    Button("Mac parmak izini kopyala") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(localFingerprint, forType: .string)
                    }
                    TextField("Windows’un SHA-256 parmak izi", text: $receiverFingerprint, axis: .vertical)
                        .lineLimit(2...4)
                    HStack {
                        Button("Windows’u onayla…") {
                            do { receiverFingerprint = try PairingStore.normalize(receiverFingerprint); message = ""; confirming = true }
                            catch { message = error.localizedDescription }
                        }
                        Button("Eşleştirmeyi unut…") { forgetting = true }
                    }
                }
                if !message.isEmpty { Text(message).font(.callout).textSelection(.enabled) }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(8)
        }
        .task { reload() }
        .alert("Windows kimliğini onayla", isPresented: $confirming) {
            Button("Onayla") {
                do { try PairingStore.approve(receiver: receiverFingerprint); message = "Windows kimliği Keychain’e kaydedildi." }
                catch { message = error.localizedDescription }
            }
            Button("Vazgeç", role: .cancel) { }
        } message: { Text("Windows ekranında aynı parmak izinin gösterildiğini doğrulayın:\n\n\(receiverFingerprint)") }
        .alert("Eşleştirme unutulsun mu?", isPresented: $forgetting) {
            Button("Unut", role: .destructive) {
                do { try PairingStore.forget(); receiverFingerprint = ""; message = "Windows’a verilen güven kaldırıldı." }
                catch { message = error.localizedDescription }
            }
            Button("Vazgeç", role: .cancel) { }
        } message: { Text("Mac’in kendi kimliği korunur; Windows yeniden onaylanmalıdır.") }
    }

    private func reload() {
        do {
            if let identity = try PairingStore.identity() { localFingerprint = try PairingStore.fingerprint(identity) }
            receiverFingerprint = try PairingStore.receiver() ?? ""
            message = receiverFingerprint.isEmpty ? "İki cihazda da parmak izlerini karşılaştırıp onaylayın." : "Windows kimliği kayıtlı."
        } catch { message = error.localizedDescription }
    }
}
