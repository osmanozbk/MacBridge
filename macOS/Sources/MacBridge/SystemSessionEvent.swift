import AppKit

/// Lock notification names are undocumented macOS implementation details.
/// They supplement workspace events; they are not an authentication boundary.
enum SystemSessionEvent: Sendable {
    case locked, unlocked, willSleep, didWake, displaySleep, displayWake, inactive, active

    static let lockNotification = Notification.Name("com.apple.screenIsLocked")
    static let unlockNotification = Notification.Name("com.apple.screenIsUnlocked")

    static let workspaceNotifications: [Notification.Name] = [
        NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
        NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
        NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification
    ]

    init?(_ name: Notification.Name) {
        switch name {
        case Self.lockNotification: self = .locked
        case Self.unlockNotification: self = .unlocked
        case NSWorkspace.willSleepNotification: self = .willSleep
        case NSWorkspace.didWakeNotification: self = .didWake
        case NSWorkspace.screensDidSleepNotification: self = .displaySleep
        case NSWorkspace.screensDidWakeNotification: self = .displayWake
        case NSWorkspace.sessionDidResignActiveNotification: self = .inactive
        case NSWorkspace.sessionDidBecomeActiveNotification: self = .active
        default: return nil
        }
    }
}
