import Testing
@testable import MacBridge

struct CaptureValidationOptionsTests {
    @Test
    func defaultsAndBoundedLongRun() throws {
        let defaults = try CaptureValidationOptions(arguments: ["--validate-capture"])
        #expect(defaults.frameRate == 60)
        #expect(!defaults.staticPattern)
        #expect(!defaults.desktopContent)
        #expect(try CaptureValidationOptions(arguments: ["--desktop-content"]).desktopContent)
        #expect(try CaptureValidationOptions(arguments: ["--static-pattern"]).staticPattern)
        #expect(try CaptureValidationOptions(arguments: ["--fps=30"]).frameRate == 30)
        #expect(defaults.durationSeconds == 30)
        #expect(defaults.interruptAfterSeconds == nil)
        let manual = try CaptureValidationOptions(arguments: ["--expect-system-pause", "--duration=120"])
        #expect(manual.expectSystemPause)
        #expect(manual.interruptAfterSeconds == nil)
        let long = try CaptureValidationOptions(arguments: ["--fps=60", "--duration=1800", "--interrupt-after=5"])
        #expect(long.frameRate == 60)
        #expect(long.durationSeconds == 1800)
        #expect(long.interruptAfterSeconds == 5)
    }

    @Test
    func invalidOptionsFailInsteadOfSilentlyShorteningRun() {
        for arguments in [["--desktop-content", "--static-pattern"], ["--expect-system-pause", "--interrupt-after=5"], ["--change-display-mode"], ["--duration=0"], ["--duration=1801"], ["--duration=abc"],
                          ["--fps=24"], ["--duration=10", "--interrupt-after=10"],
                          ["--duration=10", "--interrupt-after=0"],
                          ["--duration=5", "--duration=30"], ["--druation=1800"]] {
            #expect(throws: MediaPipelineError.self) {
                try CaptureValidationOptions(arguments: arguments)
            }
        }
    }
}
