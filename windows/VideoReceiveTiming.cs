using System.Diagnostics;

namespace MacBridge.Receiver;

// Owned by the decoder worker; read after that worker has joined. Fixed-size counters only.
internal sealed class VideoReceiveTiming
{
    private int decoded, written;
    private long decoderTotal, queueTotal, writeTotal;
    private long decoderMaximum, queueMaximum, writeMaximum, ageMaximum;
    private long lastQueue, lastDecoder, lastWrite, lastAge;
    private ulong? currentSequence, lastWrittenSequence;
    private string stage = "hazırlık";

    internal void BeginFrame(ulong sequence, long queueTicks)
    {
        currentSequence = sequence; stage = "kuyruk";
        lastQueue = queueTicks; lastDecoder = lastWrite = lastAge = 0;
    }

    internal void BeginDecode() { stage = "decoder"; }

    internal void RecordDecode(long queueTicks, long decoderTicks)
    {
        decoded++;
        queueTotal += queueTicks; decoderTotal += decoderTicks;
        queueMaximum = Math.Max(queueMaximum, queueTicks); decoderMaximum = Math.Max(decoderMaximum, decoderTicks);
        lastQueue = queueTicks; lastDecoder = decoderTicks;
        lastWrite = lastAge = 0;
        stage = "TLS onay yazımı";
    }

    internal void RecordWrite(ulong sequence, long writeTicks, long frameAgeTicks)
    {
        written++; writeTotal += writeTicks;
        writeMaximum = Math.Max(writeMaximum, writeTicks); ageMaximum = Math.Max(ageMaximum, frameAgeTicks);
        lastWrite = writeTicks; lastAge = frameAgeTicks; lastWrittenSequence = sequence;
        stage = "sonraki kare bekleniyor";
    }

    internal Snapshot GetSnapshot() => new(decoded, written, currentSequence, lastWrittenSequence, stage,
        Milliseconds(decoderTotal, decoded), Milliseconds(decoderMaximum),
        Milliseconds(queueTotal, decoded), Milliseconds(queueMaximum),
        Milliseconds(writeTotal, written), Milliseconds(writeMaximum), Milliseconds(ageMaximum),
        Milliseconds(lastQueue), Milliseconds(lastDecoder), Milliseconds(lastWrite), Milliseconds(lastAge));

    private static double Milliseconds(long ticks, int count = 1) => count == 0 ? 0 : ticks * 1000.0 / Stopwatch.Frequency / count;

    internal sealed record Snapshot(int Decoded, int Written, ulong? CurrentSequence, ulong? LastWrittenSequence, string Stage,
        double DecoderAverage, double DecoderMaximum, double QueueAverage, double QueueMaximum,
        double WriteAverage, double WriteMaximum, double AgeMaximum,
        double LastQueue, double LastDecoder, double LastWrite, double LastAge)
    {
        internal string Describe() =>
            $"Decoder çağrısı: {DecoderAverage:F2} ms ort / {DecoderMaximum:F2} ms maks · " +
            $"Decoder kuyruğu: {QueueAverage:F2} ms ort / {QueueMaximum:F2} ms maks · " +
            $"TLS onay yazımı: {WriteAverage:F2} ms ort / {WriteMaximum:F2} ms maks\n" +
            $"Son kare: {CurrentSequence?.ToString() ?? "yok"} · Son yazılan onay: {LastWrittenSequence?.ToString() ?? "yok"} · Aşama: {Stage}\n" +
            $"Son kare kuyruk/decoder/TLS: {LastQueue:F2}/{LastDecoder:F2}/{LastWrite:F2} ms · " +
            $"Alım→onay: {LastAge:F2} ms son / {AgeMaximum:F2} ms maks";
    }
}
