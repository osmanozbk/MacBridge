import AppKit
import CoreGraphics
import SwiftUI

/// Explicit developer mode: capture only the app-owned virtual display, optionally with a test window.
/// Output contains only counters. It never saves pixels or modifies sleep settings.
@MainActor
enum CaptureValidationRun {
    static func run(session: DisplaySession, arguments: [String]) async {
        let originalDisplays = onlineDisplays()
        let initialPauseCount = session.systemPauseCount
        let initialDisplayChangeCount = session.displayChangeStopCount
        var options: CaptureValidationOptions?
        var fixture: NSWindow?
        var interruption: Task<Void, any Error>?
        var stage = "options"
        var failure: String?
        var maximumThermalState = ProcessInfo.processInfo.thermalState.rawValue
        do {
            let configuration = try CaptureValidationOptions(arguments: arguments)
            options = configuration
            stage = "display"
            session.start()
            try await waitUntil { !session.isBusy }
            guard session.hasDisplay, session.errorMessage == nil else {
                throw ValidationFailure(message: session.errorMessage ?? L10n.s("Could not open the virtual display."))
            }
            stage = "permission"
            guard CGPreflightScreenCaptureAccess() else { throw MediaPipelineError.permissionRequired }
            if !configuration.desktopContent {
                stage = "fixture"
                guard let screen = NSScreen.screens.first(where: {
                    ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == session.displayID
                }) else { throw MediaPipelineError.invalidDisplay }
                let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.ignoresMouseEvents = true
                window.contentView = NSHostingView(rootView: DiagnosticPatternView(frameRate: configuration.frameRate, isStatic: configuration.staticPattern))
                window.setFrame(screen.frame, display: true)
                window.orderFrontRegardless()
                fixture = window
            }
            stage = "capture"
            session.startExperiment(frameRate: configuration.frameRate, durationSeconds: configuration.durationSeconds)
            try await waitUntil { !session.isBusy }
            guard session.experiment.isRunning else {
                throw ValidationFailure(message: session.experiment.errorMessage ?? L10n.s("The experiment did not start."))
            }
            emit(Progress(elapsedSeconds: 0, statistics: session.experiment.statistics,
                          thermalState: thermalLabel(ProcessInfo.processInfo.thermalState)))
            if let seconds = configuration.interruptAfterSeconds {
                interruption = Task {
                    do { try await Task.sleep(for: .seconds(seconds)) }
                    catch { return }
                    // A process-local notification tests our handler. The Mac is not put to sleep.
                    if configuration.changeDisplayMode {
                        try changeOnlyOwnedDisplayMode(session.displayID)
                    } else {
                        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.willSleepNotification,
                                                                   object: NSWorkspace.shared)
                    }
                }
            }
            let deadline = ContinuousClock.now.advanced(by: .seconds(configuration.durationSeconds + 30))
            var lastProgress = 0
            while session.experiment.isRunning || session.experiment.isTransitioning {
                guard ContinuousClock.now < deadline else {
                    throw ValidationFailure(message: L10n.s("Validation timed out."))
                }
                maximumThermalState = max(maximumThermalState, ProcessInfo.processInfo.thermalState.rawValue)
                let elapsed = session.experiment.elapsedSeconds
                if elapsed >= lastProgress + 60 {
                    lastProgress = elapsed
                    emit(Progress(elapsedSeconds: elapsed, statistics: session.experiment.statistics,
                                  thermalState: thermalLabel(ProcessInfo.processInfo.thermalState)))
                }
                try await Task.sleep(for: .seconds(1))
            }
            if let interruption { try await interruption.value }
            try await waitUntil { !session.isBusy }
            if let error = session.experiment.errorMessage { throw ValidationFailure(message: error) }
            guard session.experiment.statistics.encodedFrames > 0 else {
                throw ValidationFailure(message: L10n.s("No encoded image was received."))
            }
            if configuration.interruptAfterSeconds != nil || configuration.expectSystemPause {
                let observed = configuration.changeDisplayMode
                    ? session.displayChangeStopCount > initialDisplayChangeCount
                    : session.systemPauseCount > initialPauseCount
                guard observed, !session.hasDisplay else {
                    throw ValidationFailure(message: L10n.s("The system event did not fully stop the session."))
                }
            } else {
                guard session.experiment.elapsedSeconds == configuration.durationSeconds else {
                    throw ValidationFailure(message: L10n.s("The experiment stopped early; the long test did not complete."))
                }
            }
            stage = "complete"
        } catch {
            failure = error.localizedDescription
        }
        interruption?.cancel()
        await session.stop()
        var fixtureRecovered: Bool?
        if let fixture {
            for _ in 0..<20 {
                if NSScreen.screens.contains(where: { $0.visibleFrame.intersects(fixture.frame) }) { break }
                try? await Task.sleep(for: .milliseconds(50))
            }
            fixtureRecovered = NSScreen.screens.contains { $0.visibleFrame.intersects(fixture.frame) }
            fixture.close()
        }
        let restored = onlineDisplays() == originalDisplays
        let report = Report(stage: stage, passed: failure == nil && restored,
                            frameRate: options?.frameRate ?? 0,
                            staticPattern: options?.staticPattern ?? false,
                            desktopContent: options?.desktopContent ?? false,
                            requestedDurationSeconds: options?.durationSeconds ?? 0,
                            elapsedSeconds: session.experiment.elapsedSeconds,
                            simulatedSleepNotification: options?.interruptAfterSeconds != nil && options?.changeDisplayMode == false,
                            systemPauseObserved: session.systemPauseCount > initialPauseCount,
                            displayModeChangeObserved: session.displayChangeStopCount > initialDisplayChangeCount,
                            maximumThermalState: maximumThermalState,
                            restoredDisplays: restored, fixtureRecoveredToVisibleScreen: fixtureRecovered,
                            error: failure, statistics: session.experiment.statistics)
        emit(report)
        NSApplication.shared.terminate(nil)
    }

    private static func waitUntil(timeout: Duration = .seconds(15), condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while !condition() {
            guard ContinuousClock.now < deadline else {
                throw ValidationFailure(message: L10n.s("Validation timed out."))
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

    private static func changeOnlyOwnedDisplayMode(_ id: CGDirectDisplayID) throws {
        guard id != 0, id != CGMainDisplayID(), CGDisplayIsInMirrorSet(id) == 0,
              let modes = CGDisplayCopyAllDisplayModes(id, nil) as? [CGDisplayMode],
              let mode = modes.first(where: { $0.width == 1280 && $0.height == 720 }) else {
            throw ValidationFailure(message: L10n.s("No virtual display mode was found for the test."))
        }
        guard CGDisplaySetDisplayMode(id, mode, nil) == .success else {
            throw ValidationFailure(message: L10n.s("Could not change the virtual display mode."))
        }
    }

    private static func thermalLabel(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: "nominal"
        case .fair: "fair"
        case .serious: "serious"
        case .critical: "critical"
        @unknown default: "unknown"
        }
    }

    private static func emit(_ value: some Encodable) {
        do {
            FileHandle.standardOutput.write(try JSONEncoder().encode(value))
            FileHandle.standardOutput.write(Data("\n".utf8))
        } catch {
            FileHandle.standardError.write(Data("Validation report encoding failed.\n".utf8))
        }
    }

    private struct Progress: Encodable {
        let type = "progress"
        let elapsedSeconds: Int
        let statistics: EncodingStatistics
        let thermalState: String
    }

    private struct Report: Encodable {
        let type = "result"
        let stage: String
        let passed: Bool
        let frameRate: Int
        let staticPattern: Bool
        let desktopContent: Bool
        let requestedDurationSeconds: Int
        let elapsedSeconds: Int
        let simulatedSleepNotification: Bool
        let systemPauseObserved: Bool
        let displayModeChangeObserved: Bool
        let maximumThermalState: Int
        let restoredDisplays: Bool
        let fixtureRecoveredToVisibleScreen: Bool?
        let error: String?
        let statistics: EncodingStatistics
    }

    private struct ValidationFailure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
}
