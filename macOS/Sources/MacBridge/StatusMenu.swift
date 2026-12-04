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
                        .font(.title2).foregroundStyle(.primary)
                        .frame(width: 36, height: 36)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MacBridge").font(.headline)
                        Label(
                            session.isBusy ? L10n.s("Working") : session.isStreaming ? L10n.s("Second display active") : L10n.s("Ready to connect"),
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
                    Button(session.isBusy ? L10n.s("Cancel") : L10n.s("Stop streaming"), systemImage: "stop.fill") {
                        Task { await session.stop() }
                    }
                    .nativeActionStyle().controlSize(.large).frame(maxWidth: .infinity)
                }
                Button(L10n.s("Open MacBridge…"), systemImage: "macwindow") {
                    openWindow(id: "control")
                    NSApplication.shared.activate()
                }
                .nativeActionStyle(prominent: true, monochrome: true).controlSize(.large)
                .frame(maxWidth: .infinity)
                Divider()
                HStack {
                    Text(AppInfo.versionLabel).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button(L10n.s("Quit")) { NSApplication.shared.terminate(nil) }
                        .buttonStyle(.borderless).keyboardShortcut("q")
                }
            }
        }
        .padding(20).frame(width: 300)
        .background { StudioBackdrop(compact: true) }
        .clipShape(.rect(cornerRadius: 16))
        .preferredColorScheme(appearancePreference == "light" ? .light : appearancePreference == "dark" ? .dark : nil)
    }
}
