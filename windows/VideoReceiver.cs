using System.Diagnostics;
using System.IO;
using System.Net.Security;
using System.Runtime.ExceptionServices;
using System.Runtime.InteropServices;
using System.Threading.Channels;

namespace MacBridge.Receiver;

internal static class VideoReceiver
{
    internal static async Task ReceiveAsync(SslStream stream, IntPtr window, IProgress<ProbeUpdate> progress, CancellationToken token)
    {
        using var session = CancellationTokenSource.CreateLinkedTokenSource(token);
        var hello = new byte[16];
        var frameRate = 0;
        using (var preface = CancellationTokenSource.CreateLinkedTokenSource(session.Token))
        {
            preface.CancelAfter(TimeSpan.FromSeconds(5));
            await stream.ReadExactlyAsync(hello, preface.Token);
            frameRate = VideoProtocol.ValidateHello(hello);
        }
        var channel = Channel.CreateBounded<VideoFrame>(new BoundedChannelOptions(2)
        { SingleReader = true, SingleWriter = true, FullMode = BoundedChannelFullMode.Wait });
        var ready = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        Exception? failure = null;
        ulong decodedSequence = 0;
        var received = 0;
        var rendered = 0;
        var timings = new VideoReceiveTiming();
        var worker = Task.Factory.StartNew(() =>
        {
            IntPtr decoder = IntPtr.Zero;
            try
            {
                Marshal.ThrowExceptionForHR(MBVideoCreateWithFrameRate(window, (uint)frameRate, out decoder));
                ready.TrySetResult();
                while (channel.Reader.WaitToReadAsync(session.Token).AsTask().GetAwaiter().GetResult())
                {
                    while (channel.Reader.TryRead(out var frame))
                    {
                        session.Token.ThrowIfCancellationRequested();
                        var dequeuedAt = Stopwatch.GetTimestamp();
                        timings.BeginFrame(decodedSequence, dequeuedAt - frame.ReceivedAt);
                        if (Stopwatch.GetElapsedTime(frame.ReceivedAt, dequeuedAt) > TimeSpan.FromMilliseconds(250))
                            throw new IOException(L10n.S("The decode queue exceeded the 250 ms limit."));
                        timings.BeginDecode();
                        Marshal.ThrowExceptionForHR(MBVideoSubmit(decoder, frame.Payload, (uint)frame.Payload.Length,
                            checked((long)frame.Timestamp), frame.Key, out var displayed));
                        var decoderDuration = Stopwatch.GetTimestamp() - dequeuedAt;
                        timings.RecordDecode(dequeuedAt - frame.ReceivedAt, decoderDuration);
                        Volatile.Write(ref rendered, checked((int)displayed));
                        var acknowledgement = new byte[12];
                        "MBA1"u8.CopyTo(acknowledgement);
                        System.Buffers.Binary.BinaryPrimitives.WriteUInt64BigEndian(acknowledgement.AsSpan(4), decodedSequence++);
                        var writeStartedAt = Stopwatch.GetTimestamp();
                        stream.WriteAsync(acknowledgement, session.Token).AsTask().GetAwaiter().GetResult();
                        var writtenAt = Stopwatch.GetTimestamp();
                        timings.RecordWrite(decodedSequence - 1, writtenAt - writeStartedAt, writtenAt - frame.ReceivedAt);
                    }
                }
            }
            catch (Exception error)
            {
                Interlocked.CompareExchange(ref failure, error, null);
                ready.TrySetException(error);
                session.Cancel();
                throw;
            }
            finally { if (decoder != IntPtr.Zero) MBVideoDestroy(decoder); }
        }, CancellationToken.None, TaskCreationOptions.LongRunning, TaskScheduler.Default);
        Exception? receivingError = null;
        try
        {
            await ready.Task.WaitAsync(session.Token);
            await stream.WriteAsync("MBV1"u8.ToArray(), session.Token);
            await stream.FlushAsync(session.Token);
            progress.Report(new(L10n.F($"Video receiver ready · 1080p/{frameRate} · D3D11 NV12"), Kind: ProbeUpdateKind.Receiving));
            var reader = new VideoProtocol.Reader();
            var lastReport = DeveloperTools.IsEnabled ? Stopwatch.GetTimestamp() : 0;
            while (await reader.ReadAsync(stream, session.Token) is { } frame)
            {
                await channel.Writer.WriteAsync(frame, session.Token).AsTask().WaitAsync(TimeSpan.FromMilliseconds(100), session.Token);
                received++;
                if (DeveloperTools.IsEnabled && Stopwatch.GetElapsedTime(lastReport) >= TimeSpan.FromSeconds(1))
                {
                    lastReport = Stopwatch.GetTimestamp();
                    progress.Report(new(L10n.F($"Received: {received} · Displayed: {Volatile.Read(ref rendered)} · D3D11 NV12")));
                }
            }
        }
        catch (Exception error) { receivingError = error; session.Cancel(); }
        finally
        {
            channel.Writer.TryComplete();
            try { await worker; } catch (Exception) when (worker.IsFaulted || worker.IsCanceled) { }
        }
        var diagnostic = L10n.F($"Video diagnostics · Received: {received} · Displayed: {rendered}\n{timings.GetSnapshot().Describe()}");
        if (Volatile.Read(ref failure) is { } decoderError && decoderError is not OperationCanceledException)
        {
            decoderError.Data["VideoTiming"] = diagnostic;
            ExceptionDispatchInfo.Capture(decoderError).Throw();
        }
        if (receivingError != null)
        {
            receivingError.Data["VideoTiming"] = diagnostic;
            ExceptionDispatchInfo.Capture(receivingError).Throw();
        }
        if (received == 0 || rendered == 0) throw new IOException(L10n.S("No video was displayed; check the decoder/driver output."));
        progress.Report(new(L10n.F($"Video completed · Received: {received} · Displayed: {rendered}\n") + timings.GetSnapshot().Describe(), Kind: ProbeUpdateKind.Completed));
    }

    [DllImport("MacBridge.Video.dll", ExactSpelling = true)]
    private static extern int MBVideoCreateWithFrameRate(IntPtr window, uint frameRate, out IntPtr decoder);
    [DllImport("MacBridge.Video.dll", ExactSpelling = true)]
    private static extern int MBVideoSubmit(IntPtr decoder, byte[] data, uint size, long microseconds,
        [MarshalAs(UnmanagedType.Bool)] bool key, out uint rendered);
    [DllImport("MacBridge.Video.dll", ExactSpelling = true)]
    private static extern void MBVideoDestroy(IntPtr decoder);
}
