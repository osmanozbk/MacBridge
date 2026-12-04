import Foundation

enum AppInfo {
    static let versionLabel: String = {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? L10n.s("Development")
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        return build.map { L10n.s("Version \(version) (\($0))") } ?? L10n.s("Version \(version)")
    }()
}
