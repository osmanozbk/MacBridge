import Foundation

enum L10n {
    static let languageCode = normalizedLanguage(UserDefaults.standard.string(forKey: "appLanguage"))
    private static let locale = Locale(identifier: languageCode)
    private static let bundle = Bundle.main.url(forResource: languageCode, withExtension: "lproj")
        .flatMap { Bundle(url: $0) } ?? Bundle.main

    static func normalizedLanguage(_ value: String?) -> String { value == "tr" ? "tr" : "en" }

    static func text(_ key: String) -> String {
        bundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func s(_ message: Message) -> String { render(message, bundle: bundle, locale: locale) }

    static func render(_ message: Message, bundle: Bundle, locale: Locale) -> String {
        let pattern = bundle.localizedString(forKey: message.pattern, value: message.pattern, table: nil)
        guard !message.arguments.isEmpty else { return pattern }
        return String(format: pattern, locale: locale, arguments: message.arguments.map { $0 as CVarArg })
    }

    struct Message: ExpressibleByStringLiteral, ExpressibleByStringInterpolation {
        let pattern: String
        let arguments: [String]

        init(stringLiteral value: String) { pattern = value; arguments = [] }
        init(stringInterpolation value: StringInterpolation) {
            pattern = value.pattern
            arguments = value.arguments
        }

        struct StringInterpolation: StringInterpolationProtocol {
            var pattern = ""
            var arguments: [String] = []
            private let interpolated: Bool

            init(literalCapacity: Int, interpolationCount: Int) {
                pattern.reserveCapacity(literalCapacity)
                arguments.reserveCapacity(interpolationCount)
                interpolated = interpolationCount > 0
            }

            mutating func appendLiteral(_ literal: String) {
                pattern += interpolated ? literal.replacingOccurrences(of: "%", with: "%%") : literal
            }

            mutating func appendInterpolation<T>(_ value: T) {
                pattern += "%@"
                arguments.append(String(describing: value))
            }
        }
    }
}
