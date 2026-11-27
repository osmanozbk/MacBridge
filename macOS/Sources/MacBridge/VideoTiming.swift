import Foundation

struct DurationStatistics: Sendable, Codable {
    let samples: Int
    let averageMilliseconds: Double
    let maximumMilliseconds: Double
    let firstMilliseconds: Double?
    let steadyAverageMilliseconds: Double
}

/// Fixed-size numeric aggregate, owned by the caller's existing lock.
struct DurationAccumulator {
    private var count = 0
    private var totalMilliseconds = 0.0
    private var maximum = 0.0
    private var first: Double?

    mutating func record(nanoseconds: UInt64) {
        let milliseconds = Double(nanoseconds) / 1_000_000
        if first == nil { first = milliseconds }
        count += 1
        totalMilliseconds += milliseconds
        maximum = max(maximum, milliseconds)
    }
    var snapshot: DurationStatistics {
        DurationStatistics(samples: count,
            averageMilliseconds: count == 0 ? 0 : totalMilliseconds / Double(count),
            maximumMilliseconds: maximum, firstMilliseconds: first,
            steadyAverageMilliseconds: count <= 1 ? 0 : (totalMilliseconds - (first ?? 0)) / Double(count - 1))
    }
}

struct VideoTransferStatistics: Sendable, Codable {
    let frames: Int
    let bytes: Int
    let activeSeconds: Double
    let acknowledgedFramesPerSecond: Double
    let mediaSpanSeconds: Double
    let mediaFramesPerSecond: Double
    let packetPreparation: DurationStatistics
    // Local stack processing callback, not wire delivery or receiver acknowledgement.
    let sendProcessing: DurationStatistics
    // Includes TLS, both network directions, receiver scheduling, decode and presentation submission.
    // It is neither pure network RTT nor optical end-to-end latency.
    let acknowledgementRoundTrip: DurationStatistics
    let reservationCycle: DurationStatistics
    let failureDiagnostic: VideoFailureDiagnostic?
}

/// One immutable snapshot at failure; no frame history or wall-clock correlation.
struct VideoFailureDiagnostic: Sendable, Codable {
    let sequence: UInt64
    let packetBytes: Int
    let pendingMilliseconds: Double
    let timeoutHandlerDelayMilliseconds: Double?
    // Local stack completion only; not delivery to Windows.
    let localSendCompleted: Bool
    let localSendMilliseconds: Double?

    init(sequence: UInt64, packetBytes: Int, sentAt: UInt64, observedAt: UInt64,
         timeoutDeadline: UInt64?, sendCompletedAt: UInt64?) {
        self.sequence = sequence
        self.packetBytes = packetBytes
        pendingMilliseconds = Self.milliseconds(from: sentAt, to: observedAt)
        timeoutHandlerDelayMilliseconds = timeoutDeadline.map { Self.milliseconds(from: $0, to: observedAt) }
        localSendCompleted = sendCompletedAt != nil
        localSendMilliseconds = sendCompletedAt.map { Self.milliseconds(from: sentAt, to: $0) }
    }

    private static func milliseconds(from start: UInt64, to end: UInt64) -> Double {
        Double(end >= start ? end - start : 0) / 1_000_000
    }
}
