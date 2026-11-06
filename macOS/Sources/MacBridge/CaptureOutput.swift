import Foundation
import ScreenCaptureKit

/// ScreenCaptureKit delivers frames on a dedicated serial queue. Encoder state
/// is locked internally. The only other mutable field, failure, has its own lock.
final class CaptureOutput: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    let encoder: HardwareEncoder
    private let lock = NSLock()
    private var failure: String?

    init(encoder: HardwareEncoder) { self.encoder = encoder }

    var failureMessage: String? { lock.withLock { failure } }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        lock.withLock { failure = "Ekran yakalama durdu: \(error.localizedDescription)" }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of outputType: SCStreamOutputType) {
        guard outputType == .screen else { return }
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
                lock.withLock { failure = "Ekran içeriği kullanılamıyor; deney durduruldu." }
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
