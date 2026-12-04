using System.Net;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace MacBridge.Receiver;

internal static class DeviceIdentity
{
    internal const string ServerName = "macbridge.receiver.local";
    internal const string ClientAuth = "1.3.6.1.5.5.7.3.2";
    internal const string ServerAuth = "1.3.6.1.5.5.7.3.1";
    private const string StoreLabel = "MacBridge Receiver TLS v1";

    internal static X509Certificate2 CreateClient() => Create("MacBridge Sender TLS v1", ClientAuth);
    internal static X509Certificate2 CreateServer() => Create(ServerName, ServerAuth);

    private static X509Certificate2 Create(string name, string purpose)
    {
        using var key = ECDsa.Create(ECCurve.NamedCurves.nistP256);
        var request = new CertificateRequest($"CN={name}", key, HashAlgorithmName.SHA256);
        request.CertificateExtensions.Add(new X509BasicConstraintsExtension(false, false, 0, true));
        request.CertificateExtensions.Add(new X509KeyUsageExtension(X509KeyUsageFlags.DigitalSignature, true));
        request.CertificateExtensions.Add(new X509EnhancedKeyUsageExtension(new OidCollection { new(purpose) }, true));
        if (purpose == ServerAuth)
        {
            var names = new SubjectAlternativeNameBuilder();
            names.AddDnsName(ServerName);
            request.CertificateExtensions.Add(names.Build());
        }
        return request.CreateSelfSigned(DateTimeOffset.UtcNow.AddMinutes(-5), DateTimeOffset.UtcNow.AddYears(1));
    }

    internal static X509Certificate2 LoadOrCreateReceiver()
    {
        if (!OperatingSystem.IsWindows()) throw new PlatformNotSupportedException();
        using var store = new X509Store(StoreName.My, StoreLocation.CurrentUser);
        store.Open(OpenFlags.ReadWrite);
        var matches = store.Certificates.Where(c => c.FriendlyName == StoreLabel).ToArray();
        if (matches.Length > 1) throw new CryptographicException(L10n.S("Multiple MacBridge identities were found; no identity was selected automatically."));
        if (matches.Length == 1)
        {
            var saved = matches[0];
            if (!saved.HasPrivateKey || saved.NotAfter.ToUniversalTime() <= DateTime.UtcNow)
            { saved.Dispose(); throw new CryptographicException(L10n.S("The saved Windows identity is unusable; it was not replaced silently.")); }
            return saved;
        }
        using var generated = CreateServer();
        var password = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
        var pfx = generated.Export(X509ContentType.Pfx, password);
        try
        {
            var saved = X509CertificateLoader.LoadPkcs12(pfx, password,
                X509KeyStorageFlags.UserKeySet | X509KeyStorageFlags.PersistKeySet);
            try { saved.FriendlyName = StoreLabel; store.Add(saved); return saved; }
            catch
            {
                using var privateKey = saved.GetECDsaPrivateKey();
                if (privateKey is ECDsaCng cng) cng.Key.Delete();
                saved.Dispose();
                throw;
            }
        }
        finally { CryptographicOperations.ZeroMemory(pfx); }
    }
}

internal static class CertificatePin
{
    internal static string Normalize(string value)
    {
        if (value.Length > 256) throw new FormatException(L10n.S("The fingerprint is too long."));
        var compact = string.Concat(value.Where(c => !char.IsWhiteSpace(c) && c != ':'));
        if (compact.Length != 64 || !compact.All(char.IsAsciiHexDigit))
            throw new FormatException(L10n.S("The fingerprint must contain 64 hexadecimal characters."));
        return compact.ToUpperInvariant();
    }

    internal static bool AcceptClient(X509Certificate? presented, string expected)
    {
        if (presented == null) return false;
        try
        {
            using var certificate = X509CertificateLoader.LoadCertificate(presented.GetRawCertData());
            if (!CryptographicOperations.FixedTimeEquals(certificate.GetCertHash(HashAlgorithmName.SHA256),
                                                         Convert.FromHexString(Normalize(expected)))) return false;
            if (DateTime.UtcNow < certificate.NotBefore.ToUniversalTime() || DateTime.UtcNow > certificate.NotAfter.ToUniversalTime()) return false;
            using var chain = new X509Chain();
            chain.ChainPolicy.TrustMode = X509ChainTrustMode.CustomRootTrust;
            chain.ChainPolicy.CustomTrustStore.Add(certificate);
            chain.ChainPolicy.DisableCertificateDownloads = true;
            chain.ChainPolicy.RevocationMode = X509RevocationMode.NoCheck;
            chain.ChainPolicy.ApplicationPolicy.Add(new Oid(DeviceIdentity.ClientAuth));
            return chain.Build(certificate);
        }
        catch (Exception error) when (error is CryptographicException or FormatException) { return false; }
    }
}
