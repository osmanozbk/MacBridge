import CoreGraphics
import Testing
@testable import MacBridge

@MainActor
struct CaptureExperimentTests {
    @Test func localCaptureRequiresFiniteDuration() async {
        let experiment = CaptureExperiment()
        await experiment.start(displayID: 0, frameRate: 60, durationSeconds: nil)
        #expect(!experiment.isRunning)
        #expect(!experiment.isTransitioning)
        #expect(experiment.errorMessage == MediaPipelineError.invalidDuration.localizedDescription)
    }

    @Test
    func mainDisplayAndMissingDisplayAreNeverCaptured() async {
        let experiment = CaptureExperiment()
        for id: CGDirectDisplayID in [0, CGMainDisplayID()] {
            await experiment.start(displayID: id, frameRate: 30)
            #expect(!experiment.isRunning)
            #expect(!experiment.isTransitioning)
            #expect(experiment.statistics.submittedFrames == 0)
            #expect(experiment.errorMessage == MediaPipelineError.invalidDisplay.localizedDescription)
        }
        await experiment.stop()
        await experiment.stop()
        #expect(!experiment.isTransitioning)
    }
}
