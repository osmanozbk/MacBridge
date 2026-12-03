import SwiftUI

struct BrowserSharingView: View {
    let sharing: BrowserSharing
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("Tarayıcıdan bağlan", systemImage: "globe").font(.title2.weight(.semibold))
            Text("Diğer cihazında aynı ağa bağlan ve bağlantıyı Chrome veya Edge’de aç. Gelen isteği bu Mac’te onayla.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let url = sharing.url {
                Text(url).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                    .background(.quaternary, in: .rect(cornerRadius: 12))
                Button("Bağlantıyı kopyala", systemImage: "doc.on.doc") {
                    NSPasteboard.general.clearContents(); NSPasteboard.general.setString(url, forType: .string)
                }.nativeActionStyle()
                Label(sharing.session.isStreaming ? "İkinci ekran bağlı" : "Bağlantı bekleniyor", systemImage: sharing.session.isStreaming ? "checkmark.circle.fill" : "network")
            } else if sharing.isStarting { ProgressView("Bağlantı hazırlanıyor…") }
            if let source = sharing.requestSource {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Yeni bağlantı isteği").font(.headline)
                    Text(source).font(.caption.monospaced()).foregroundStyle(.secondary)
                    HStack {
                        Button("Reddet") { sharing.answer(false) }.nativeActionStyle()
                        Spacer()
                        Button("Bağlan") { sharing.answer(true) }.nativeActionStyle(prominent: true)
                    }
                }.padding(14).background(.quaternary, in: .rect(cornerRadius: 12))
            }
            if let error = sharing.errorMessage { Text(error).foregroundStyle(.red).textSelection(.enabled) }
            Text("Yalnız güvendiğin yerel ağda kullan. Görüntü şifreli aktarılır; bu mod aktif ağ müdahalesine karşı tam kimlik doğrulaması sağlamaz.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack {
                Button("Kapat") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if sharing.isActive {
                    Button("Paylaşımı durdur", role: .destructive) { Task { await sharing.stop() } }.nativeActionStyle()
                } else {
                    Button("Bağlantı oluştur") { sharing.start() }.nativeActionStyle(prominent: true)
                        .disabled(sharing.isStarting || sharing.session.hasDisplay || sharing.session.isBusy || !sharing.session.canStartSession)
                }
            }
        }
        .padding(24).frame(width: 440)
    }
}
