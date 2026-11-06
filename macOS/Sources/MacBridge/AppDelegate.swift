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
            validationTask = Task { await CaptureValidationRun.run(session: session, arguments: arguments) }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(screenConfigurationChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(
                self, selector: #selector(pauseForSystemEvent), name: name, object: nil)
        }
    }

    @objc private func pauseForSystemEvent(_ notification: Notification) {
        session.suspendForSystemEvent()
    }

    @objc private func screenConfigurationChanged(_ notification: Notification) {
        session.handleDisplayChange()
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
