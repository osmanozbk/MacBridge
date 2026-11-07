using System.Buffers.Binary;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text.Json;

namespace MacBridge.Receiver;

internal static class EasyPairingServer
{
    private sealed record IdentityMessage(int version, string role, byte[] certificate);
    internal static async Task<string> RunAsync(IPAddress address, X509Certificate2 identity,
        Func<string, CancellationToken, Task<bool>> confirm, CancellationToken token)
    {
        if (!ReceiverProbeServer.IsPrivateIPv4(address)) throw new ArgumentException("Özel yerel IPv4 gerekli.");
        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(token);
        timeout.CancelAfter(TimeSpan.FromMinutes(15));
        var listener = new TcpListener(address, 54434);
        listener.Start(1);
        try
        {
            await using var advertisement = await ReceiverAdvertisement.StartAsync(address, 54433,
                identity.GetCertHashString(HashAlgorithmName.SHA256), true, timeout.Token);
            using var client = await listener.AcceptTcpClientAsync(timeout.Token);
            client.NoDelay = true;
            using var session = CancellationTokenSource.CreateLinkedTokenSource(timeout.Token);
            session.CancelAfter(TimeSpan.FromSeconds(90));
            var sessionToken = session.Token;
            using var stream = client.GetStream();
            return await ExchangeAsync(stream, identity, confirm, sessionToken);

        }
        finally { listener.Stop(); }
    }
    internal static async Task<string> ExchangeAsync(Stream stream, X509Certificate2 identity,
        Func<string, CancellationToken, Task<bool>> confirm, CancellationToken sessionToken)
    {
            using var crypto = new PairingCrypto();
            using (var handshake = CancellationTokenSource.CreateLinkedTokenSource(sessionToken))
            {
                handshake.CancelAfter(TimeSpan.FromSeconds(10));
                crypto.Read(await ReadAsync(stream, handshake.Token));
                await WriteAsync(stream, crypto.Next(), handshake.Token);
                crypto.Read(await ReadAsync(stream, handshake.Token));
            }
            if (!await confirm(crypto.Code(), sessionToken)) throw new OperationCanceledException("Eşleştirme reddedildi.", sessionToken);
            crypto.Confirm();
            var message = new IdentityMessage(1, "receiver", identity.RawData);
            await WriteAsync(stream, crypto.Seal(JsonSerializer.SerializeToUtf8Bytes(message)), sessionToken);
            var peer = JsonSerializer.Deserialize<IdentityMessage>(crypto.Open(await ReadAsync(stream, sessionToken)))
                ?? throw new IOException("Mac kimliği eksik.");
            if (peer.version != 1 || peer.role != "sender" || peer.certificate == null || peer.certificate.Length > 4096)
                throw new IOException("Mac kimliği geçersiz.");
            using var certificate = X509CertificateLoader.LoadCertificate(peer.certificate);
            var pin = certificate.GetCertHashString(HashAlgorithmName.SHA256);
            if (!CertificatePin.AcceptClient(certificate, pin)) throw new IOException("Mac sertifikası sistem doğrulamasını geçemedi.");
            var receipt = "MBPAIR1-confirmed"u8.ToArray();
            await WriteAsync(stream, crypto.Seal(receipt), sessionToken);
            var remoteReceipt = crypto.Open(await ReadAsync(stream, sessionToken));
            if (!remoteReceipt.AsSpan().SequenceEqual(receipt)) throw new IOException("Mac eşleştirmeyi tamamlamadı.");
            return pin;
    }
    internal static async Task<byte[]> ReadAsync(Stream stream, CancellationToken token)
    {
        var header = new byte[4];
        await stream.ReadExactlyAsync(header, token);
        var length = BinaryPrimitives.ReadUInt32BigEndian(header);
        if (length is < 1 or > 16384) throw new IOException("Eşleştirme mesajı boyutu geçersiz.");
        var data = new byte[length];
        await stream.ReadExactlyAsync(data, token);
        return data;
    }
    internal static async Task WriteAsync(Stream stream, byte[] message, CancellationToken token)
    {
        if (message.Length is < 1 or > 16384) throw new IOException("Eşleştirme mesajı boyutu geçersiz.");
        var header = new byte[4];
        BinaryPrimitives.WriteUInt32BigEndian(header, (uint)message.Length);
        await stream.WriteAsync(header, token);
        await stream.WriteAsync(message, token);
    }
}
