using System.Buffers.Binary;
using System.Net;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text.Json;
using MacBridge.Receiver;

internal static class EasyPairingChecks
{
    private static void LoadNative()
    {
        var path = Environment.GetEnvironmentVariable("MACBRIDGE_PAIRING_LIBRARY")
            ?? throw new InvalidOperationException("Explicit test library path required");
        NativeLibrary.SetDllImportResolver(typeof(PairingCrypto).Assembly, (name, _, _) =>
            name == "MacBridge.Pairing" ? NativeLibrary.Load(Path.GetFullPath(path)) : IntPtr.Zero);
    }
    internal static async Task ServeAsync()
    {
        LoadNative();
        using var identity = DeviceIdentity.CreateServer();
        using var clientIdentity = DeviceIdentity.CreateClient();
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        var listener = new TcpListener(IPAddress.Loopback, 54434);
        listener.Start(1);
        try
        {
            Console.WriteLine(JsonSerializer.Serialize(new { clientCertificate = clientIdentity.RawData, fingerprint = identity.GetCertHashString(HashAlgorithmName.SHA256) }));
            using var client = await listener.AcceptTcpClientAsync(timeout.Token);
            var result = await EasyPairingServer.ExchangeAsync(client.GetStream(), identity, async (code, token) =>
            {
                Console.WriteLine(JsonSerializer.Serialize(new { code }));
                return await Console.In.ReadLineAsync(token) == "approve";
            }, timeout.Token);
            if (result != clientIdentity.GetCertHashString(HashAlgorithmName.SHA256)) throw new Exception("Wrong ephemeral client certificate");
            Console.WriteLine(JsonSerializer.Serialize(new { passed = true }));
        }
        finally { listener.Stop(); }
    }
    internal static async Task AdvertisementAsync()
    {
        if (!OperatingSystem.IsWindows()) throw new PlatformNotSupportedException();
        var address = ReceiverProbeServer.LocalAddresses().FirstOrDefault();
        if (address == null) { Console.WriteLine("SKIP: no private IPv4 interface for Windows DNS-SD lifecycle check"); return; }
        using var identity = DeviceIdentity.CreateServer();
        var pin = identity.GetCertHashString(HashAlgorithmName.SHA256);
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(20));
        for (var i = 0; i < 2; i++)
        {
            var advertisement = await ReceiverAdvertisement.StartAsync(address, 54433, pin, true, timeout.Token);
            await advertisement.DisposeAsync();
            await advertisement.DisposeAsync();
        }
        using var canceled = new CancellationTokenSource(); canceled.Cancel();
        try { await ReceiverAdvertisement.StartAsync(address, 54433, pin, true, canceled.Token); throw new Exception("Canceled advertisement started"); }
        catch (OperationCanceledException) { }
        Console.WriteLine("PASS: Windows native DNS-SD registration, deregistration, repeated dispose and pre-cancellation");
    }
    private static async Task RejectedExchangeAsync(bool approved, bool wrongRole)
    {
        using var identity = DeviceIdentity.CreateServer();
        using var senderIdentity = DeviceIdentity.CreateClient();
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(5));
        var code = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously);
        var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start(1);
        var endpoint = (IPEndPoint)listener.LocalEndpoint;
        var server = Task.Run(async () =>
        {
            using var accepted = await listener.AcceptTcpClientAsync(timeout.Token);
            return await EasyPairingServer.ExchangeAsync(accepted.GetStream(), identity, async (value, token) =>
            {
                if (value != await code.Task.WaitAsync(token)) throw new Exception("Codes differ before rejection test");
                return approved;
            }, timeout.Token);
        });
        try
        {
            using var client = new TcpClient();
            await client.ConnectAsync(endpoint.Address, endpoint.Port, timeout.Token);
            using var crypto = new PairingCrypto(true);
            using var stream = client.GetStream();
            await EasyPairingServer.WriteAsync(stream, crypto.Next(), timeout.Token);
            crypto.Read(await EasyPairingServer.ReadAsync(stream, timeout.Token));
            await EasyPairingServer.WriteAsync(stream, crypto.Next(), timeout.Token);
            code.TrySetResult(crypto.Code());
            if (approved)
            {
                crypto.Confirm();
                await EasyPairingServer.WriteAsync(stream, crypto.Seal(JsonSerializer.SerializeToUtf8Bytes(new
                    { version = 1, role = wrongRole ? "receiver" : "sender", certificate = senderIdentity.RawData })), timeout.Token);
            }
            try { await server; throw new Exception("Rejected exchange returned a trusted identity"); }
            catch (OperationCanceledException) when (!approved) { }
            catch (IOException) when (wrongRole) { }
        }
        finally { listener.Stop(); timeout.Cancel(); try { await server; } catch (OperationCanceledException) { } catch (IOException) { } }
    }
    internal static async Task RunAsync()
    {
        LoadNative();
        using var client = new PairingCrypto(true);
        using var server = new PairingCrypto();
        server.Read(client.Next()); client.Read(server.Next()); server.Read(client.Next());
        if (client.Code() != server.Code()) throw new Exception("SAS mismatch");
        client.Confirm(); server.Confirm();
        var sealedMessage = client.Seal("identity"u8.ToArray());
        if (!server.Open(sealedMessage).AsSpan().SequenceEqual("identity"u8)) throw new Exception("Message mismatch");
        try { server.Open(sealedMessage); throw new Exception("Replay accepted"); } catch (IOException) { }
        foreach (uint length in new uint[] { 0, 16385, uint.MaxValue })
        {
            var bytes = new byte[4]; BinaryPrimitives.WriteUInt32BigEndian(bytes, length);
            try { await EasyPairingServer.ReadAsync(new MemoryStream(bytes), CancellationToken.None); throw new Exception("Unbounded length accepted"); }
            catch (IOException) { }
        }
        var truncated = new byte[6]; BinaryPrimitives.WriteUInt32BigEndian(truncated, 4);
        try { await EasyPairingServer.ReadAsync(new MemoryStream(truncated), CancellationToken.None); throw new Exception("Truncated message accepted"); }
        catch (EndOfStreamException) { }
        using var cancellation = new CancellationTokenSource(); cancellation.Cancel();
        try { await EasyPairingServer.ReadAsync(new MemoryStream([0, 0, 0, 1, 7]), cancellation.Token); throw new Exception("Cancellation ignored"); }
        catch (OperationCanceledException) { }
        await RejectedExchangeAsync(false, false);
        await RejectedExchangeAsync(true, true);
        Console.WriteLine("PASS: C# UKEY2 binding, confirmation, encrypted identity, replay, frame allocation bounds, truncation and cancellation");
    }
}
