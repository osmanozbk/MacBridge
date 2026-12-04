import CoreMedia
import CoreVideo
import Foundation
import ScreenCaptureKit

/// ScreenCaptureKit delivers frames on a dedicated serial queue. Encoder state
/// is locked internally. Failure and the synchronous pause gate share one lock.
final class CaptureOutput: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    let encoder: HardwareEncoder
    private let lock = NSLock()
    private var failure: String?
    private var acceptingSamples = true
    private var latestPixels: CVPixelBuffer?
    private var latestTime = CMTime.invalid
    private var pendingResumeScheduled = false

    init(encoder: HardwareEncoder) { self.encoder = encoder }

    var failureMessage: String? { lock.withLock { failure } }

    func suspend() { lock.withLock { acceptingSamples = false; latestPixels = nil } }

    func resumePending(on queue: DispatchQueue) {
        // Schedule only when backpressure left a raw image. One callback per credit;
        // the media queue checks the pause gate again before using this single slot.
        guard lock.withLock({
            guard acceptingSamples, latestPixels != nil, !pendingResumeScheduled else { return false }
            pendingResumeScheduled = true
            return true
        }) else { return }
        queue.async { [weak self] in
            guard let self else { return }
            lock.withLock {
                pendingResumeScheduled = false
                guard acceptingSamples, let pixels = latestPixels else { return }
                if encoder.encode(pixels, at: latestTime) { encoder.counters.recordRawReplay(); latestPixels = nil }
            }
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        lock.withLock {
            acceptingSamples = false
            latestPixels = nil
            failure = L10n.s("Screen capture stopped: \(error.localizedDescription)")
        }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of outputType: SCStreamOutputType) {
        guard outputType == .screen else { return }
        process(sample)
    }

    func process(_ sample: CMSampleBuffer) {
        lock.withLock {
            guard acceptingSamples else { return }
            encoder.counters.recordReceived()
            guard sample.isValid,
                  let attachments = CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false),
                  // Read one Foundation value without bridging every metadata key/value into Swift.
                  let metadata = (attachments as NSArray).firstObject as? NSDictionary,
                  let rawStatus = metadata[SCStreamFrameInfo.status.rawValue] as? Int,
                  let status = SCFrameStatus(rawValue: rawStatus) else {
                encoder.counters.recordInvalid()
                return
            }
            guard status == .complete else {
                encoder.counters.recordIgnored()
                if status == .blank || status == .suspended || status == .stopped {
                    acceptingSamples = false
                    latestPixels = nil
                    failure = L10n.s("Screen content is unavailable; the experiment was stopped.")
                }
                return
            }
            guard let pixels = sample.imageBuffer else {
                encoder.counters.recordInvalid()
                return
            }
            encoder.counters.recordCompleteCapture()
            if encoder.encode(pixels, at: sample.presentationTimeStamp) { latestPixels = nil }
            else if encoder.isBackpressured {
                // Keep only the newest raw state so a final static change is not lost.
                if latestPixels != nil && CMTimeCompare(sample.presentationTimeStamp, latestTime) > 0 {
                    encoder.counters.recordRawReplacement()
                }
                latestPixels = pixels
                latestTime = sample.presentationTimeStamp
            }
        }
    }
}
