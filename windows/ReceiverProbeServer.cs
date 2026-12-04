using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace MacBridge.Receiver;

internal enum ProbeUpdateKind { Information, Listening, Receiving, Completed, Error }
internal sealed record ProbeUpdate(string Message, string? Fingerprint = null, ProbeUpdateKind Kind = ProbeUpdateKind.Information);

/// Diagnostics are time-limited; paired video stays open until explicit cancellation.
internal static class ReceiverProbeServer
{
    internal const int Port = 54433;
    internal static readonly TimeSpan ListenDuration = TimeSpan.FromMinutes(15);
    private static readonly byte[] Reply = "MBP1"u8.ToArray();

    internal static bool IsPrivateIPv4(IPAddress address)
    {
        if (address.AddressFamily != AddressFamily.InterNetwork) return false;
        var b = address.GetAddressBytes();
        return b[0] == 10 || (b[0] == 172 && b[1] >= 16 && b[1] <= 31) || (b[0] == 192 && b[1] == 168);
    }

    internal static IPAddress[] LocalAddresses() => NetworkInterface.GetAllNetworkInterfaces()
        .Where(n => n.OperationalStatus == OperationalStatus.Up)
        .SelectMany(n => n.GetIPProperties().UnicastAddresses)
        .Select(a => a.Address).Where(IsPrivateIPv4).Distinct().ToArray();

    internal static async Task RunAsync(IPAddress address, IProgress<ProbeUpdate> progress,
                                       CancellationToken cancellation, int port = Port)
    {
        using var certificate = CreateIdentity(address);
        await RunLoopAsync(address, certificate, null, progress, cancellation, port).ConfigureAwait(false);
    }

    internal static Task RunPairedAsync(IPAddress address, X509Certificate2 identity, string approvedMac,
                                       IProgress<ProbeUpdate> progress, CancellationToken cancellation, int port = Port)
        => RunLoopAsync(address, identity, CertificatePin.Normalize(approvedMac), progress, cancellation, port);

    internal static Task RunVideoAsync(IPAddress address, X509Certificate2 identity, string approvedMac,
                                       IProgress<ProbeUpdate> progress, CancellationToken cancellation,
                                       Func<SslStream, CancellationToken, Task> receive, int port = Port)
        => RunLoopAsync(address, identity, CertificatePin.Normalize(approvedMac), progress, cancellation, port, receive);

    private static async Task RunLoopAsync(IPAddress address, X509Certificate2 certificate, string? approvedMac,
                                           IProgress<ProbeUpdate> progress, CancellationToken cancellation, int port,
                                           Func<SslStream, CancellationToken, Task>? receive = null)
    {
        if (!IsPrivateIPv4(address) && !IPAddress.IsLoopback(address))
            throw new ArgumentException(L10n.S("Choose a private local IPv4 address."));
        cancellation.ThrowIfCancellationRequested();
        using var deadline = CancellationTokenSource.CreateLinkedTokenSource(cancellation);
        if (receive == null) deadline.CancelAfter(ListenDuration);
        var token = deadline.Token;
        var listener = new TcpListener(address, port);
        token.ThrowIfCancellationRequested();
        listener.Start(1);
        ReceiverAdvertisement? advertisement = null;
        try
        {
            if (receive != null && OperatingSystem.IsWindows() && !IPAddress.IsLoopback(address))
            {
                try
                {
                    advertisement = await ReceiverAdvertisement.StartAsync(address, (ushort)port,
                    certificate.GetCertHashString(HashAlgorithmName.SHA256), false, token).ConfigureAwait(false);
                }
                catch (System.ComponentModel.Win32Exception) { progress.Report(new(L10n.S("Could not start device discovery; you can connect manually using the IP address."))); }
            }
            var lifetime = receive == null ? L10n.F($"up to {ListenDuration.TotalMinutes:0} minutes") : L10n.S("Choose Stop to close");
            progress.Report(new(L10n.F($"{(receive == null ? L10n.S("TLS test") : L10n.S("Video receiver"))} ready · {address}:{port} · {lifetime}"),
                certificate.GetCertHashString(HashAlgorithmName.SHA256), ProbeUpdateKind.Listening));
            // Rejected clients must not exhaust the daily receiver's readiness.
            // The single handshake, backlog and delay still bound resource use.
            var attempts = 0;
            while (receive != null || attempts < 16)
            {
                if (receive == null) attempts++;
                using var client = await listener.AcceptTcpClientAsync(token).ConfigureAwait(false);
                client.NoDelay = true;
                if (receive != null) ConfigureVideoSocket(client.Client);
                using var timeout = CancellationTokenSource.CreateLinkedTokenSource(token);
                timeout.CancelAfter(TimeSpan.FromSeconds(5));
                var clientAccepted = 0;
                using var tls = approvedMac == null
                    ? new SslStream(client.GetStream(), leaveInnerStreamOpen: false)
                    : new SslStream(client.GetStream(), false, (_, presented, _, _) =>
                    {
                        var accepted = CertificatePin.AcceptClient(presented, approvedMac);
                        if (accepted) Interlocked.Exchange(ref clientAccepted, 1);
                        return accepted;
                    });
                try
                {
                    await tls.AuthenticateAsServerAsync(new SslServerAuthenticationOptions
                    {
                        ServerCertificate = certificate,
                        ClientCertificateRequired = approvedMac != null,
                        AllowTlsResume = false,
                        EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13,
                        AllowRenegotiation = false
                    }, timeout.Token).ConfigureAwait(false);
                    if (approvedMac != null && (Volatile.Read(ref clientAccepted) != 1 || tls.RemoteCertificate == null))
                        throw new AuthenticationException(L10n.S("A paired Mac identity is required."));
                    if (receive != null)
                    {
                        if (approvedMac == null) throw new AuthenticationException(L10n.S("Video requires a saved Mac identity."));
                        await receive(tls, token).ConfigureAwait(false);
                    }
                    else
                    {
                        await tls.WriteAsync(approvedMac == null ? Reply : "MBP2"u8.ToArray(), timeout.Token).ConfigureAwait(false);
                        await tls.FlushAsync(timeout.Token).ConfigureAwait(false);
                        progress.Report(new(L10n.F($"{(approvedMac == null ? "TLS" : L10n.S("Mutual TLS"))} test completed · {tls.SslProtocol} · no video was sent")));
                    }
                }
                catch (Exception error) when (error is AuthenticationException or IOException or OperationCanceledException or TimeoutException or System.Runtime.InteropServices.COMException or DllNotFoundException or EntryPointNotFoundException)
                {
                    token.ThrowIfCancellationRequested();
                    progress.Report(new(error is OperationCanceledException
                        ? L10n.S("The connection could not be verified within 5 seconds; waiting for a new connection.")
                        : L10n.F($"TLS connection failed: {error.GetBaseException().Message}") +
                          (error.Data["VideoTiming"] is string timing ? "\n" + timing : ""), Kind: ProbeUpdateKind.Error));
                }
                await Task.Delay(250, token).ConfigureAwait(false);
            }
            progress.Report(new(L10n.S("The connection attempt limit was reached; the TLS test stopped."), Kind: ProbeUpdateKind.Error));
        }
        finally { listener.Stop(); if (advertisement != null) await advertisement.DisposeAsync(); }
    }

    internal static void ConfigureVideoSocket(Socket socket)
    {
        socket.SetSocketOption(SocketOptionLevel.Socket, SocketOptionName.KeepAlive, true);
        socket.SetSocketOption(SocketOptionLevel.Tcp, SocketOptionName.TcpKeepAliveTime, 10);
        socket.SetSocketOption(SocketOptionLevel.Tcp, SocketOptionName.TcpKeepAliveInterval, 5);
        socket.SetSocketOption(SocketOptionLevel.Tcp, SocketOptionName.TcpKeepAliveRetryCount, 3);
    }

    private static X509Certificate2 CreateIdentity(IPAddress address)
    {
        using var key = ECDsa.Create(ECCurve.NamedCurves.nistP256);
        var request = new CertificateRequest("CN=macbridge.receiver.local", key, HashAlgorithmName.SHA256);
        request.CertificateExtensions.Add(new X509BasicConstraintsExtension(false, false, 0, true));
        request.CertificateExtensions.Add(new X509KeyUsageExtension(X509KeyUsageFlags.DigitalSignature, true));
        request.CertificateExtensions.Add(new X509EnhancedKeyUsageExtension(
            new OidCollection { new("1.3.6.1.5.5.7.3.1") }, true));
        var names = new SubjectAlternativeNameBuilder();
        names.AddDnsName("macbridge.receiver.local");
        names.AddIpAddress(address);
        request.CertificateExtensions.Add(names.Build());
        var generated = request.CreateSelfSigned(DateTimeOffset.UtcNow.AddMinutes(-5), DateTimeOffset.UtcNow.AddDays(1));
        if (!OperatingSystem.IsWindows()) return generated;
        using var disposeGenerated = generated;
        var password = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        var pfx = generated.Export(X509ContentType.Pfx, password);
        try
        {
            // Schannel can reject ephemeral keys. UserKeySet avoids machine-wide access;
            // no PersistKeySet, no trusted-root installation, no private-key file export.
            return X509CertificateLoader.LoadPkcs12(pfx, password, X509KeyStorageFlags.UserKeySet);
        }
        finally { CryptographicOperations.ZeroMemory(pfx); }
    }
}
