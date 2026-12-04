import Foundation
import Testing
@testable import MacBridge

struct LocalizationTests {
    private var resources: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Resources")
    }

    @Test func languageDefaultsToEnglish() {
        #expect(L10n.normalizedLanguage(nil) == "en")
        #expect(L10n.normalizedLanguage("fr") == "en")
        #expect(L10n.normalizedLanguage("tr") == "tr")
    }

    @Test func catalogsHaveMatchingKeysAndPlaceholders() throws {
        func read(_ language: String) throws -> [String: String] {
            let data = try Data(contentsOf: resources.appendingPathComponent("\(language).lproj/Localizable.strings"))
            let wrapped = Data("{\n".utf8) + data + Data("}\n".utf8)
            return try #require(PropertyListSerialization.propertyList(from: wrapped, format: nil) as? [String: String])
        }
        let english = try read("en"), turkish = try read("tr")
        #expect(Set(english.keys) == Set(turkish.keys))
        #expect(english.count > 200)
        for (key, value) in english {
            #expect(key == value)
            #expect(value.components(separatedBy: "%@").count == turkish[key]?.components(separatedBy: "%@").count)
        }
    }

    @Test func interpolationKeepsValuesOutOfTranslationKeys() throws {
        let bundle = try #require(Bundle(url: resources.appendingPathComponent("tr.lproj")))
        let message: L10n.Message = "Encoded: \(12) · Skipped: \(3)"
        #expect(message.pattern == "Encoded: %@ · Skipped: %@")
        #expect(L10n.render(message, bundle: bundle, locale: Locale(identifier: "tr")) == "Kodlanan: 12 · Atlanan: 3")
        let literal: L10n.Message = "Device: \("100% %@ {0}")"
        #expect(L10n.render(literal, bundle: bundle, locale: Locale(identifier: "tr")) == "Device: 100% %@ {0}")
    }
}
