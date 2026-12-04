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
            throw MediaPipelineError.invalidValidationOptions(L10n.s("Unknown validation option: \(unknown)"))
        }
        desktopContent = arguments.contains("--desktop-content")
        staticPattern = arguments.contains("--static-pattern")
        guard !desktopContent || !staticPattern else {
            throw MediaPipelineError.invalidValidationOptions(L10n.s("Desktop content and a static test pattern cannot be selected together."))
        }
        expectSystemPause = arguments.contains("--expect-system-pause")
        changeDisplayMode = arguments.contains("--change-display-mode")
        frameRate = try Self.integer("--fps=", in: arguments, default: 60)
        durationSeconds = try Self.integer("--duration=", in: arguments, default: 30)
        interruptAfterSeconds = try Self.optionalInteger("--interrupt-after=", in: arguments)
        guard frameRate == 30 || frameRate == 60 else { throw MediaPipelineError.invalidFrameRate }
        guard (1...1800).contains(durationSeconds) else { throw MediaPipelineError.invalidDuration }
        guard !expectSystemPause || (interruptAfterSeconds == nil && !changeDisplayMode) else {
            throw MediaPipelineError.invalidValidationOptions(L10n.s("A real system event test cannot be combined with a simulated interruption."))
        }
        guard !changeDisplayMode || interruptAfterSeconds != nil else {
            throw MediaPipelineError.invalidValidationOptions(L10n.s("The display change test requires an interruption time."))
        }
        if let interruptAfterSeconds {
            guard interruptAfterSeconds > 0, interruptAfterSeconds < durationSeconds else {
                throw MediaPipelineError.invalidValidationOptions(L10n.s("The interruption must occur within the experiment duration."))
            }
        }
    }

    private static func integer(_ prefix: String, in arguments: [String], default fallback: Int) throws -> Int {
        try optionalInteger(prefix, in: arguments) ?? fallback
    }

    private static func optionalInteger(_ prefix: String, in arguments: [String]) throws -> Int? {
        let matches = arguments.filter { $0.hasPrefix(prefix) }
        guard matches.count <= 1 else {
            throw MediaPipelineError.invalidValidationOptions(L10n.s("A validation option cannot be specified more than once."))
        }
        guard let value = matches.first else { return nil }
        guard let number = Int(value.dropFirst(prefix.count)) else {
            throw MediaPipelineError.invalidValidationOptions(L10n.s("The validation option must be an integer."))
        }
        return number
    }
}
