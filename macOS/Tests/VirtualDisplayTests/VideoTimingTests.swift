import Foundation
import Testing
@testable import MacBridge

struct VideoTimingTests {
    @Test func boundedAggregateSeparatesWarmup() throws {
        var accumulator = DurationAccumulator()
        #expect(accumulator.snapshot.samples == 0)
        #expect(accumulator.snapshot.averageMilliseconds == 0)
        #expect(accumulator.snapshot.firstMilliseconds == nil)
        accumulator.record(nanoseconds: 100_000_000)
        accumulator.record(nanoseconds: 2_000_000)
        accumulator.record(nanoseconds: 4_000_000)
        let summary = accumulator.snapshot
        #expect(summary.samples == 3)
        #expect(abs(summary.averageMilliseconds - 106.0 / 3) < 0.000001)
        #expect(summary.firstMilliseconds == 100)
        #expect(summary.maximumMilliseconds == 100)
        #expect(summary.steadyAverageMilliseconds == 3)
        let data = try JSONEncoder().encode(summary)
        let decoded = try JSONDecoder().decode(DurationStatistics.self, from: data)
        #expect(decoded.steadyAverageMilliseconds == 3)
    }

    @Test func sourceAndGateCountersHaveDistinctMeaning() {
        let counters = EncodingCounters()
        counters.recordReceived()
        counters.recordCompleteCapture()
        counters.recordNetworkGateRejection()
        counters.recordRawReplacement()
        counters.recordRawReplay()
        let value = counters.snapshot()
        #expect(value.receivedFrames == 1)
        #expect(value.completeCaptureFrames == 1)
        #expect(value.networkGateRejections == 1)
        #expect(value.skippedFrames == 1)
        #expect(value.pendingRawReplacements == 1)
        #expect(value.pendingRawReplaySubmissions == 1)
        #expect(value.captureSpanSeconds == 0) // Disabled outside explicit diagnostics.
    }
}
