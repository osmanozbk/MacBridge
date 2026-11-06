using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace MacBridge.Receiver;

internal sealed record ProbeUpdate(string Message, string? Fingerprint = null);

/// Bounded diagnostic listener. No client authorization or video transport.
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
        if (!IsPrivateIPv4(address) && !IPAddress.IsLoopback(address))
            throw new ArgumentException("Özel bir yerel IPv4 adresi seçin.");
        cancellation.ThrowIfCancellationRequested();
        using var deadline = CancellationTokenSource.CreateLinkedTokenSource(cancellation);
        deadline.CancelAfter(ListenDuration);
        var token = deadline.Token;
        using var certificate = CreateIdentity(address);
        var listener = new TcpListener(address, port);
        token.ThrowIfCancellationRequested();
        listener.Start(1);
        try
        {
            progress.Report(new($"TLS deneyi hazır · {address}:{port} · en fazla {ListenDuration.TotalMinutes:0} dakika",
                certificate.GetCertHashString(HashAlgorithmName.SHA256)));
            // One active connection, one pending socket, bounded total attempts.
            for (var attempt = 0; attempt < 16; attempt++)
            {
                using var client = await listener.AcceptTcpClientAsync(token).ConfigureAwait(false);
                using var timeout = CancellationTokenSource.CreateLinkedTokenSource(token);
                timeout.CancelAfter(TimeSpan.FromSeconds(5));
                using var tls = new SslStream(client.GetStream(), leaveInnerStreamOpen: false);
                try
                {
                    await tls.AuthenticateAsServerAsync(new SslServerAuthenticationOptions
                    {
                        ServerCertificate = certificate,
                        ClientCertificateRequired = false,
                        EnabledSslProtocols = SslProtocols.Tls12 | SslProtocols.Tls13,
                        AllowRenegotiation = false
                    }, timeout.Token).ConfigureAwait(false);
                    // A fixed four-byte diagnostic reply only; never reads video or commands.
                    await tls.WriteAsync(Reply, timeout.Token).ConfigureAwait(false);
                    await tls.FlushAsync(timeout.Token).ConfigureAwait(false);
                    progress.Report(new($"TLS deneyi tamamlandı · {tls.SslProtocol} · görüntü gönderilmedi"));
                }
                catch (Exception error) when (error is AuthenticationException or IOException or OperationCanceledException)
                {
                    token.ThrowIfCancellationRequested();
                    progress.Report(new(error is OperationCanceledException
                        ? "Bağlantı 5 saniyede doğrulanamadı; yeni bağlantı bekleniyor."
                        : $"TLS bağlantısı başarısız: {error.GetBaseException().Message}"));
                }
                await Task.Delay(250, token).ConfigureAwait(false);
            }
            progress.Report(new("TLS deneyi bağlantı sınırına ulaştı ve durdu."));
        }
        finally { listener.Stop(); }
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
