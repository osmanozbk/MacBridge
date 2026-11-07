import AppKit
import SwiftUI

/// Explicit short developer run: sends only an app-owned synthetic virtual display.
@MainActor
enum VideoValidationRun {
    static func run(session: DisplaySession, arguments: [String]) async {
        struct Report: Encodable {
            let type = "video-result"
            let passed: Bool
            let acknowledgedFrames: Int
            let encodedFrames: Int
            let frameRate: Int
            let staticPattern: Bool
            let restoredDisplay: Bool
            let encoding: EncodingStatistics
            let transfer: VideoTransferStatistics?
            let error: String?
        }
        var fixture: NSWindow?
        var failure: String?
        var frameRate = 60
        do {
            let diagnostic = arguments.contains("--validate-video")
            let allowed = ["--host=", "--port=", "--seconds=", "--fps="] + (diagnostic ? ["--fingerprint="] : [])
            let modes = arguments.filter { $0 == "--validate-video" || $0 == "--stream-paired" }
            guard modes.count == 1, !arguments.contains(where: {
                $0.hasPrefix("--") && $0 != "--static-pattern" && !modes.contains($0) && !allowed.contains(where: $0.hasPrefix)
            }) else { throw ProbeFailure("Geçersiz video deneyi seçenekleri.") }
            func value(_ prefix: String) throws -> String? {
                let matches = arguments.filter { $0.hasPrefix(prefix) }
                guard matches.count <= 1 else { throw ProbeFailure("Yinelenen video seçeneği.") }
                return matches.first.map { String($0.dropFirst(prefix.count)) }
            }
            guard let host = try value("--host="), let port = UInt16(try value("--port=") ?? "54433"), port > 0,
                  let seconds = Int(try value("--seconds=") ?? "10"), (1...30).contains(seconds) else {
                throw ProbeFailure("Yerel IPv4 ve 1–30 saniyelik süre gerekli.")
            }
            guard let fps = Int(try value("--fps=") ?? "60"), fps == 30 || fps == 60 else {
                throw MediaPipelineError.invalidFrameRate
            }
            frameRate = fps
            let override = try value("--fingerprint=")
            guard !diagnostic || (host == "127.0.0.1" && override != nil) else {
                throw ProbeFailure("Açık tanılama kimliği yalnızca loopback içindir.")
            }
            session.startStreaming(host: host, port: port, durationSeconds: seconds, frameRate: frameRate, collectTimings: true, diagnosticFingerprint: override) { id in
                guard let screen = NSScreen.screens.first(where: {
                    ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id
                }) else { throw MediaPipelineError.invalidDisplay }
                let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.ignoresMouseEvents = true
                window.contentView = NSHostingView(rootView: DiagnosticPatternView(frameRate: frameRate, isStatic: arguments.contains("--static-pattern")))
                window.setFrame(screen.frame, display: true)
                window.orderFrontRegardless()
                fixture = window
            }
            let deadline = ContinuousClock.now.advanced(by: .seconds(seconds + 25))
            while session.isBusy || session.isStreaming || session.experiment.isTransitioning {
                guard ContinuousClock.now < deadline else { throw ProbeFailure("Video deneyi zaman aşımına uğradı.") }
                try await Task.sleep(for: .milliseconds(100))
            }
            if let error = session.streamError ?? session.experiment.errorMessage { throw ProbeFailure(error) }
            guard session.streamedFrames > 0, session.experiment.elapsedSeconds == seconds else {
                throw ProbeFailure("Video deneyi tamamlanmadı veya onaylanmış kare yok.")
            }
        } catch { failure = error.localizedDescription }
        await session.stop()
        fixture?.close()
        let restored = !session.hasDisplay
        let report = Report(passed: failure == nil && restored, acknowledgedFrames: session.streamedFrames,
                            encodedFrames: session.experiment.statistics.encodedFrames, frameRate: frameRate,
                            staticPattern: arguments.contains("--static-pattern"), restoredDisplay: restored,
                            encoding: session.experiment.statistics, transfer: session.streamStatistics, error: failure)
        if let data = try? JSONEncoder().encode(report) {
            FileHandle.standardOutput.write(data)
            FileHandle.standardOutput.write(Data("\n".utf8))
        }
        NSApplication.shared.terminate(nil)
    }
}
