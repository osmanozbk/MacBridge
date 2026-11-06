import CoreMedia
import CoreVideo
import Foundation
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
