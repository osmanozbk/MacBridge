import Foundation

enum DeveloperTools {
    // Explicit launch-time opt-in. No saved preference or hidden timer.
    static let isEnabled = ProcessInfo.processInfo.environment["MACBRIDGE_DEVELOPER_TOOLS"] == "1"
}
