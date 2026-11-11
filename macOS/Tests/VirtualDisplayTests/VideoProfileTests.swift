import CoreMedia
import Testing
@testable import MacBridge

struct VideoProfileTests {
    @Test func longSessionTimestampsRemainRepresentableInReceiver() throws {
        for value: Int64 in [0, 120_000_000, 120_000_001, 3_600_000_000, VideoPacket.maximumTimestampMicroseconds] {
            #expect(try VideoPacket.timestampMicroseconds(CMTime(value: value, timescale: 1_000_000), origin: .zero) == UInt64(value))
        }
        for time in [CMTime.invalid, .indefinite, .positiveInfinity, .negativeInfinity,
                     CMTime(value: -1, timescale: 1_000_000),
                     CMTime(value: VideoPacket.maximumTimestampMicroseconds + 1, timescale: 1_000_000)] {
            #expect(throws: (any Error).self) { try VideoPacket.timestampMicroseconds(time, origin: .zero) }
        }
    }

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
