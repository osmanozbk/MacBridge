using System.Net;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography;
using System.Text.Json;
using MacBridge.Receiver;

static void Require(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}

if (args.Contains("--serve-easy-pairing")) { await EasyPairingChecks.ServeAsync(); return; }
if (args.Contains("--advertisement-check")) { await EasyPairingChecks.AdvertisementAsync(); return; }
if (args.Contains("--easy-pairing")) { await EasyPairingChecks.RunAsync(); return; }

if (args.Contains("--video-listener")) { await VideoListenerChecks.RunAsync(); return; }

if (args.Contains("--video-protocol")) { LocalizationChecks.Run(); VideoReceiveTimingChecks.Run(); await VideoProtocolChecks.RunAsync(); return; }

foreach (var address in new[] { "10.0.0.1", "172.16.0.1", "172.31.255.254", "192.168.1.33" })
    Require(ReceiverProbeServer.IsPrivateIPv4(IPAddress.Parse(address)), address);
foreach (var address in new[] { "0.0.0.0", "127.0.0.1", "172.15.0.1", "172.32.0.1", "8.8.8.8", "::1" })
    Require(!ReceiverProbeServer.IsPrivateIPv4(IPAddress.Parse(address)), address);

if (args.FirstOrDefault(a => a.StartsWith("--serve-paired=") || a.StartsWith("--serve-video=")) is { } pairedArgument)
{
    using var pairedIdentity = DeviceIdentity.CreateServer();
    using var pairedCancellation = new CancellationTokenSource(TimeSpan.FromSeconds(90));
    var video = pairedArgument.StartsWith("--serve-video=");
    var approved = CertificatePin.Normalize(pairedArgument[(pairedArgument.IndexOf('=') + 1)..]);
    var pairedProgress = new Progress<ProbeUpdate>(update =>
    {
        if (update.Fingerprint != null) Console.WriteLine(JsonSerializer.Serialize(new { fingerprint = update.Fingerprint, port = 54434 }));
    });
    var videoFrames = 0;
    async Task ReceiveVideo(SslStream tls, CancellationToken token)
    {
        var hello = new byte[16];
        await tls.ReadExactlyAsync(hello, token);
        VideoProtocol.ValidateHello(hello);
        await tls.WriteAsync(args.Contains("--wrong-ready") ? "MBP2"u8.ToArray() : "MBV1"u8.ToArray(), token);
        var reader = new VideoProtocol.Reader();
        while (await reader.ReadAsync(tls, token) is { } frame)
        {
            if (frame.Payload.Length == 0) throw new InvalidOperationException("Empty access unit");
            videoFrames++;
            if (args.Contains("--delay-ack")) await Task.Delay(80, token);
            if (args.Contains("--resize-ack") && videoFrames == 2) await Task.Delay(400, token);
            if (args.Contains("--disconnect")) break;
            if (args.Contains("--stall")) continue;
            if (args.Contains("--stall-after-first") && videoFrames > 1) continue;
            var ack = new byte[12]; "MBA1"u8.CopyTo(ack);
            System.Buffers.Binary.BinaryPrimitives.WriteUInt64BigEndian(ack.AsSpan(4),
                args.Contains("--wrong-ack") ? (ulong)videoFrames : (ulong)(videoFrames - 1));
            await tls.WriteAsync(ack, token);
        }
        Console.WriteLine(JsonSerializer.Serialize(new { videoFrames }));
        pairedCancellation.Cancel();
    }
    try
    {
        if (video) await ReceiverProbeServer.RunVideoAsync(IPAddress.Loopback, pairedIdentity, approved, pairedProgress,
            pairedCancellation.Token, ReceiveVideo, 54434);
        else await ReceiverProbeServer.RunPairedAsync(IPAddress.Loopback, pairedIdentity, approved, pairedProgress, pairedCancellation.Token, 54434);
    }
    catch (OperationCanceledException) { }
    return;
}

const int port = 54434;
using var cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(90));
var identity = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously);
var progress = new Progress<ProbeUpdate>(update =>
{
    if (update.Fingerprint is { } fingerprint)
    {
        identity.TrySetResult(fingerprint);
        Console.WriteLine(JsonSerializer.Serialize(new { fingerprint, port }));
    }
});
var server = ReceiverProbeServer.RunAsync(IPAddress.Loopback, progress, cancellation.Token, port);
var ready = await Task.WhenAny(server, identity.Task);
if (ready == server) await server;
var pin = Convert.FromHexString(await identity.Task.WaitAsync(TimeSpan.FromSeconds(10)));
if (args.Contains("--serve"))
{
    try { await server; }
    catch (OperationCanceledException) { }
    return;
}
using var stalledClient = new TcpClient();
try
{
    using (var client = new TcpClient())
    {
        await client.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
        using var tls = new SslStream(client.GetStream(), false,
            (_, certificate, _, _) => certificate != null && CryptographicOperations.FixedTimeEquals(
                certificate.GetCertHash(HashAlgorithmName.SHA256), pin));
        await tls.AuthenticateAsClientAsync(new SslClientAuthenticationOptions
        {
            TargetHost = "macbridge.receiver.local",
            EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13
        }, cancellation.Token);
        var reply = new byte[4];
        await tls.ReadExactlyAsync(reply, cancellation.Token);
        Require(reply.AsSpan().SequenceEqual("MBP1"u8), "Unexpected diagnostic reply");
        Require(tls.IsEncrypted && tls.IsAuthenticated, "TLS required");
    }
    using (var client = new TcpClient())
    {
        await client.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
        var wrong = pin.ToArray(); wrong[0] ^= 1;
        using var tls = new SslStream(client.GetStream(), false,
            (_, certificate, _, _) => certificate != null && CryptographicOperations.FixedTimeEquals(
                certificate.GetCertHash(HashAlgorithmName.SHA256), wrong));
        var rejected = false;
        try { await tls.AuthenticateAsClientAsync("macbridge.receiver.local"); }
        catch (AuthenticationException) { rejected = true; }
        Require(rejected, "Wrong fingerprint must fail");
    }
    await stalledClient.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
    await Task.Delay(350, cancellation.Token);
    Require(!server.IsCompleted, "Server must remain available before cancellation");
}
finally
{
    cancellation.Cancel();
    try { await server.WaitAsync(TimeSpan.FromSeconds(3)); }
    catch (OperationCanceledException) { }
}

var rebound = new TcpListener(IPAddress.Loopback, port);
try { rebound.Start(1); }
finally { rebound.Stop(); }
using var restartCancellation = new CancellationTokenSource(TimeSpan.FromSeconds(10));
var restartedIdentity = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously);
var restarted = ReceiverProbeServer.RunAsync(IPAddress.Loopback,
    new Progress<ProbeUpdate>(update =>
    {
        if (update.Fingerprint is { } value) restartedIdentity.TrySetResult(value);
    }), restartCancellation.Token, port);
try
{
    var readyAgain = await Task.WhenAny(restarted, restartedIdentity.Task);
    if (readyAgain == restarted) await restarted;
    var newPin = await restartedIdentity.Task.WaitAsync(TimeSpan.FromSeconds(5));
    Require(newPin != Convert.ToHexString(pin), "Restart must create a fresh identity");
}
finally
{
    restartCancellation.Cancel();
    try { await restarted.WaitAsync(TimeSpan.FromSeconds(3)); }
    catch (OperationCanceledException) { }
}
Console.WriteLine("PASS: private IPv4 boundaries, TLS reply, wrong pin, cancellation, port release and restart");
await MutualTlsChecks.RunAsync();

await VideoProtocolChecks.RunAsync();
