import SwiftUI

struct StatusMenu: View {
    let session: DisplaySession
    @Environment(\.openWindow) private var openWindow
    @AppStorage("appearancePreference") private var appearancePreference = "system"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if DeveloperTools.isEnabled {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        DeveloperStatusMenu(session: session)
                    }
                }.frame(maxHeight: 440)
            } else {
                HStack(spacing: 12) {
                    Image(systemName: "display.2")
                        .font(.title2).foregroundStyle(.blue)
                        .frame(width: 44, height: 44)
                        .background(.quaternary, in: .rect(cornerRadius: 12))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MacBridge").font(.headline)
                        Label(
                            session.isBusy ? "İşlem sürüyor" : session.isStreaming ? "İkinci ekran etkin" : "Bağlantıya hazır",
                            systemImage: session.isStreaming ? "checkmark.circle.fill" : "circle"
                        )
                        .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Divider()
                if let error = session.streamError ?? session.errorMessage {
                    Text(error).font(.caption).foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if session.isStreaming || session.isBusy {
                    Button(session.isBusy ? "Vazgeç" : "Aktarımı durdur", systemImage: "stop.fill") {
                        Task { await session.stop() }
                    }
                    .controlSize(.large).frame(maxWidth: .infinity)
                }
                Button("MacBridge’i aç…", systemImage: "macwindow") {
                    openWindow(id: "control")
                    NSApplication.shared.activate()
                }
                .buttonStyle(.borderedProminent).tint(.blue).controlSize(.large)
                .frame(maxWidth: .infinity)
                Divider()
                HStack {
                    Text(AppInfo.versionLabel).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Çıkış") { NSApplication.shared.terminate(nil) }
                        .buttonStyle(.borderless).keyboardShortcut("q")
                }
            }
        }
        .padding(20).frame(width: 300)
        .preferredColorScheme(appearancePreference == "light" ? .light : appearancePreference == "dark" ? .dark : nil)
    }
}
