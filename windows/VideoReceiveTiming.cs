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
    private string stage = "preparing";

    internal void BeginFrame(ulong sequence, long queueTicks)
    {
        currentSequence = sequence; stage = "queue";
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
        stage = "writing TLS acknowledgement";
    }

    internal void RecordWrite(ulong sequence, long writeTicks, long frameAgeTicks)
    {
        written++; writeTotal += writeTicks;
        writeMaximum = Math.Max(writeMaximum, writeTicks); ageMaximum = Math.Max(ageMaximum, frameAgeTicks);
        lastWrite = writeTicks; lastAge = frameAgeTicks; lastWrittenSequence = sequence;
        stage = "waiting for next frame";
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
            L10n.F($"Decoder call: {DecoderAverage:F2} ms avg / {DecoderMaximum:F2} ms max · ") +
            L10n.F($"Decoder queue: {QueueAverage:F2} ms avg / {QueueMaximum:F2} ms max · ") +
            L10n.F($"TLS acknowledgement write: {WriteAverage:F2} ms avg / {WriteMaximum:F2} ms max\n") +
            L10n.F($"Last frame: {CurrentSequence?.ToString() ?? L10n.S("none")} · Last written acknowledgement: {LastWrittenSequence?.ToString() ?? L10n.S("none")} · Stage: {L10n.S(Stage)}\n") +
            L10n.F($"Last frame queue/decoder/TLS: {LastQueue:F2}/{LastDecoder:F2}/{LastWrite:F2} ms · ") +
            L10n.F($"Receive→acknowledge: {LastAge:F2} ms last / {AgeMaximum:F2} ms max");
    }
}
