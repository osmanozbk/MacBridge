import Foundation

struct CaptureValidationOptions: Sendable {
    let desktopContent: Bool
    let staticPattern: Bool
    let frameRate: Int
    let durationSeconds: Int
    let interruptAfterSeconds: Int?
    let changeDisplayMode: Bool
    let expectSystemPause: Bool

    init(arguments: [String]) throws {
        let prefixes = ["--fps=", "--duration=", "--interrupt-after="]
        if let unknown = arguments.first(where: {
            $0.hasPrefix("--") && $0 != "--validate-capture" && $0 != "--static-pattern" && $0 != "--desktop-content" && $0 != "--change-display-mode" && $0 != "--expect-system-pause" && !prefixes.contains(where: $0.hasPrefix)
        }) {
            throw MediaPipelineError.invalidValidationOptions("Bilinmeyen doğrulama seçeneği: \(unknown)")
        }
        desktopContent = arguments.contains("--desktop-content")
        staticPattern = arguments.contains("--static-pattern")
        guard !desktopContent || !staticPattern else {
            throw MediaPipelineError.invalidValidationOptions("Masaüstü içeriği ve sabit test deseni birlikte seçilemez.")
        }
        expectSystemPause = arguments.contains("--expect-system-pause")
        changeDisplayMode = arguments.contains("--change-display-mode")
        frameRate = try Self.integer("--fps=", in: arguments, default: 60)
        durationSeconds = try Self.integer("--duration=", in: arguments, default: 30)
        interruptAfterSeconds = try Self.optionalInteger("--interrupt-after=", in: arguments)
        guard frameRate == 30 || frameRate == 60 else { throw MediaPipelineError.invalidFrameRate }
        guard (1...1800).contains(durationSeconds) else { throw MediaPipelineError.invalidDuration }
        guard !expectSystemPause || (interruptAfterSeconds == nil && !changeDisplayMode) else {
            throw MediaPipelineError.invalidValidationOptions("Gerçek sistem olayı testi sentetik kesintiyle birleştirilemez.")
        }
        guard !changeDisplayMode || interruptAfterSeconds != nil else {
            throw MediaPipelineError.invalidValidationOptions("Ekran değişikliği testi bir kesinti zamanı gerektirir.")
        }
        if let interruptAfterSeconds {
            guard interruptAfterSeconds > 0, interruptAfterSeconds < durationSeconds else {
                throw MediaPipelineError.invalidValidationOptions("Kesinti zamanı deney süresinin içinde olmalı.")
            }
        }
    }

    private static func integer(_ prefix: String, in arguments: [String], default fallback: Int) throws -> Int {
        try optionalInteger(prefix, in: arguments) ?? fallback
    }

    private static func optionalInteger(_ prefix: String, in arguments: [String]) throws -> Int? {
        let matches = arguments.filter { $0.hasPrefix(prefix) }
        guard matches.count <= 1 else {
            throw MediaPipelineError.invalidValidationOptions("Aynı doğrulama seçeneği birden çok kez verilemez.")
        }
        guard let value = matches.first else { return nil }
        guard let number = Int(value.dropFirst(prefix.count)) else {
            throw MediaPipelineError.invalidValidationOptions("Doğrulama seçeneği bir tam sayı olmalı.")
        }
        return number
    }
}
