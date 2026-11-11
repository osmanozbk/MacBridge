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
        guard !diagnostic || !continuousTest else { throw ProbeFailure("Süresiz oturum kontrolü kayıtlı alıcı gerektirir.") }
        let modes = arguments.filter { $0 == "--validate-video" || $0 == "--stream-paired" }
        let prefixes = ["--host=", "--port=", "--seconds=", "--fps=", "--prepare-seconds="] + (diagnostic ? ["--fingerprint="] : [])
        guard modes.count == 1, !arguments.contains(where: {
            $0.hasPrefix("--") && $0 != "--static-pattern" && $0 != "--desktop-content" && $0 != "--continuous-test" &&
                !modes.contains($0) && !prefixes.contains(where: $0.hasPrefix)
        }) else { throw ProbeFailure("Geçersiz video deneyi seçenekleri.") }
        func value(_ prefix: String) throws -> String? {
            let matches = arguments.filter { $0.hasPrefix(prefix) }
            guard matches.count <= 1 else { throw ProbeFailure("Yinelenen video seçeneği.") }
            return matches.first.map { String($0.dropFirst(prefix.count)) }
        }
        guard let host = try value("--host="),
              let port = UInt16(try value("--port=") ?? "54433"), port > 0,
              let seconds = Int(try value("--seconds=") ?? "10"), (1...(continuousTest ? 1800 : 30)).contains(seconds) else {
            throw ProbeFailure("Yerel IPv4 ve geçerli deney süresi gerekli.")
        }
        guard let fps = Int(try value("--fps=") ?? "60"), fps == 30 || fps == 60 else {
            throw MediaPipelineError.invalidFrameRate
        }
        staticPattern = arguments.contains("--static-pattern")
        desktopContent = arguments.contains("--desktop-content")
        let prepare = try value("--prepare-seconds=")
        guard let preparation = Int(prepare ?? (desktopContent ? "45" : "0")), (0...120).contains(preparation),
              desktopContent || prepare == nil, !desktopContent || (!diagnostic && !staticPattern) else {
            throw ProbeFailure("Masaüstü hazırlığı yalnızca kayıtlı alıcıyla 0–120 sn arasında kullanılabilir; sentetik desenle birleştirilemez.")
        }
        fingerprint = try value("--fingerprint=")
        guard !diagnostic || (host == "127.0.0.1" && fingerprint != nil) else {
            throw ProbeFailure("Açık tanılama kimliği yalnızca loopback içindir.")
        }
        self.host = host
        self.port = port
        self.seconds = seconds
        frameRate = fps
        preparationSeconds = preparation
    }
}
