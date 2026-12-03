import CoreMedia
import CoreVideo
import Foundation
import VideoToolbox

/// Session access and shutdown are serialized by sessionLock. Output callbacks
/// only touch the separately locked counters, so synchronous callbacks cannot
/// deadlock shutdown or encode. No video data is retained by the counters.
final class HardwareEncoder: @unchecked Sendable {
    let counters: EncodingCounters
    let usesHardware: Bool
    let hardwarePropertyAvailable: Bool
    let frameRate: Int
    private let videoLink: (any VideoFrameSink)?
    private let onSample: (@Sendable (CMSampleBuffer) -> Void)?
    private let sessionLock = NSLock()
    private var session: VTCompressionSession?
    private var lastTimestamp = CMTime.invalid

    init(frameRate: Int, onSample: (@Sendable (CMSampleBuffer) -> Void)? = nil, videoLink: (any VideoFrameSink)? = nil) throws {
        counters = EncodingCounters(collectCaptureTiming: videoLink?.collectTimings == true)
        self.videoLink = videoLink
        self.onSample = onSample
        guard frameRate == 30 || frameRate == 60 else { throw MediaPipelineError.invalidFrameRate }
        self.frameRate = frameRate
        let specification: [CFString: Any] = [
            kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder: true,
            kVTVideoEncoderSpecification_EnableLowLatencyRateControl: true
        ]
        let attributes: [CFString: Any] = [
            kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
            kCVPixelBufferWidthKey: 1920,
            kCVPixelBufferHeightKey: 1080,
            kCVPixelBufferIOSurfacePropertiesKey: [:] as [String: Any]
        ]
        var candidate: VTCompressionSession?
        let status = VTCompressionSessionCreate(
            allocator: kCFAllocatorDefault, width: 1920, height: 1080,
            codecType: kCMVideoCodecType_H264, encoderSpecification: specification as CFDictionary,
            imageBufferAttributes: attributes as CFDictionary, compressedDataAllocator: nil,
            outputCallback: nil, refcon: nil, compressionSessionOut: &candidate
        )
        guard status == noErr, let candidate else {
            throw MediaPipelineError.videoToolbox("oluşturma", status)
        }
        do {
            let properties: [(CFString, CFTypeRef)] = [
                (kVTCompressionPropertyKey_RealTime, kCFBooleanTrue),
                (kVTCompressionPropertyKey_ProfileLevel, videoLink?.requiresBaselineProfile == true ? kVTProfileLevel_H264_Baseline_AutoLevel : kVTProfileLevel_H264_Main_AutoLevel),
                (kVTCompressionPropertyKey_AllowFrameReordering, kCFBooleanFalse),
                (kVTCompressionPropertyKey_ExpectedFrameRate, NSNumber(value: frameRate)),
                (kVTCompressionPropertyKey_AverageBitRate, NSNumber(value: 12_000_000)),
                (kVTCompressionPropertyKey_MaxKeyFrameIntervalDuration, NSNumber(value: 2)),
                (kVTCompressionPropertyKey_ColorPrimaries, kCVImageBufferColorPrimaries_ITU_R_709_2),
                (kVTCompressionPropertyKey_TransferFunction, kCVImageBufferTransferFunction_ITU_R_709_2),
                (kVTCompressionPropertyKey_YCbCrMatrix, kCVImageBufferYCbCrMatrix_ITU_R_709_2)
            ]
            for (key, value) in properties {
                let result = VTSessionSetProperty(candidate, key: key, value: value)
                guard result == noErr else { throw MediaPipelineError.videoToolbox("yapılandırma", result) }
            }
            let prepared = VTCompressionSessionPrepareToEncodeFrames(candidate)
            guard prepared == noErr else { throw MediaPipelineError.videoToolbox("hazırlama", prepared) }
            var hardware: Unmanaged<CFTypeRef>?
            let queried = VTSessionCopyProperty(candidate,
                key: kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder,
                allocator: kCFAllocatorDefault, valueOut: &hardware)
            let hardwareValue = hardware?.takeRetainedValue()
            // Some low-latency encoders don't expose the optional reporting property.
            // Creation still enforces RequireHardwareAcceleratedVideoEncoder; its
            // documented contract fails creation instead of selecting software.
            guard queried == kVTPropertyNotSupportedErr ||
                    (queried == noErr && (hardwareValue as? NSNumber)?.boolValue == true) else {
                throw MediaPipelineError.hardwareUnavailable
            }
            hardwarePropertyAvailable = queried == noErr
            usesHardware = true
            session = candidate
        } catch {
            VTCompressionSessionInvalidate(candidate)
            throw error
        }
    }

    var isBackpressured: Bool { videoLink?.hasReservedFrame == true }

    @discardableResult
    func encode(_ pixelBuffer: CVPixelBuffer, at timestamp: CMTime) -> Bool {
        sessionLock.withLock {
            guard let session else { return false }
            guard CVPixelBufferGetWidth(pixelBuffer) == 1920,
                  CVPixelBufferGetHeight(pixelBuffer) == 1080,
                  CVPixelBufferGetPixelFormatType(pixelBuffer) == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
                  timestamp.isNumeric,
                  !lastTimestamp.isNumeric || CMTimeCompare(timestamp, lastTimestamp) > 0 else {
                counters.recordInvalid()
                return false
            }
            let networkTicket = videoLink?.reserveFrame()
            if videoLink != nil && networkTicket == nil { counters.recordNetworkGateRejection(); return false }
            guard let ticket = counters.reserve() else {
                if let networkTicket { videoLink?.releaseFrame(networkTicket) }
                return false
            }
            lastTimestamp = timestamp
            let counters = counters
            let onSample = onSample
            let videoLink = videoLink
            var flags = VTEncodeInfoFlags()
            let result = VTCompressionSessionEncodeFrame(
                session, imageBuffer: pixelBuffer, presentationTimeStamp: timestamp,
                duration: CMTime(value: 1, timescale: Int32(frameRate)),
                frameProperties: videoLink?.consumeKeyFrameRequest() == true ? [kVTEncodeFrameOptionKey_ForceKeyFrame: true] as CFDictionary : nil, infoFlagsOut: &flags
            ) { status, _, sample in
                let completedAt = DispatchTime.now().uptimeNanoseconds
                let bytes = sample?.dataBuffer.map { CMBlockBufferGetDataLength($0) } ?? 0
                if status == noErr, let sample, bytes > 0 {
                    onSample?(sample)
                    if let networkTicket { videoLink?.submit(sample, ticket: networkTicket) }
                } else if let networkTicket { videoLink?.releaseFrame(networkTicket) }
                counters.finish(ticket, status: status, bytes: bytes, completedAt: completedAt)
            }
            if result != noErr {
                if let networkTicket { videoLink?.releaseFrame(networkTicket) }
                counters.finish(ticket, status: result, bytes: 0)
            } else if flags.contains(.frameDropped) {
                if let networkTicket { videoLink?.releaseFrame(networkTicket) }
                counters.finish(ticket, status: noErr, bytes: 0)
            }
            return result == noErr
        }
    }

    func shutdown() {
        sessionLock.withLock {
            guard let session else { return }
            let status = VTCompressionSessionCompleteFrames(session, untilPresentationTimeStamp: .invalid)
            if status != noErr { counters.recordFailure(status) }
            VTCompressionSessionInvalidate(session)
            self.session = nil
        }
    }

    deinit { shutdown() }
}
