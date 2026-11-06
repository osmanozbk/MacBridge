import Foundation
import ScreenCaptureKit

/// ScreenCaptureKit delivers frames on a dedicated serial queue. Encoder state
/// is locked internally. Failure and the synchronous pause gate share one lock.
final class CaptureOutput: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    let encoder: HardwareEncoder
    private let lock = NSLock()
    private var failure: String?
    private var acceptingSamples = true

    init(encoder: HardwareEncoder) { self.encoder = encoder }

    var failureMessage: String? { lock.withLock { failure } }

    func suspend() { lock.withLock { acceptingSamples = false } }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        lock.withLock {
            acceptingSamples = false
            failure = "Ekran yakalama durdu: \(error.localizedDescription)"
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
                  let attachments = CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false)
                    as? [[SCStreamFrameInfo: Any]],
                  let rawStatus = attachments.first?[.status] as? Int,
                  let status = SCFrameStatus(rawValue: rawStatus) else {
                encoder.counters.recordInvalid()
                return
            }
            guard status == .complete else {
                encoder.counters.recordIgnored()
                if status == .blank || status == .suspended || status == .stopped {
                    acceptingSamples = false
                    failure = "Ekran içeriği kullanılamıyor; deney durduruldu."
                }
                return
            }
            guard let pixels = sample.imageBuffer else {
                encoder.counters.recordInvalid()
                return
            }
            encoder.encode(pixels, at: sample.presentationTimeStamp)
        }
    }
}
