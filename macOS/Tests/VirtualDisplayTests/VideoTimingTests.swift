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

    @Test func failedFrameSnapshotDistinguishesZeroSequenceAndUnfinishedSend() throws {
        let waiting = VideoFailureDiagnostic(sequence: 0, packetBytes: 1024, sentAt: 1_000_000,
            observedAt: 251_000_000, timeoutDeadline: 250_000_000, sendCompletedAt: nil)
        let restored = try JSONDecoder().decode(VideoFailureDiagnostic.self, from: JSONEncoder().encode(waiting))
        #expect(restored.sequence == 0)
        #expect(restored.pendingMilliseconds == 250)
        #expect(restored.timeoutHandlerDelayMilliseconds == 1)
        #expect(!restored.localSendCompleted)
        #expect(restored.localSendMilliseconds == nil)
        let disconnected = VideoFailureDiagnostic(sequence: 7, packetBytes: 64, sentAt: 3_000_000,
            observedAt: 2_000_000, timeoutDeadline: nil, sendCompletedAt: 4_000_000)
        #expect(disconnected.pendingMilliseconds == 0) // No unsigned underflow on a reversed observation.
        #expect(disconnected.timeoutHandlerDelayMilliseconds == nil)
        #expect(disconnected.localSendCompleted)
        #expect(disconnected.localSendMilliseconds == 1)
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
