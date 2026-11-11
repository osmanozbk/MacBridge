using System.Net;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using MacBridge.Receiver;

internal static class VideoListenerChecks
{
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
        using var receiver = DeviceIdentity.CreateServer();
        using var mac = DeviceIdentity.CreateClient();
        var receiverPin = receiver.GetCertHashString(HashAlgorithmName.SHA256);
        var macPin = mac.GetCertHashString(HashAlgorithmName.SHA256);
        const int port = 54436;
        using var cancellation = new CancellationTokenSource(TimeSpan.FromSeconds(15));
        var ready = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var entered = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var exited = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var progress = new Progress<ProbeUpdate>(update => { if (update.Fingerprint != null) ready.TrySetResult(); });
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
            await ready.Task.WaitAsync(TimeSpan.FromSeconds(5));
            using var tcp = new TcpClient();
            await tcp.ConnectAsync(IPAddress.Loopback, port, cancellation.Token);
            using var tls = new SslStream(tcp.GetStream(), false, (_, cert, _, _) =>
                cert?.GetCertHashString(HashAlgorithmName.SHA256) == receiverPin);
            await tls.AuthenticateAsClientAsync(new SslClientAuthenticationOptions {
                TargetHost = DeviceIdentity.ServerName, AllowTlsResume = false,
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
        Console.WriteLine("PASS: configured TCP keepalive, paired video cancellation, handler cleanup and listener port release (no native decoder assertion)");
    }
}
