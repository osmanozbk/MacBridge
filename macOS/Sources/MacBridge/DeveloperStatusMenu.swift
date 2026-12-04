import SwiftUI

struct DeveloperStatusMenu: View {
    let session: DisplaySession
    @Environment(\.openWindow) private var openWindow

    private var canStartExperiment: Bool {
        session.hasDisplay && !session.isBusy && !session.experiment.isRunning && !session.experiment.isTransitioning
    }

    var body: some View {
        Button(L10n.s("Open MacBridge…")) {
            openWindow(id: "control")
            NSApplication.shared.activate()
        }
        Divider()
        Text(session.isBusy ? L10n.s("Configuring display…") : (session.hasDisplay ? L10n.s("Virtual display on · 1920 × 1080") : L10n.s("Virtual display off")))
        if let errorMessage = session.errorMessage {
            Text(errorMessage)
        }
        Divider()
        Button(L10n.s("Create virtual display")) {
            session.start()
        }
        .disabled(session.isBusy || session.hasDisplay)
        Button(L10n.s("Remove virtual display")) {
            Task { await session.stop() }
        }
        .disabled(session.isBusy || !session.hasDisplay)
        Divider()
        if session.experiment.isRunning {
            if let limit = session.experiment.durationSeconds {
                Text(L10n.s("Local experiment · \(session.experiment.frameRate) FPS · \(session.experiment.elapsedSeconds)/\(limit) s"))
            } else {
                Text(L10n.s("Windows stream · \(session.experiment.frameRate) FPS limit · \(session.experiment.elapsedSeconds) s"))
            }
        }
        if session.experiment.isRunning || session.experiment.hasFinished {
            Text(session.experiment.isRunning ? L10n.s("Experiment running") : L10n.s("Experiment completed"))
            Text(L10n.s("Encoded: \(session.experiment.statistics.encodedFrames) · Skipped: \(session.experiment.statistics.skippedFrames)"))
        }
        if let message = session.experiment.errorMessage {
            Text(message)
        }
        Button(L10n.s("Start 30 FPS local experiment (30 s)")) {
            session.startExperiment(frameRate: 30)
        }
        .disabled(!canStartExperiment)
        Button(L10n.s("Start 60 FPS local experiment (30 s)")) {
            session.startExperiment(frameRate: 60)
        }
        .disabled(!canStartExperiment)
        Button(session.isStreaming ? L10n.s("Stop streaming") : L10n.s("Stop experiment")) {
            Task { await session.stopExperiment() }
        }
        .disabled(session.isBusy || !session.experiment.isRunning)
        Button(L10n.s("Request screen recording permission…")) {
            session.requestScreenPermission()
        }
        .disabled(session.isBusy || session.experiment.isRunning)
        Divider()
        Button(L10n.s("Open display settings…")) {
            if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                NSWorkspace.shared.open(url)
            }
        }
        Divider()
        Text(AppInfo.versionLabel)
        Button(L10n.s("Quit")) {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
