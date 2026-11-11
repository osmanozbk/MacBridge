import SwiftUI

struct StatusMenu: View {
    let session: DisplaySession
    @Environment(\.openWindow) private var openWindow

    private var canStartExperiment: Bool {
        session.hasDisplay && !session.isBusy && !session.experiment.isRunning && !session.experiment.isTransitioning
    }

    var body: some View {
        Button("MacBridge’i aç…") {
            openWindow(id: "control")
            NSApplication.shared.activate()
        }
        Divider()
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
        Divider()
        if session.experiment.isRunning {
            if let limit = session.experiment.durationSeconds {
                Text("Yerel deney · \(session.experiment.frameRate) FPS · \(session.experiment.elapsedSeconds)/\(limit) sn")
            } else {
                Text("Windows aktarımı · \(session.experiment.frameRate) FPS üst sınırı · \(session.experiment.elapsedSeconds) sn")
            }
        }
        if session.experiment.isRunning || session.experiment.hasFinished {
            Text(session.experiment.isRunning ? "Deney sürüyor" : "Deney tamamlandı")
            Text("Kodlanan: \(session.experiment.statistics.encodedFrames) · Atlanan: \(session.experiment.statistics.skippedFrames)")
        }
        if let message = session.experiment.errorMessage {
            Text(message)
        }
        Button("30 FPS yerel deneyi başlat (30 sn)") {
            session.startExperiment(frameRate: 30)
        }
        .disabled(!canStartExperiment)
        Button("60 FPS yerel deneyi başlat (30 sn)") {
            session.startExperiment(frameRate: 60)
        }
        .disabled(!canStartExperiment)
        Button(session.isStreaming ? "Aktarımı durdur" : "Deneyi durdur") {
            Task { await session.stopExperiment() }
        }
        .disabled(session.isBusy || !session.experiment.isRunning)
        Button("Ekran kaydı izni iste…") {
            session.requestScreenPermission()
        }
        .disabled(session.isBusy || session.experiment.isRunning)
        Divider()
        Button("Ekran ayarlarını aç…") {
            if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                NSWorkspace.shared.open(url)
            }
        }
        Divider()
        Text(AppInfo.versionLabel)
        Button("Çıkış") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
