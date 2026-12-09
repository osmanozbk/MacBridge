import Network
import Testing
@testable import MacBridge

@MainActor
struct ReceiverSelectionTests {
    private let pin = String(repeating: "A", count: 64)

    private func receiver(pairing: Bool = false, pin: String? = nil) throws -> DiscoveredReceiver {
        var record = ["v": "1", "ipv4": "192.168.1.15", "port": "54433"]
        if pairing { record["mode"] = "pair" }
        record["pin"] = pin
        return try #require(DiscoveredReceiver(name: "Windows", record: NWTXTRecord(record)))
    }

    @Test func onlyAnExactSavedPinCanConnect() throws {
        let device = try receiver(pin: pin)
        var reads = 0
        #expect(try EasyPairingModel.isSavedReceiver(device) { reads += 1; return pin })
        #expect(reads == 1)
        #expect(try !EasyPairingModel.isSavedReceiver(device) { nil })
        #expect(try !EasyPairingModel.isSavedReceiver(device) { String(repeating: "B", count: 64) })
    }

    @Test func deniedOrCancelledAccessIsNotAnUnpairedDevice() throws {
        let device = try receiver(pin: pin)
        var reads = 0
        #expect(throws: CancellationError.self) {
            try EasyPairingModel.isSavedReceiver(device) {
                reads += 1
                throw CancellationError()
            }
        }
        #expect(reads == 1)
    }

    @Test func pairingAndMissingPinsDoNotReadKeychain() throws {
        for device in [try receiver(pairing: true, pin: pin), try receiver()] {
            #expect(try !EasyPairingModel.isSavedReceiver(device) {
                Issue.record("An unready device must not request Keychain access")
                return pin
            })
        }
    }
}
