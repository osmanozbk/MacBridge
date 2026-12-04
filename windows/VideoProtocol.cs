using System.Buffers.Binary;
using System.IO;

namespace MacBridge.Receiver;

internal sealed record VideoFrame(byte[] Payload, ulong Timestamp, bool Key, long ReceivedAt);

internal static class VideoProtocol
{
    internal const ulong MaximumTimestampMicroseconds = (ulong)(long.MaxValue / 10);
    internal const int MaximumPayload = 2 * 1024 * 1024;
    internal static ReadOnlySpan<byte> Hello => [77, 66, 86, 49, 7, 128, 4, 56, 30, 1, 0, 0, 0, 0, 0, 0];

    internal static int ValidateHello(ReadOnlySpan<byte> hello)
    {
        if (hello.Length != 16 || !hello[..8].SequenceEqual(Hello[..8]) ||
            (hello[8] != 30 && hello[8] != 60) || !hello[9..].SequenceEqual(Hello[9..]))
            throw new InvalidDataException(L10n.S("Unsupported video profile; MBV1 requires 1080p/30 or 1080p/60 H.264."));
        return hello[8];
    }

    internal sealed class Reader
    {
        private ulong sequence;
        private ulong timestamp;
        private readonly byte[] header = new byte[32];
        internal async Task<VideoFrame?> ReadAsync(Stream stream, CancellationToken token)
        {
            // EOF is clean only at an access-unit boundary. Partial headers/bodies fail.
            if (await stream.ReadAsync(header.AsMemory(0, 1), token) == 0) return null;
            await stream.ReadExactlyAsync(header.AsMemory(1), token);
            var length = ValidateHeader(header, sequence, timestamp);
            var payload = new byte[length];
            await stream.ReadExactlyAsync(payload, token);
            var key = header[24] == 1;
            ValidateAnnexB(payload, key, sequence == 0);
            timestamp = BinaryPrimitives.ReadUInt64BigEndian(header.AsSpan(16));
            sequence++;
            return new(payload, timestamp, key, System.Diagnostics.Stopwatch.GetTimestamp());
        }
    }

    internal static int ValidateHeader(ReadOnlySpan<byte> header, ulong sequence, ulong previousTime)
    {
        if (header.Length != 32 || !header[..4].SequenceEqual("MBF1"u8) || header[24] > 1 ||
            header[25..].IndexOfAnyExcept((byte)0) >= 0) throw new InvalidDataException(L10n.S("Invalid video header."));
        var length = BinaryPrimitives.ReadUInt32BigEndian(header[4..]);
        var time = BinaryPrimitives.ReadUInt64BigEndian(header[16..]);
        if (length < 5 || length > MaximumPayload || BinaryPrimitives.ReadUInt64BigEndian(header[8..]) != sequence ||
            (sequence == 0 ? time != 0 : time <= previousTime) || time > MaximumTimestampMicroseconds)
            throw new InvalidDataException(L10n.S("The video size, sequence or timestamp limit was exceeded."));
        return (int)length;
    }

    internal static void ValidateAnnexB(ReadOnlySpan<byte> data, bool key, bool first)
    {
        var offset = 0;
        var count = 0;
        var sps = false; var pps = false; var idr = false;
        while (offset < data.Length)
        {
            if (data.Length - offset < 5 || !data.Slice(offset, 4).SequenceEqual("\0\0\0\u0001"u8) || ++count > 1024)
                throw new InvalidDataException(L10n.S("Invalid Annex B boundary."));
            var type = data[offset + 4] & 31;
            if ((data[offset + 4] & 128) != 0 || type is not (1 or 5 or 6 or 7 or 8 or 9 or 12))
                throw new InvalidDataException(L10n.S("Unsupported H.264 NAL type."));
            sps |= type == 7; pps |= type == 8; idr |= type == 5;
            var next = data[(offset + 4)..].IndexOf("\0\0\0\u0001"u8);
            offset = next < 0 ? data.Length : offset + 4 + next;
        }
        if (key != idr || ((first || key) && !(sps && pps && idr)))
            throw new InvalidDataException(L10n.S("The stream must start with SPS/PPS and an IDR keyframe."));
    }
}
