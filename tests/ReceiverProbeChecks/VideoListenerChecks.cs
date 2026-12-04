using System.Net;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Threading.Channels;
using MacBridge.Receiver;

internal static class VideoListenerChecks
{
    // Schannel cannot use the ephemeral keys returned by CreateSelfSigned.
    // Default key storage is released with the certificate; no PersistKeySet or trust-store writes.
    private static X509Certificate2 ImportTestIdentity(X509Certificate2 certificate)
    {
        var password = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        var pfx = certificate.Export(X509ContentType.Pfx, password);
        try { return X509CertificateLoader.LoadPkcs12(pfx, password); }
        finally { CryptographicOperations.ZeroMemory(pfx); }
    }

    internal static async Task RunAsync()
    {
        static void Require(bool value, string message) { if (!value) throw new InvalidOperationException(message); }
        using (var socket = new Socket(AddressFamily.InterNetwork, SocketType.Stream, ProtocolType.Tcp))
        {
            ReceiverProbeServer.ConfigureVideoSocket(socket);
            foreach (var (level, name, expected) in new[] {
                (SocketOptionLevel.Socket, SocketOptionName.KeepAlive, 1),
                (SocketOptionLevel.Tcp, SocketOptionName.TcpKeepAliveTime, 10),
                (SocketOptionLevel.Tcp, SocketOptionName.TcpKeepAliveInterval, 5),
                (SocketOptionLevel.Tcp, SocketOptionName.TcpKeepAliveRetryCount, 3) })
            {
                var actual = Convert.ToInt32(socket.GetSocketOption(level, name));
                Require(name == SocketOptionName.KeepAlive ? actual != 0 : actual == expected, $"Socket option {name}: {actual}");
            }
        }
        using var generatedReceiver = DeviceIdentity.CreateServer();
        using var generatedMac = DeviceIdentity.CreateClient();
        using var receiver = ImportTestIdentity(generatedReceiver);
        using var mac = ImportTestIdentity(generatedMac);
        var receiverPin = receiver.GetCertHashString(HashAlgorithmName.SHA256);
        var macPin = mac.GetCertHashString(HashAlgorithmName.SHA256);
        const int port = 54436;
        using var cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(15));
        var ready = new TaskCompletionSource<ProbeUpdate>(TaskCreationOptions.RunContinuationsAsynchronously);
        var entered = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var exited = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var progress = new Progress<ProbeUpdate>(update => { Console.WriteLine(update.Message); if (update.Fingerprint != null) ready.TrySetResult(update); });
        async Task Receive(SslStream stream, CancellationToken token)
        {
            entered.TrySetResult();
            try { await Task.Delay(Timeout.InfiniteTimeSpan, token); }
            finally { exited.TrySetResult(); }
        }
        var server = ReceiverProbeServer.RunVideoAsync(IPAddress.Loopback, receiver, macPin, progress, cancellation.Token, Receive, port);
        try
        {
            if (await Task.WhenAny(server, ready.Task) == server) await server;
            var readyUpdate = await ready.Task.WaitAsync(TimeSpan.FromSeconds(5));
            Require(readyUpdate.Kind == ProbeUpdateKind.Listening, "A bound listener must report listening state");
            using var tcp = new TcpClient();
            await tcp.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
            using var tls = new SslStream(tcp.GetStream(), false, (_, cert, _, _) =>
                cert?.GetCertHashString(HashAlgorithmName.SHA256) == receiverPin);
            await tls.AuthenticateAsClientAsync(new SslClientAuthenticationOptions
            {
                TargetHost = DeviceIdentity.ServerName,
                AllowTlsResume = false,
                LocalCertificateSelectionCallback = (_, _, _, _, _) => mac,
                ClientCertificates = new X509CertificateCollection { mac },
                EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13
            }, cancellation.Token);
            await entered.Task.WaitAsync(TimeSpan.FromSeconds(5));
            cancellation.Cancel();
            await exited.Task.WaitAsync(TimeSpan.FromSeconds(3));
        }
        finally
        {
            cancellation.Cancel();
            try { await server.WaitAsync(TimeSpan.FromSeconds(3)); } catch (OperationCanceledException) { }
        }
        var listener = new TcpListener(IPAddress.Loopback, port);
        try { listener.Start(1); } finally { listener.Stop(); }
        await CheckFailureSnapshotAsync(receiver, mac, receiverPin, macPin, port);
        await CheckRepeatedConnectionsAsync(receiver, mac, receiverPin, macPin, port);
        await CheckUnverifiedRecoveryAsync(receiver, mac, receiverPin, macPin, port);
        Console.WriteLine("PASS: configured TCP keepalive, paired video cancellation, handler cleanup and listener port release (no native decoder assertion)");
    }

    private static async Task CheckRepeatedConnectionsAsync(X509Certificate2 receiver, X509Certificate2 mac,
        string receiverPin, string macPin, int port)
    {
        using var cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        var handled = 0;
        async Task Receive(SslStream stream, CancellationToken token)
        {
            Interlocked.Increment(ref handled);
            await stream.WriteAsync(new byte[] { 1 }, token);
            // Simulate a post-authentication video failure on alternating sessions too.
            if (Volatile.Read(ref handled) % 2 == 0) throw new IOException("test video interruption");
        }
        var progress = new Progress<ProbeUpdate>(_ => { });
        var server = ReceiverProbeServer.RunVideoAsync(IPAddress.Loopback, receiver, macPin, progress,
            cancellation.Token, Receive, port);
        try
        {
            for (var i = 0; i < 20; i++)
            {
                using var tcp = new TcpClient();
                await tcp.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
                using var tls = new SslStream(tcp.GetStream(), false, (_, cert, _, _) =>
                    cert?.GetCertHashString(HashAlgorithmName.SHA256) == receiverPin);
                await tls.AuthenticateAsClientAsync(new SslClientAuthenticationOptions
                {
                    TargetHost = DeviceIdentity.ServerName,
                    AllowTlsResume = false,
                    LocalCertificateSelectionCallback = (_, _, _, _, _) => mac,
                    ClientCertificates = new X509CertificateCollection { mac },
                    EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13
                }, cancellation.Token);
                var marker = new byte[1];
                await tls.ReadExactlyAsync(marker, cancellation.Token);
                if (marker[0] != 1) throw new InvalidOperationException("Authenticated handler reply missing");
            }
            if (Volatile.Read(ref handled) != 20 || server.IsCompleted)
                throw new InvalidOperationException("Daily video stopped at the old connection-count cap");
        }
        finally
        {
            cancellation.Cancel();
            try { await server.WaitAsync(TimeSpan.FromSeconds(3)); } catch (OperationCanceledException) { }
        }
        Console.WriteLine("PASS: 20 authenticated listener sessions including video failures retain readiness (localhost, no decoder)");
    }

    private static async Task CheckUnverifiedRecoveryAsync(X509Certificate2 receiver, X509Certificate2 mac,
        string receiverPin, string macPin, int port)
    {
        using var cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(20));
        var handled = 0;
        async Task Receive(SslStream stream, CancellationToken token)
        {
            Interlocked.Increment(ref handled);
            await stream.WriteAsync(new byte[] { 1 }, token);
        }
        var errors = Channel.CreateBounded<bool>(20);
        var progress = new Progress<ProbeUpdate>(update =>
        {
            if (update.Kind == ProbeUpdateKind.Error) errors.Writer.TryWrite(true);
        });
        var server = ReceiverProbeServer.RunVideoAsync(IPAddress.Loopback, receiver, macPin,
            progress, cancellation.Token, Receive, port);
        try
        {
            for (var i = 0; i < 20; i++)
            {
                using (var tcp = new TcpClient())
                {
                    await tcp.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
                    if (i >= 10)
                        await tcp.GetStream().WriteAsync("not a TLS record"u8.ToArray(), cancellation.Token);
                }
                // Wait for this rejection rather than flooding the bounded accept backlog.
                await errors.Reader.ReadAsync(cancellation.Token);
                if (server.IsCompleted) throw new InvalidOperationException("Unverified clients stopped the daily listener");
            }
            if (Volatile.Read(ref handled) != 0) throw new InvalidOperationException("Unverified peer reached video handler");
            using var approvedClient = new TcpClient();
            await approvedClient.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
            using var tls = new SslStream(approvedClient.GetStream(), false, (_, cert, _, _) =>
                cert?.GetCertHashString(HashAlgorithmName.SHA256) == receiverPin);
            await tls.AuthenticateAsClientAsync(new SslClientAuthenticationOptions
            {
                TargetHost = DeviceIdentity.ServerName,
                AllowTlsResume = false,
                LocalCertificateSelectionCallback = (_, _, _, _, _) => mac,
                ClientCertificates = new X509CertificateCollection { mac },
                EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13
            }, cancellation.Token);
            var marker = new byte[1];
            await tls.ReadExactlyAsync(marker, cancellation.Token);
            if (marker[0] != 1 || Volatile.Read(ref handled) != 1)
                throw new InvalidOperationException("Approved Mac could not connect after rejected clients");
        }
        finally
        {
            cancellation.Cancel();
            try { await server.WaitAsync(TimeSpan.FromSeconds(3)); } catch (OperationCanceledException) { }
        }
        var listener = new TcpListener(IPAddress.Loopback, port);
        try { listener.Start(1); } finally { listener.Stop(); }
        Console.WriteLine("PASS: 20 rejected clients cannot stop readiness; approved Mac connects, cancellation releases port");
    }

    private static async Task CheckFailureSnapshotAsync(X509Certificate2 receiver, X509Certificate2 mac,
        string receiverPin, string macPin, int port)
    {
        using var cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        var reported = new TaskCompletionSource<ProbeUpdate>(TaskCreationOptions.RunContinuationsAsynchronously);
        var progress = new Progress<ProbeUpdate>(update =>
        {
            if (update.Message.Contains("frame snapshot marker")) reported.TrySetResult(update);
        });
        Task FailAfterAuthentication(SslStream stream, CancellationToken token)
        {
            var error = new IOException("outer wrapper", new IOException("decoder root marker"));
            error.Data["VideoTiming"] = "frame snapshot marker";
            return Task.FromException(error);
        }
        var server = ReceiverProbeServer.RunVideoAsync(IPAddress.Loopback, receiver, macPin, progress,
            cancellation.Token, FailAfterAuthentication, port);
        try
        {
            using var tcp = new TcpClient();
            await tcp.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
            using var tls = new SslStream(tcp.GetStream(), false, (_, cert, _, _) =>
                cert?.GetCertHashString(HashAlgorithmName.SHA256) == receiverPin);
            await tls.AuthenticateAsClientAsync(new SslClientAuthenticationOptions
            {
                TargetHost = DeviceIdentity.ServerName,
                AllowTlsResume = false,
                LocalCertificateSelectionCallback = (_, _, _, _, _) => mac,
                ClientCertificates = new X509CertificateCollection { mac },
                EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13
            }, cancellation.Token);
            var update = await reported.Task.WaitAsync(TimeSpan.FromSeconds(5));
            if (update.Kind != ProbeUpdateKind.Error) throw new InvalidOperationException("Video failure lost its error state");
            if (!update.Message.Contains("decoder root marker")) throw new InvalidOperationException("Root error was lost");
        }
        finally
        {
            cancellation.Cancel();
            try { await server.WaitAsync(TimeSpan.FromSeconds(3)); } catch (OperationCanceledException) { }
        }
        Console.WriteLine("PASS: nested video failure keeps root cause and the decoder timing snapshot in listener progress");
    }

}
