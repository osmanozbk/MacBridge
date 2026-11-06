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

foreach (var address in new[] { "10.0.0.1", "172.16.0.1", "172.31.255.254", "192.168.1.33" })
    Require(ReceiverProbeServer.IsPrivateIPv4(IPAddress.Parse(address)), address);
foreach (var address in new[] { "0.0.0.0", "127.0.0.1", "172.15.0.1", "172.32.0.1", "8.8.8.8", "::1" })
    Require(!ReceiverProbeServer.IsPrivateIPv4(IPAddress.Parse(address)), address);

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
    Console.WriteLine("PASS: private IPv4 boundaries, encrypted fixed reply, wrong fingerprint rejected");
}
finally
{
    cancellation.Cancel();
    try { await server; }
    catch (OperationCanceledException) { }
}
