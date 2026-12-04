import Foundation

struct VideoValidationOptions: Sendable {
    let host: String
    let port: UInt16
    let seconds: Int
    let frameRate: Int
    let fingerprint: String?
    let staticPattern: Bool
    let desktopContent: Bool
    let continuousTest: Bool
    let preparationSeconds: Int

    init(arguments: [String]) throws {
        let diagnostic = arguments.contains("--validate-video")
        continuousTest = arguments.contains("--continuous-test")
        guard !diagnostic || !continuousTest else { throw ProbeFailure(L10n.s("An unlimited session check requires a saved receiver.")) }
        let modes = arguments.filter { $0 == "--validate-video" || $0 == "--stream-paired" }
        let prefixes = ["--host=", "--port=", "--seconds=", "--fps=", "--prepare-seconds="] + (diagnostic ? ["--fingerprint="] : [])
        guard modes.count == 1, !arguments.contains(where: {
            $0.hasPrefix("--") && $0 != "--static-pattern" && $0 != "--desktop-content" && $0 != "--continuous-test" &&
                !modes.contains($0) && !prefixes.contains(where: $0.hasPrefix)
        }) else { throw ProbeFailure(L10n.s("Invalid video test options.")) }
        func value(_ prefix: String) throws -> String? {
            let matches = arguments.filter { $0.hasPrefix(prefix) }
            guard matches.count <= 1 else { throw ProbeFailure(L10n.s("Duplicate video option.")) }
            return matches.first.map { String($0.dropFirst(prefix.count)) }
        }
        guard let host = try value("--host="),
              let port = UInt16(try value("--port=") ?? "54433"), port > 0,
              let seconds = Int(try value("--seconds=") ?? "10"), (1...(continuousTest ? 1800 : 30)).contains(seconds) else {
            throw ProbeFailure(L10n.s("A local IPv4 address and valid test duration are required."))
        }
        guard let fps = Int(try value("--fps=") ?? "60"), fps == 30 || fps == 60 else {
            throw MediaPipelineError.invalidFrameRate
        }
        staticPattern = arguments.contains("--static-pattern")
        desktopContent = arguments.contains("--desktop-content")
        let prepare = try value("--prepare-seconds=")
        guard let preparation = Int(prepare ?? (desktopContent ? "45" : "0")), (0...120).contains(preparation),
              desktopContent || prepare == nil, !desktopContent || (!diagnostic && !staticPattern) else {
            throw ProbeFailure(L10n.s("Desktop preparation requires a saved receiver and a delay of 0–120 s; it cannot be combined with a synthetic pattern."))
        }
        fingerprint = try value("--fingerprint=")
        guard !diagnostic || (host == "127.0.0.1" && fingerprint != nil) else {
            throw ProbeFailure(L10n.s("An explicit diagnostic identity is only allowed on loopback."))
        }
        self.host = host
        self.port = port
        self.seconds = seconds
        frameRate = fps
        preparationSeconds = preparation
    }
}
