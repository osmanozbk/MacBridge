import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let session = DisplaySession()
    private var isTerminating = false
    private var validationTask: Task<Void, Never>?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.activate()
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--validate-capture") {
            let frameRate = arguments.contains("--fps=60") ? 60 : 30
            validationTask = Task { await CaptureValidationRun.run(session: session, frameRate: frameRate) }
        }
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(
                self, selector: #selector(pauseForSystemEvent), name: name, object: nil)
        }
    }

    @objc private func pauseForSystemEvent(_ notification: Notification) {
        Task { await session.stop() }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard session.hasDisplay || session.isBusy else { return .terminateNow }
        guard !isTerminating else { return .terminateLater }
        isTerminating = true
        Task {
            await session.stop()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
