import AppKit
import CoreGraphics
import SwiftUI

/// Runs the real app pipeline using a generated moving window on the virtual
/// display. It emits counters as JSON, never screenshots or compressed content.
@MainActor
enum CaptureValidationRun {
    static func run(session: DisplaySession, frameRate: Int) async {
        let originalDisplays = onlineDisplays()
        var fixture: NSWindow?
        var stage = "display"
        var failure: String?
        do {
            session.start()
            try await waitUntil { !session.isBusy }
            guard session.hasDisplay, session.errorMessage == nil else {
                throw ValidationFailure(message: session.errorMessage ?? "Sanal ekran açılamadı.")
            }
            stage = "permission"
            guard CGPreflightScreenCaptureAccess() else { throw MediaPipelineError.permissionRequired }
            stage = "fixture"
            guard let screen = NSScreen.screens.first(where: {
                ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == session.displayID
            }) else { throw MediaPipelineError.invalidDisplay }
            let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.ignoresMouseEvents = true
            window.contentView = NSHostingView(rootView: DiagnosticPatternView(frameRate: frameRate))
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            fixture = window
            stage = "capture"
            session.startExperiment(frameRate: frameRate)
            try await waitUntil { !session.isBusy }
            guard session.experiment.isRunning else {
                throw ValidationFailure(message: session.experiment.errorMessage ?? "Deney başlamadı.")
            }
            try await waitUntil(timeout: .seconds(40)) {
                !session.experiment.isRunning && !session.experiment.isTransitioning
            }
            if let error = session.experiment.errorMessage { throw ValidationFailure(message: error) }
            guard session.experiment.statistics.encodedFrames > 0 else {
                throw ValidationFailure(message: "Kodlanmış görüntü alınamadı.")
            }
            stage = "complete"
        } catch {
            failure = error.localizedDescription
        }
        await session.stop()
        fixture?.close()
        let restored = onlineDisplays() == originalDisplays
        let report = Report(stage: stage, passed: failure == nil && restored,
                            frameRate: frameRate, elapsedSeconds: session.experiment.elapsedSeconds,
                            restoredDisplays: restored, error: failure,
                            statistics: session.experiment.statistics)
        do {
            let data = try JSONEncoder().encode(report)
            FileHandle.standardOutput.write(data)
            FileHandle.standardOutput.write(Data("\n".utf8))
        } catch {
            FileHandle.standardError.write(Data("Validation report encoding failed.\n".utf8))
        }
        NSApplication.shared.terminate(nil)
    }

    private static func waitUntil(timeout: Duration = .seconds(15), condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while !condition() {
            guard ContinuousClock.now < deadline else {
                throw ValidationFailure(message: "Doğrulama zaman aşımına uğradı.")
            }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    private static func onlineDisplays() -> Set<CGDirectDisplayID> {
        var ids = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count) == .success else { return [] }
        return Set(ids.prefix(Int(count)))
    }

    private struct Report: Encodable {
        let stage: String
        let passed: Bool
        let frameRate: Int
        let elapsedSeconds: Int
        let restoredDisplays: Bool
        let error: String?
        let statistics: EncodingStatistics
    }

    private struct ValidationFailure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
}
