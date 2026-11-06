using System.Net;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using MacBridge.Receiver;

internal static class MutualTlsChecks
{
    internal static async Task RunAsync()
    {
        static void Require(bool condition, string message) { if (!condition) throw new InvalidOperationException(message); }
        using var receiver = DeviceIdentity.CreateServer();
        using var mac = DeviceIdentity.CreateClient();
        using var stranger = DeviceIdentity.CreateClient();
        var receiverPin = receiver.GetCertHashString(HashAlgorithmName.SHA256);
        var macPin = mac.GetCertHashString(HashAlgorithmName.SHA256);
        Require(CertificatePin.AcceptClient(mac, macPin), "Approved client certificate must pass");
        Require(!CertificatePin.AcceptClient(null, macPin), "Missing client certificate must fail");
        Require(!CertificatePin.AcceptClient(stranger, macPin), "Unapproved client certificate must fail");
        Require(!CertificatePin.AcceptClient(receiver, receiverPin), "Server-only certificate must not authorize a Mac");

        var directory = Path.Combine(Path.GetTempPath(), "MacBridge-pairing-" + Guid.NewGuid().ToString("N"));
        var path = Path.Combine(directory, "trust.json");
        try
        {
            var store = new TrustedMacStore(path);
            Require(store.Load(receiverPin) == null, "No implicit first-use trust");
            store.Save(receiverPin, macPin.ToLowerInvariant());
            Require(new TrustedMacStore(path).Load(receiverPin) == macPin, "Trust must survive store reconstruction");
            var rejected = false;
            try { store.Load(new string('0', 64)); } catch (FormatException) { rejected = true; }
            Require(rejected, "Trust must be bound to our own receiver identity");
            store.Forget();
            Require(store.Load(receiverPin) == null, "Forget must remove authorization");
        }
        finally { if (Directory.Exists(directory)) Directory.Delete(directory, true); }

        const int port = 54435;
        using var cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        var ready = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var progress = new Progress<ProbeUpdate>(update => { if (update.Fingerprint != null) ready.TrySetResult(); });
        var server = ReceiverProbeServer.RunPairedAsync(IPAddress.Loopback, receiver, macPin, progress, cancellation.Token, port);
        if (await Task.WhenAny(server, ready.Task) == server) await server;
        await ready.Task.WaitAsync(TimeSpan.FromSeconds(5));
        async Task<bool> Connect(X509Certificate2? clientIdentity, string expectedServer)
        {
            using var deadline = new CancellationTokenSource(TimeSpan.FromSeconds(7));
            using var tcp = new TcpClient();
            await tcp.ConnectAsync(IPAddress.Loopback, port, deadline.Token);
            using var tls = new SslStream(tcp.GetStream(), false, (_, certificate, _, _) => certificate != null &&
                certificate.GetCertHashString(HashAlgorithmName.SHA256) == expectedServer);
            try
            {
                await tls.AuthenticateAsClientAsync(new SslClientAuthenticationOptions
                {
                    TargetHost = DeviceIdentity.ServerName,
                    AllowTlsResume = false,
                    LocalCertificateSelectionCallback = (_, _, _, _, _) => clientIdentity,
                    ClientCertificates = clientIdentity == null ? null : new X509CertificateCollection { clientIdentity },
                    EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13
                }, deadline.Token);
                var response = new byte[4];
                await tls.ReadExactlyAsync(response, deadline.Token);
                return response.AsSpan().SequenceEqual("MBP2"u8) && tls.IsMutuallyAuthenticated;
            }
            catch (Exception error) when (error is AuthenticationException or IOException) { return false; }
        }
        try
        {
            Require(await Connect(mac, receiverPin), "Correct mutual TLS pair must succeed");
            Require(!await Connect(stranger, receiverPin), "Wrong Mac must not receive success reply");
            Require(!await Connect(null, receiverPin), "Missing Mac must not receive success reply");
            Require(!await Connect(mac, new string('0', 64)), "Wrong receiver must fail");
            Require(await Connect(mac, receiverPin), "Rejected clients must not prevent next approved connection");
        }
        finally
        {
            cancellation.Cancel();
            try { await server.WaitAsync(TimeSpan.FromSeconds(3)); } catch (OperationCanceledException) { }
        }
        var listener = new TcpListener(IPAddress.Loopback, port);
        try { listener.Start(1); } finally { listener.Stop(); }
        Console.WriteLine("PASS: mutual TLS, wrong/missing client, wrong server, rejection recovery, trust persistence, owner binding, forget and port release");
    }
}
