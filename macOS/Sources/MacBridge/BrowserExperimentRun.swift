import AppKit
import SwiftUI

/// Explicit opt-in only; normal startup never opens these ports.
@MainActor
enum BrowserExperimentRun {
    static func run(session: DisplaySession, arguments: [String]) async {
        var server: BrowserServer?
        var fixture: NSWindow?
        var ownsListener = false
        var failure: String?
        do {
            let access = try BrowserAccess(arguments: arguments, token: BrowserAccess.randomToken())
            if access.tls { print("browser-stage: HTTPS identity"); fflush(stdout) }
            let identity = access.tls ? try BrowserAccess.tlsIdentity(environment: ProcessInfo.processInfo.environment) : nil
            if access.tls { print("browser-stage: HTTPS listeners"); fflush(stdout) }
            guard !session.browserListenerActive, !session.hasDisplay, !session.isBusy else { throw ProbeFailure("Başka bir ekran oturumu etkin.") }
            session.browserListenerActive = true; ownsListener = true
            let candidate = try BrowserServer(access: access, identity: identity)
            server = candidate
            if access.rtc {
                candidate.onRequest = { source, answer in
                    Task { @MainActor in
                        let alert = NSAlert()
                        alert.messageText = "Tarayıcı bağlantısına izin verilsin mi?"
                        alert.informativeText = "Kaynak: \(source)\nYalnızca ikinci ekranın paylaşılacak. Bu mod güvenilen yerel ağ içindir."
                        alert.addButton(withTitle: "Bağlan"); alert.addButton(withTitle: "Reddet")
                        NSApplication.shared.activate()
                        answer(alert.runModal() == .alertFirstButtonReturn)
                    }
                }
            }
            try await candidate.start()
            // The capability URL is intentionally printed only in this explicit local developer command.
            // Do not upload its stdout or copy the URL into a public log.
            print("Tarayıcı deneyi (oturum bağlantısını paylaşma): \(access.pageURL)")
            fflush(stdout)
            try await candidate.link.waitUntilReady()
            let seconds: Int?
            if let argument = arguments.first(where: { $0.hasPrefix("--browser-seconds=") }) {
                guard let value = Int(argument.dropFirst("--browser-seconds=".count)), (1...1800).contains(value) else { throw ProbeFailure("Deney süresi 1–1800 saniye olmalı.") }
                seconds = value
            } else { seconds = nil }
            guard session.canStartSession else { throw ProbeFailure("Kilitli/uyuyan oturumda tarayıcı aktarımı başlatılamaz.") }
            await withCheckedContinuation { continuation in
                session.browserDidStop = { continuation.resume() }
                session.startBrowserStreaming(link: candidate.link, durationSeconds: seconds) { id in
                    guard !arguments.contains("--browser-desktop") else { return }
                    guard let screen = NSScreen.screens.first(where: {
                        ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id
                    }) else { throw MediaPipelineError.invalidDisplay }
                    let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
                    window.isReleasedWhenClosed = false
                    window.ignoresMouseEvents = true
                    window.contentView = NSHostingView(rootView: DiagnosticPatternView(frameRate: 60, isStatic: arguments.contains("--static-pattern")))
                    window.setFrame(screen.frame, display: true); window.orderFrontRegardless()
                    fixture = window
                }
            }
            failure = session.streamError ?? session.experiment.errorMessage
        } catch { failure = error.localizedDescription }
        server?.stop()
        if ownsListener { await session.stop(); session.browserListenerActive = false }
        fixture?.close()
        let report: [String: Any] = ["type": "browser-result", "acknowledgedFrames": server?.link.frames ?? 0,
                                    "encodedFrames": session.experiment.statistics.encodedFrames,
                                    "restoredDisplay": !session.hasDisplay, "error": failure.map { $0 as Any } ?? NSNull()]
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.sortedKeys]) {
            FileHandle.standardOutput.write(data); print("")
        }
        NSApplication.shared.terminate(nil)
    }
}
