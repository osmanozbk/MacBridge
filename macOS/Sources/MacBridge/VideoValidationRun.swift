import AppKit
import SwiftUI

/// Explicit developer run: sends only our own virtual display; no pixel files.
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
            let desktopContent: Bool
            let continuousTest: Bool
            let manualStopRequested: Bool
            let restoredDisplay: Bool
            let encoding: EncodingStatistics
            let transfer: VideoTransferStatistics?
            let error: String?
        }
        var fixture: NSWindow?
        var failure: String?
        var frameRate = 60
        var desktopContent = false
        var continuousTest = false
        var manualStopRequested = false
        var scheduledStop: Task<Void, Never>?
        do {
            let options = try VideoValidationOptions(arguments: arguments)
            frameRate = options.frameRate
            desktopContent = options.desktopContent
            continuousTest = options.continuousTest
            if desktopContent {
                session.start()
                let deadline = ContinuousClock.now.advanced(by: .seconds(15))
                while session.isBusy {
                    guard ContinuousClock.now < deadline else { throw ProbeFailure("Ekran hazırlığı zaman aşımına uğradı.") }
                    try await Task.sleep(for: .milliseconds(100))
                }
                guard session.hasDisplay, session.errorMessage == nil else {
                    throw ProbeFailure(session.errorMessage ?? "Sanal ekran açılamadı.")
                }
                print("{\"type\":\"desktop-ready\",\"preparationSeconds\":\(options.preparationSeconds),\"pid\":\(ProcessInfo.processInfo.processIdentifier)}")
                fflush(stdout)
                try await Task.sleep(for: .seconds(options.preparationSeconds))
                guard session.hasDisplay else { throw ProbeFailure("Hazırlık sırasında ekran kapandı.") }
            }
            session.startStreaming(host: options.host, port: options.port, durationSeconds: options.continuousTest ? nil : options.seconds, frameRate: frameRate, collectTimings: true, diagnosticFingerprint: options.fingerprint) { id in
                guard !desktopContent else { return }
                guard let screen = NSScreen.screens.first(where: {
                    ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id
                }) else { throw MediaPipelineError.invalidDisplay }
                let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.ignoresMouseEvents = true
                window.contentView = NSHostingView(rootView: DiagnosticPatternView(frameRate: frameRate, isStatic: options.staticPattern))
                window.setFrame(screen.frame, display: true)
                window.orderFrontRegardless()
                fixture = window
            }
            let deadline = ContinuousClock.now.advanced(by: .seconds(options.seconds + 25))
            var announcedActive = false
            while session.isBusy || session.isStreaming || session.experiment.isTransitioning {
                if session.experiment.isRunning && !announcedActive {
                    announcedActive = true
                    if options.continuousTest {
                        scheduledStop = Task {
                            do { try await Task.sleep(for: .seconds(options.seconds)) } catch { return }
                            guard session.experiment.isRunning else { return }
                            manualStopRequested = true
                            await session.stop()
                        }
                    }
                    print("{\"type\":\"video-active\",\"pid\":\(ProcessInfo.processInfo.processIdentifier)}")
                    fflush(stdout)
                }
                guard ContinuousClock.now < deadline else { throw ProbeFailure("Video deneyi zaman aşımına uğradı.") }
                try await Task.sleep(for: .milliseconds(100))
            }
            if let error = session.streamError ?? session.experiment.errorMessage { throw ProbeFailure(error) }
            guard session.streamedFrames > 0, (options.continuousTest ? manualStopRequested : session.experiment.elapsedSeconds == options.seconds) else {
                throw ProbeFailure("Video deneyi tamamlanmadı veya onaylanmış kare yok.")
            }
        } catch { failure = error.localizedDescription }
        scheduledStop?.cancel()
        await session.stop()
        fixture?.close()
        let restored = !session.hasDisplay
        let report = Report(passed: failure == nil && restored, acknowledgedFrames: session.streamedFrames,
                            encodedFrames: session.experiment.statistics.encodedFrames, frameRate: frameRate,
                            staticPattern: arguments.contains("--static-pattern"), desktopContent: desktopContent, continuousTest: continuousTest, manualStopRequested: manualStopRequested, restoredDisplay: restored,
                            encoding: session.experiment.statistics, transfer: session.streamStatistics, error: failure)
        if let data = try? JSONEncoder().encode(report) {
            FileHandle.standardOutput.write(data)
            FileHandle.standardOutput.write(Data("\n".utf8))
        }
        NSApplication.shared.terminate(nil)
    }
}
