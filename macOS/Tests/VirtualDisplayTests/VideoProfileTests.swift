import Testing
@testable import MacBridge

struct VideoProfileTests {
    @Test func onlySupportedProfilesAreAdvertised() throws {
        for fps in [30, 60] {
            let hello = try VideoPacket.hello(frameRate: fps)
            #expect(hello.count == 16)
            #expect(hello[8] == UInt8(fps))
            #expect(hello[9] == 1)
            #expect(hello[10...].allSatisfy { $0 == 0 })
        }
        for fps in [0, 24, 59, 61, 120] {
            #expect(throws: (any Error).self) { try VideoPacket.hello(frameRate: fps) }
        }
    }
}
