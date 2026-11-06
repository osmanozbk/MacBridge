import Foundation
import Testing
@testable import MacBridge

struct ReceiverProbeOptionsTests {
    private let pin = String(repeating: "AB", count: 32)

    @Test func exactFingerprintAndPrivateAddressAreRequired() throws {
        let options = try ReceiverProbeOptions(arguments: ["--probe-receiver", "--host=192.168.1.33", "--fingerprint=\(pin)"])
        #expect(options.fingerprint == Data(repeating: 0xAB, count: 32))
        #expect(options.port == 54433)
        for arguments in [
            ["--host=8.8.8.8", "--fingerprint=\(pin)"],
            ["--host=192.168.1.33"],
            ["--host=192.168.1.33", "--fingerprint=ZZ"],
            ["--host=192.168.1.33", "--fingerprint=" + "é" + String(repeating: "\u{0301}", count: 31)],
            ["--host=192.168.1.33", "--fingerprint=\(pin)", "--port=0"],
            ["--host=192.168.1.33", "--host=192.168.1.34", "--fingerprint=\(pin)"],
            ["--host=192.168.1.33", "--fingerprint=\(pin)", "--validate-capture"]
        ] {
            #expect(throws: ProbeFailure.self) { try ReceiverProbeOptions(arguments: arguments) }
        }
    }
}
