import Foundation

struct EncodingStatistics: Sendable, Codable {
    var receivedFrames = 0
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

    func finish(_ ticket: UInt64, status: Int32, bytes: Int) {
        lock.withLock {
            // Synchronous rejection and a callback must never release twice.
            guard let start = pending.removeValue(forKey: ticket) else { return }
            value.inFlight = pending.count
            if status != 0 {
                if value.failureCode == nil { value.failureCode = status }
            } else if bytes > 0 {
                let milliseconds = Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000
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
    func recordSkipped() { lock.withLock { value.skippedFrames += 1 } }
    func recordInvalid() { lock.withLock { value.invalidFrames += 1 } }
    func recordIgnored() { lock.withLock { value.ignoredFrames += 1 } }
    func snapshot() -> EncodingStatistics { lock.withLock { value } }
}
