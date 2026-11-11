import Testing
@testable import MacBridge

struct VideoValidationOptionsTests {
    @Test func continuousCheckIsBoundedAndRequiresPairedMode() throws {
        let options = try VideoValidationOptions(arguments: ["--stream-paired", "--host=192.168.1.4", "--continuous-test", "--seconds=45"])
        #expect(options.continuousTest)
        #expect(options.seconds == 45)
        for arguments in [
            ["--validate-video", "--host=127.0.0.1", "--fingerprint=abc", "--continuous-test"],
            ["--stream-paired", "--host=192.168.1.4", "--continuous-test", "--seconds=1801"],
            ["--stream-paired", "--host=192.168.1.4", "--continuous-test", "--seconds=0"],
            ["--stream-paired", "--host=192.168.1.4", "--continuous-test", "--fingerprint=abc"]
        ] {
            #expect(throws: (any Error).self) { try VideoValidationOptions(arguments: arguments) }
        }
    }

    @Test func desktopPreparationAndDefaults() throws {
        let normal = try VideoValidationOptions(arguments: ["--stream-paired", "--host=192.168.1.4"])
        #expect(normal.frameRate == 60)
        #expect(!normal.desktopContent)
        #expect(normal.preparationSeconds == 0)
        let desktop = try VideoValidationOptions(arguments: ["--stream-paired", "--host=192.168.1.4", "--desktop-content"])
        #expect(desktop.desktopContent)
        #expect(desktop.preparationSeconds == 45)
    }
    @Test func desktopCannotExpandDiagnosticTrustScope() {
        for extra in [["--validate-video", "--desktop-content", "--fingerprint=abc"],
                      ["--stream-paired", "--desktop-content", "--static-pattern"],
                      ["--stream-paired", "--prepare-seconds=1"],
                      ["--stream-paired", "--desktop-content", "--prepare-seconds=121"],
                      ["--stream-paired", "--desktop-content", "--prepare-seconds=-1"],
                      ["--stream-paired", "--seconds=31"],
                      ["--stream-paired", "--seconds=5", "--seconds=10"]] {
            #expect(throws: (any Error).self) {
                try VideoValidationOptions(arguments: ["--host=127.0.0.1"] + extra)
            }
        }
    }
}
