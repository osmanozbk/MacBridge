using System.Diagnostics;
using MacBridge.Receiver;

internal static class VideoReceiveTimingChecks
{
    internal static void Run()
    {
        static long Ticks(double milliseconds) => (long)(milliseconds * Stopwatch.Frequency / 1000);
        static void Require(bool accepted) { if (!accepted) throw new Exception("Video timing regression"); }
        static bool Near(double a, double b) => Math.Abs(a - b) < 0.001;
        var timing = new VideoReceiveTiming();
        var empty = timing.GetSnapshot();
        Require(empty.Decoded == 0 && empty.Written == 0 && empty.LastWrittenSequence == null);
        Require(empty.DecoderAverage == 0 && empty.WriteAverage == 0);
        timing.BeginFrame(0, Ticks(2));
        timing.BeginDecode();
        timing.RecordDecode(Ticks(2), Ticks(5));
        var partial = timing.GetSnapshot();
        Require(partial.CurrentSequence == 0 && partial.LastWrittenSequence == null);
        Require(partial.Decoded == 1 && partial.Written == 0 && Near(partial.DecoderAverage, 5));
        timing.RecordWrite(0, Ticks(3), Ticks(12));
        Require(timing.GetSnapshot().LastWrittenSequence == 0);
        timing.BeginFrame(1, Ticks(1));
        timing.BeginDecode();
        timing.RecordDecode(Ticks(1), Ticks(7));
        var awaitingWrite = timing.GetSnapshot();
        Require(awaitingWrite.CurrentSequence == 1 && awaitingWrite.LastWrittenSequence == 0);
        Require(awaitingWrite.Decoded == 2 && awaitingWrite.Written == 1);
        Require(Near(awaitingWrite.DecoderAverage, 6) && Near(awaitingWrite.WriteAverage, 3));
        Require(awaitingWrite.LastWrite == 0 && awaitingWrite.LastAge == 0);
        timing.RecordWrite(1, Ticks(300), Ticks(312));
        var complete = timing.GetSnapshot();
        Require(Near(complete.WriteMaximum, 300) && Near(complete.WriteAverage, 151.5));
        Require(Near(complete.DecoderMaximum, 7) && Near(complete.QueueMaximum, 2));
        Require(Near(complete.LastAge, 312) && Near(complete.AgeMaximum, 312));
        Require(partial.Written == 0 && partial.LastWrittenSequence == null);
        timing.BeginFrame(2, Ticks(300));
        var queuedFailure = timing.GetSnapshot();
        Require(queuedFailure.CurrentSequence == 2 && queuedFailure.LastWrittenSequence == 1);
        Require(queuedFailure.Stage == "kuyruk" && Near(queuedFailure.LastQueue, 300));
        Require(queuedFailure.LastDecoder == 0 && queuedFailure.LastWrite == 0);
        Console.WriteLine("PASS: bounded video timings retain partial decode/write stages, sequence zero, last frame and independent maxima");
    }
}
