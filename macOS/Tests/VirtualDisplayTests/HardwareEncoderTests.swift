import CoreMedia
import CoreVideo
import Foundation
import ScreenCaptureKit
import Testing
@testable import MacBridge

@Suite(.serialized)
struct HardwareEncoderTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_MEDIA_TEST"] == "1"))
    func hardwareEncodingAndShutdown() async throws {
        for frameRate in [30, 60] {
            let encoder = try HardwareEncoder(frameRate: frameRate)
            defer { encoder.shutdown() }
            #expect(encoder.usesHardware)
            let pixels = try makePixels()
            for frame in 0..<frameRate {
                // This immutable synthetic surface may be retained by VideoToolbox.
                encoder.encode(pixels, at: CMTime(value: Int64(frame), timescale: Int32(frameRate)))
                try await Task.sleep(for: .nanoseconds(Int64(1_000_000_000 / frameRate)))
            }
            encoder.shutdown()
            encoder.shutdown()
            let result = encoder.counters.snapshot()
            #expect(result.encodedFrames > 0)
            #expect(result.encodedBytes > 0)
            #expect(result.peakInFlight <= 2)
            #expect(result.inFlight == 0)
            #expect(result.failureCode == nil)
            #expect(result.invalidFrames == 0)
            #expect(!encoder.encode(pixels, at: CMTime(value: 2, timescale: 1)))
            print("Hardware \(frameRate) FPS (reportingProperty=\(encoder.hardwarePropertyAvailable)): encoded=\(result.encodedFrames), skipped=\(result.skippedFrames), peak=\(result.peakInFlight), meanMs=\(result.averageEncodeMilliseconds), bytes=\(result.encodedBytes)")
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_MEDIA_TEST"] == "1"))
    func invalidInputIsRejected() throws {
        let encoder = try HardwareEncoder(frameRate: 30)
        defer { encoder.shutdown() }
        let pixels = try makePixels()
        #expect(!encoder.encode(pixels, at: .invalid))
        #expect(encoder.encode(pixels, at: .zero))
        #expect(!encoder.encode(pixels, at: .zero))
        let wrongSize = try makePixels(width: 1280, height: 720)
        #expect(!encoder.encode(wrongSize, at: CMTime(value: 1, timescale: 30)))
        encoder.shutdown()
        #expect(encoder.counters.snapshot().invalidFrames == 3)
        #expect(encoder.counters.snapshot().failureCode == nil)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_MEDIA_TEST"] == "1"))
    func synchronousPauseRejectsFurtherSamples() throws {
        let encoder = try HardwareEncoder(frameRate: 30)
        defer { encoder.shutdown() }
        let output = CaptureOutput(encoder: encoder)
        let pixels = try makePixels()
        var description: CMVideoFormatDescription?
        try #require(CMVideoFormatDescriptionCreateForImageBuffer(allocator: kCFAllocatorDefault,
            imageBuffer: pixels, formatDescriptionOut: &description) == noErr)
        var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30),
                                       presentationTimeStamp: .zero, decodeTimeStamp: .invalid)
        var sample: CMSampleBuffer?
        try #require(CMSampleBufferCreateReadyWithImageBuffer(allocator: kCFAllocatorDefault,
            imageBuffer: pixels, formatDescription: try #require(description),
            sampleTiming: &timing, sampleBufferOut: &sample) == noErr)
        let buffer = try #require(sample)
        output.process(buffer) // Deliberately missing SCK metadata; received, then rejected.
        #expect(encoder.counters.snapshot().receivedFrames == 1)
        output.suspend()
        for _ in 0..<100 { output.process(buffer) }
        #expect(encoder.counters.snapshot().receivedFrames == 1)
        #expect(encoder.counters.snapshot().submittedFrames == 0)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_MEDIA_TEST"] == "1"))
    func annexBPacketAndMalformedLength() throws {
        let box = EncodedSampleBox()
        let encoder = try HardwareEncoder(frameRate: 30, onSample: { box.save($0) })
        let pixels = try makePixels()
        #expect(encoder.encode(pixels, at: .zero))
        encoder.shutdown()
        let sample = try #require(box.load())
        let packet = try VideoPacket.encode(sample, sequence: 0, origin: .zero)
        #expect(packet.prefix(4) == Data("MBF1".utf8))
        #expect(packet[24] == 1)
        #expect(packet.count > 32 && packet.count <= VideoPacket.maximumPayload + 32)
        #expect(packet[32..<36] == Data([0, 0, 0, 1]))
        #expect(throws: (any Error).self) { try VideoPacket.encode(sample, sequence: 0, origin: CMTime(value: 1, timescale: 1)) }
        let block = try #require(sample.dataBuffer)
        let corrupt: [UInt8] = [255, 255, 255, 255]
        #expect(corrupt.withUnsafeBytes { CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: 4) } == noErr)
        #expect(throws: (any Error).self) { try VideoPacket.encode(sample, sequence: 0, origin: .zero) }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MACBRIDGE_MEDIA_TEST"] == "1"))
    func frameMetadataKeepsInvalidIdleCompleteAndBlankBehavior() throws {
        let encoder = try HardwareEncoder(frameRate: 30)
        defer { encoder.shutdown() }
        let output = CaptureOutput(encoder: encoder)
        let pixels = try makePixels()
        var description: CMVideoFormatDescription?
        try #require(CMVideoFormatDescriptionCreateForImageBuffer(allocator: kCFAllocatorDefault,
            imageBuffer: pixels, formatDescriptionOut: &description) == noErr)
        var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30),
                                       presentationTimeStamp: .zero, decodeTimeStamp: .invalid)
        var sample: CMSampleBuffer?
        try #require(CMSampleBufferCreateReadyWithImageBuffer(allocator: kCFAllocatorDefault,
            imageBuffer: pixels, formatDescription: try #require(description), sampleTiming: &timing,
            sampleBufferOut: &sample) == noErr)
        let buffer = try #require(sample)
        let attachments = try #require(CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: true))
        let metadata = try #require((attachments as NSArray).firstObject as? NSMutableDictionary)
        output.process(buffer) // No status.
        metadata[SCStreamFrameInfo.status.rawValue] = "invalid"
        output.process(buffer)
        metadata[SCStreamFrameInfo.status.rawValue] = 999
        output.process(buffer)
        metadata[SCStreamFrameInfo.status.rawValue] = SCFrameStatus.idle.rawValue
        output.process(buffer)
        #expect(encoder.counters.snapshot().invalidFrames == 2)
        #expect(encoder.counters.snapshot().ignoredFrames == 2) // Unknown numeric status and idle.
        #expect(encoder.counters.snapshot().submittedFrames == 0)
        metadata[SCStreamFrameInfo.status.rawValue] = SCFrameStatus.complete.rawValue
        output.process(buffer)
        metadata[SCStreamFrameInfo.status.rawValue] = SCFrameStatus.blank.rawValue
        output.process(buffer)
        let received = encoder.counters.snapshot().receivedFrames
        metadata[SCStreamFrameInfo.status.rawValue] = SCFrameStatus.complete.rawValue
        output.process(buffer) // Blank must have closed the acceptance gate.
        encoder.shutdown()
        #expect(output.failureMessage != nil)
        #expect(encoder.counters.snapshot().receivedFrames == received)
        #expect(encoder.counters.snapshot().completeCaptureFrames == 1)
        #expect(encoder.counters.snapshot().encodedFrames == 1)
        #expect(encoder.counters.snapshot().inFlight == 0)
    }

    private func makePixels(width: Int = 1920, height: Int = 1080) throws -> CVPixelBuffer {
        var pixels: CVPixelBuffer?
        let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary
        try #require(CVPixelBufferCreate(kCFAllocatorDefault, width, height,
            kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, attributes, &pixels) == kCVReturnSuccess)
        let result = try #require(pixels)
        try #require(CVPixelBufferLockBaseAddress(result, []) == kCVReturnSuccess)
        defer { CVPixelBufferUnlockBaseAddress(result, []) }
        for plane in 0..<CVPixelBufferGetPlaneCount(result) {
            let address = try #require(CVPixelBufferGetBaseAddressOfPlane(result, plane))
            memset(address, plane == 0 ? 96 : 128,
                   CVPixelBufferGetBytesPerRowOfPlane(result, plane) * CVPixelBufferGetHeightOfPlane(result, plane))
        }
        return result
    }
}

private final class EncodedSampleBox: @unchecked Sendable {
    private let lock = NSLock()
    private var value: CMSampleBuffer?
    func save(_ sample: CMSampleBuffer) { lock.withLock { value = sample } }
    func load() -> CMSampleBuffer? { lock.withLock { value } }
}
