import Foundation

struct EncodingStatistics: Sendable, Codable {
    var receivedFrames = 0
    var completeCaptureFrames = 0
    var captureSpanSeconds = 0.0
    var networkGateRejections = 0
    var pendingRawReplacements = 0
    var pendingRawReplaySubmissions = 0
    var submittedFrames = 0
    var encodedFrames = 0
    var skippedFrames = 0
    var invalidFrames = 0
    var ignoredFrames = 0
    var encodedBytes = 0
    var inFlight = 0
    var peakInFlight = 0
    var totalEncodeMilliseconds = 0.0
    var maxEncodeMilliseconds = 0.0
    var failureCode: Int32?

    var averageEncodeMilliseconds: Double {
        encodedFrames == 0 ? 0 : totalEncodeMilliseconds / Double(encodedFrames)
    }
}

/// VideoToolbox can finish synchronously or on another thread. All mutable data
/// is protected by this lock. At most two ticket timestamps are retained.
final class EncodingCounters: @unchecked Sendable {
    private let lock = NSLock()
    private var value = EncodingStatistics()
    private let collectCaptureTiming: Bool
    private var firstCaptureTime: UInt64?
    init(collectCaptureTiming: Bool = false) { self.collectCaptureTiming = collectCaptureTiming }
    private var nextTicket: UInt64 = 0
    private var pending: [UInt64: UInt64] = [:]

    func reserve() -> UInt64? {
        lock.withLock {
            guard pending.count < 2 else {
                value.skippedFrames += 1
                return nil
            }
            nextTicket &+= 1
            pending[nextTicket] = DispatchTime.now().uptimeNanoseconds
            value.submittedFrames += 1
            value.inFlight = pending.count
            value.peakInFlight = max(value.peakInFlight, value.inFlight)
            return nextTicket
        }
    }

    func finish(_ ticket: UInt64, status: Int32, bytes: Int, completedAt: UInt64? = nil) {
        lock.withLock {
            // Synchronous rejection and a callback must never release twice.
            guard let start = pending.removeValue(forKey: ticket) else { return }
            value.inFlight = pending.count
            if status != 0 {
                if value.failureCode == nil { value.failureCode = status }
            } else if bytes > 0 {
                let end = completedAt ?? DispatchTime.now().uptimeNanoseconds
                let milliseconds = Double(end >= start ? end - start : 0) / 1_000_000
                value.encodedFrames += 1
                value.encodedBytes += bytes
                value.totalEncodeMilliseconds += milliseconds
                value.maxEncodeMilliseconds = max(value.maxEncodeMilliseconds, milliseconds)
            } else {
                value.skippedFrames += 1
            }
        }
    }

    func recordFailure(_ status: Int32) {
        lock.withLock { if value.failureCode == nil { value.failureCode = status } }
    }

    func recordReceived() { lock.withLock { value.receivedFrames += 1 } }
    func recordCompleteCapture() { lock.withLock {
        value.completeCaptureFrames += 1
        if collectCaptureTiming {
            let now = DispatchTime.now().uptimeNanoseconds
            if let firstCaptureTime { value.captureSpanSeconds = Double(now - firstCaptureTime) / 1_000_000_000 }
            else { firstCaptureTime = now }
        }
    } }
    func recordNetworkGateRejection() { lock.withLock { value.networkGateRejections += 1; value.skippedFrames += 1 } }
    func recordRawReplacement() { lock.withLock { value.pendingRawReplacements += 1 } }
    func recordRawReplay() { lock.withLock { value.pendingRawReplaySubmissions += 1 } }
    func recordSkipped() { lock.withLock { value.skippedFrames += 1 } }
    func recordInvalid() { lock.withLock { value.invalidFrames += 1 } }
    func recordIgnored() { lock.withLock { value.ignoredFrames += 1 } }
    func snapshot() -> EncodingStatistics { lock.withLock { value } }
}
