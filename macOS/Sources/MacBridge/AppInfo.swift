import Foundation

enum AppInfo {
    static let versionLabel: String = {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Geliştirme"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        return build.map { "Sürüm \(version) (\($0))" } ?? "Sürüm \(version)"
    }()
}
