import SwiftUI

struct StatusMenu: View {
    let session: DisplaySession

    var body: some View {
        Text(session.isBusy ? "Ekran yapılandırılıyor…" :
             (session.hasDisplay ? "Sanal ekran açık · 1920 × 1080" : "Sanal ekran kapalı"))
        if let errorMessage = session.errorMessage {
            Text(errorMessage)
        }
        Divider()
        Button("Sanal ekran oluştur") {
            session.start()
        }
        .disabled(session.isBusy || session.hasDisplay)
        Button("Sanal ekranı kaldır") {
            Task { await session.stop() }
        }
        .disabled(session.isBusy || !session.hasDisplay)
        Button("Ekran ayarlarını aç…") {
            if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                NSWorkspace.shared.open(url)
            }
        }
        Divider()
        Button("Çıkış") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
