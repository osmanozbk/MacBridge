import CoreMedia
import Foundation

/// MBV1: 1080p at 30 or 60 FPS, Annex B access units.
enum VideoPacket {
    // Windows Media Foundation converts microseconds to signed 100 ns units.
    static let maximumTimestampMicroseconds = Int64.max / 10
    static let maximumPayload = 2 * 1024 * 1024
    static func hello(frameRate: Int) throws -> Data {
        guard frameRate == 30 || frameRate == 60 else { throw MediaPipelineError.invalidFrameRate }
        return Data([77, 66, 86, 49, 7, 128, 4, 56, UInt8(frameRate), 1, 0, 0, 0, 0, 0, 0])
    }

    static func encode(_ sample: CMSampleBuffer, sequence: UInt64, origin: CMTime) throws -> Data {
        guard sample.isValid, let format = sample.formatDescription, let block = sample.dataBuffer,
              CMBlockBufferGetDataLength(block) > 0, CMBlockBufferGetDataLength(block) <= maximumPayload else {
            throw ProbeFailure(L10n.s("Invalid encoded frame size."))
        }
        let attachments = CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false) as? [[CFString: Any]]
        let key = (attachments?.first?[kCMSampleAttachmentKey_NotSync] as? Bool) != true
        var headerLength: Int32 = 0
        var parameterCount = 0
        var parameter: UnsafePointer<UInt8>?
        var parameterSize = 0
        guard CMVideoFormatDescriptionGetH264ParameterSetAtIndex(format, parameterSetIndex: 0,
            parameterSetPointerOut: &parameter, parameterSetSizeOut: &parameterSize,
            parameterSetCountOut: &parameterCount, nalUnitHeaderLengthOut: &headerLength) == noErr,
              headerLength == 4, (2...8).contains(parameterCount) else {
            throw ProbeFailure(L10n.s("Could not read the H.264 parameter set."))
        }
        var result = Data(repeating: 0, count: 32)
        result.reserveCapacity(min(maximumPayload + 32, CMBlockBufferGetDataLength(block) + 1024))
        let start = Data([0, 0, 0, 1])
        if key {
            for index in 0..<parameterCount {
                guard CMVideoFormatDescriptionGetH264ParameterSetAtIndex(format, parameterSetIndex: index,
                    parameterSetPointerOut: &parameter, parameterSetSizeOut: &parameterSize,
                    parameterSetCountOut: nil, nalUnitHeaderLengthOut: nil) == noErr,
                      let parameter, parameterSize > 0, parameterSize <= 65536,
                      result.count + 4 + parameterSize <= maximumPayload + 32 else {
                    throw ProbeFailure(L10n.s("The H.264 parameter limit was exceeded."))
                }
                result.append(start)
                result.append(parameter, count: parameterSize)
            }
        }
        var source = Data(count: CMBlockBufferGetDataLength(block))
        let sourceCount = source.count
        let copied = source.withUnsafeMutableBytes { buffer in
            CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: sourceCount, destination: buffer.baseAddress!)
        }
        guard copied == noErr else { throw ProbeFailure(L10n.s("Could not read the encoded frame.")) }
        var offset = 0
        var nalCount = 0
        while offset < source.count {
            guard source.count - offset >= 4 else { throw ProbeFailure(L10n.s("Incomplete H.264 NAL header.")) }
            let length = (0..<4).reduce(0) { ($0 << 8) | Int(source[offset + $1]) }
            offset += 4
            nalCount += 1
            guard length > 0, length <= source.count - offset, nalCount <= 1016,
                  result.count + 4 + length <= maximumPayload + 32 else { throw ProbeFailure(L10n.s("The H.264 NAL limit was exceeded.")) }
            result.append(start)
            source.withUnsafeBytes { buffer in
                result.append(buffer.bindMemory(to: UInt8.self).baseAddress!.advanced(by: offset), count: length)
            }
            offset += length
        }
        let timestamp = try timestampMicroseconds(sample.presentationTimeStamp, origin: origin)
        result.replaceSubrange(0..<4, with: Data("MBF1".utf8))
        put(UInt64(result.count - 32), in: &result, at: 4, bytes: 4)
        put(sequence, in: &result, at: 8, bytes: 8)
        put(timestamp, in: &result, at: 16, bytes: 8)
        result[24] = key ? 1 : 0
        return result
    }

    static func timestampMicroseconds(_ presentationTime: CMTime, origin: CMTime) throws -> UInt64 {
        let time = CMTimeConvertScale(CMTimeSubtract(presentationTime, origin), timescale: 1_000_000, method: .roundTowardZero)
        guard time.isNumeric, time.value >= 0, time.value <= maximumTimestampMicroseconds else {
            throw ProbeFailure(L10n.s("Invalid frame timestamp."))
        }
        return UInt64(time.value)
    }

    private static func put(_ value: UInt64, in data: inout Data, at offset: Int, bytes: Int) {
        for index in 0..<bytes { data[offset + index] = UInt8(truncatingIfNeeded: value >> ((bytes - index - 1) * 8)) }
    }
}
