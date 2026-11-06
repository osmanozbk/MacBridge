import Foundation
import Testing
@testable import MacBridge

struct EncodingCountersTests {
    @Test
    func concurrentSubmissionRemainsBoundedAndCompletionIsIdempotent() async {
        let counters = EncodingCounters()
        let tickets = await withTaskGroup(of: UInt64?.self, returning: [UInt64].self) { group in
            for _ in 0..<128 { group.addTask { counters.reserve() } }
            var result: [UInt64] = []
            for await ticket in group { if let ticket { result.append(ticket) } }
            return result
        }
        #expect(tickets.count == 2)
        #expect(counters.snapshot().inFlight == 2)
        #expect(counters.snapshot().peakInFlight == 2)
        #expect(counters.snapshot().skippedFrames == 126)
        for ticket in tickets {
            counters.finish(ticket, status: 0, bytes: 128)
            counters.finish(ticket, status: -1, bytes: 256)
        }
        let result = counters.snapshot()
        #expect(result.inFlight == 0)
        #expect(result.encodedFrames == 2)
        #expect(result.encodedBytes == 256)
        #expect(result.failureCode == nil)
        #expect(counters.reserve() != nil)
    }

    @Test
    func failedAndDroppedFramesReleaseCapacity() throws {
        let counters = EncodingCounters()
        let first = try #require(counters.reserve())
        let second = try #require(counters.reserve())
        counters.finish(first, status: -1234, bytes: 0)
        counters.finish(second, status: 0, bytes: 0)
        #expect(counters.snapshot().inFlight == 0)
        #expect(counters.snapshot().failureCode == -1234)
        #expect(counters.snapshot().skippedFrames == 1)
        #expect(counters.snapshot().encodedFrames == 0)
    }
}
