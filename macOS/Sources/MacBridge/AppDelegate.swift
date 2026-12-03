import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let session = DisplaySession()
    lazy var browserSharing = BrowserSharing(session: session)
    private var isTerminating = false
    private var validationTask: Task<Void, Never>?

    func applicationWillFinishLaunching(_ notification: Notification) {
        NotificationCenter.default.addObserver(self, selector: #selector(screenConfigurationChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        for name in SystemSessionEvent.workspaceNotifications {
            NSWorkspace.shared.notificationCenter.addObserver(
                self, selector: #selector(systemSessionChanged), name: name, object: nil)
        }
        for name in [SystemSessionEvent.lockNotification, SystemSessionEvent.unlockNotification] {
            DistributedNotificationCenter.default().addObserver(
                self, selector: #selector(systemSessionChanged), name: name, object: nil,
                suspensionBehavior: .deliverImmediately)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.activate()
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--browser-experiment") {
            validationTask = Task { await BrowserExperimentRun.run(session: session, arguments: arguments) }
        } else if arguments.contains("--stream-paired") || arguments.contains("--validate-video") {
            validationTask = Task { await VideoValidationRun.run(session: session, arguments: arguments) }
        } else if arguments.contains("--install-tls-identity") || arguments.contains("--tls-identity") || arguments.contains("--probe-paired") {
            validationTask = Task { await PairingRun.run(arguments: arguments) }
        } else if arguments.contains("--probe-receiver") {
            validationTask = Task { await ReceiverProbeRun.run(arguments: arguments) }
        } else if arguments.contains("--validate-capture") {
            validationTask = Task { await CaptureValidationRun.run(session: session, arguments: arguments) }
        }
    }

    @objc private func systemSessionChanged(_ notification: Notification) {
        guard let event = SystemSessionEvent(notification.name) else { return }
        session.handleSystemEvent(event)
    }

    @objc private func screenConfigurationChanged(_ notification: Notification) {
        session.handleDisplayChange()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard session.hasDisplay || session.isBusy || browserSharing.isActive else { return .terminateNow }
        guard !isTerminating else { return .terminateLater }
        isTerminating = true
        Task {
            await browserSharing.stop()
            await session.stop()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
