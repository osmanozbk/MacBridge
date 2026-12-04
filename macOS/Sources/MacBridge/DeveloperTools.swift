import Foundation

enum DeveloperTools {
    static let isEnabled = ProcessInfo.processInfo.environment["MACBRIDGE_DEVELOPER_TOOLS"] == "1"
}
