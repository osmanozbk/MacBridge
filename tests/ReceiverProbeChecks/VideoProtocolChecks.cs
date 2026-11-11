using System.Buffers.Binary;
using MacBridge.Receiver;

internal static class VideoProtocolChecks
{
    internal static async Task RunAsync()
    {
        static void Require(bool condition, string message) { if (!condition) throw new InvalidOperationException(message); }
        static byte[] Packet(ulong sequence = 0, ulong timestamp = 0, bool key = true)
        {
            byte[] payload = key ? [0,0,0,1,0x67,1,0,0,0,1,0x68,1,0,0,0,1,0x65,1] : [0,0,0,1,0x41,1];
            var packet = new byte[32 + payload.Length];
            "MBF1"u8.CopyTo(packet);
            BinaryPrimitives.WriteUInt32BigEndian(packet.AsSpan(4), (uint)payload.Length);
            BinaryPrimitives.WriteUInt64BigEndian(packet.AsSpan(8), sequence);
            BinaryPrimitives.WriteUInt64BigEndian(packet.AsSpan(16), timestamp);
            packet[24] = key ? (byte)1 : (byte)0;
            payload.CopyTo(packet, 32);
            return packet;
        }
        static async Task Reject(byte[] packet)
        {
            try { await new VideoProtocol.Reader().ReadAsync(new FragmentedStream(packet), CancellationToken.None); }
            catch (Exception error) when (error is InvalidDataException or EndOfStreamException) { return; }
            throw new InvalidOperationException("Malformed video input was accepted");
        }
        Require(VideoProtocol.ValidateHello(VideoProtocol.Hello) == 30, "30 FPS compatibility");
        var hello60 = VideoProtocol.Hello.ToArray(); hello60[8] = 60;
        Require(VideoProtocol.ValidateHello(hello60) == 60, "60 FPS profile");
        var wrongHello = VideoProtocol.Hello.ToArray(); wrongHello[8] = 120;
        try { VideoProtocol.ValidateHello(wrongHello); throw new InvalidOperationException("Unsupported FPS accepted"); }
        catch (InvalidDataException) { }
        foreach (var offset in new[] { 0, 4, 6, 9, 10, 15 }) {
            var malformed = hello60.ToArray(); malformed[offset] = 255;
            try { VideoProtocol.ValidateHello(malformed); throw new InvalidOperationException("Malformed hello accepted"); }
            catch (InvalidDataException) { }
        }
        var first = Packet(); var second = Packet(1, 33333, false);
        using var valid = new FragmentedStream(first.Concat(second).ToArray());
        var reader = new VideoProtocol.Reader();
        Require((await reader.ReadAsync(valid, CancellationToken.None))?.Key == true, "Fragmented keyframe");
        Require((await reader.ReadAsync(valid, CancellationToken.None))?.Timestamp == 33333, "Fragmented delta frame");
        Require(await reader.ReadAsync(valid, CancellationToken.None) == null, "Clean boundary EOF");
        foreach (var time in new ulong[] { 120_000_001, 3_600_000_000, VideoProtocol.MaximumTimestampMicroseconds }) {
            using var longSession = new FragmentedStream(first.Concat(Packet(1, time, false)).ToArray());
            var longReader = new VideoProtocol.Reader();
            await longReader.ReadAsync(longSession, CancellationToken.None);
            Require((await longReader.ReadAsync(longSession, CancellationToken.None))?.Timestamp == time, "Long-session timestamp rejected");
        }
        foreach (var time in new[] { VideoProtocol.MaximumTimestampMicroseconds + 1, ulong.MaxValue }) {
            var header = Packet(1, time, false).AsSpan(0, 32).ToArray();
            var rejected = false;
            try { VideoProtocol.ValidateHeader(header, 1, 0); } catch (InvalidDataException) { rejected = true; }
            Require(rejected, "Media Foundation timestamp overflow accepted");
        }
        foreach (var size in new[] { 1, 12, 31, 33, first.Length - 1 }) await Reject(first[..size]);
        foreach (var offset in new[] { 0, 8, 16, 24, 25, 31, 32, 36 })
        { var bad = first.ToArray(); bad[offset] = 0xff; await Reject(bad); }
        var huge = first[..32]; BinaryPrimitives.WriteUInt32BigEndian(huge.AsSpan(4), uint.MaxValue); await Reject(huge);
        var noSps = first.ToArray(); noSps[36] = 0x61; await Reject(noSps);
        await Reject(Packet(0, 0, false));
        using var repeated = new FragmentedStream(first.Concat(Packet(1, 0)).ToArray());
        var repeatedReader = new VideoProtocol.Reader();
        await repeatedReader.ReadAsync(repeated, CancellationToken.None);
        var rejectedTime = false;
        try { await repeatedReader.ReadAsync(repeated, CancellationToken.None); } catch (InvalidDataException) { rejectedTime = true; }
        Require(rejectedTime, "Non-increasing timestamps accepted");
        Console.WriteLine("PASS: video fragmented reads, clean/partial EOF, length before allocation, header/reserved/sequence/time bounds, SPS/PPS/IDR and NAL validation");
    }
    private sealed class FragmentedStream(byte[] bytes) : MemoryStream(bytes)
    {
        public override ValueTask<int> ReadAsync(Memory<byte> buffer, CancellationToken token = default)
            => base.ReadAsync(buffer[..Math.Min(3, buffer.Length)], token);
    }
}
