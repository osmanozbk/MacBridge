using System.IO;
using System.Text.Json;

namespace MacBridge.Receiver;

/// Public trust metadata only. Private keys remain in the Windows user key store.
internal sealed class TrustedMacStore
{
    private sealed record Record(int Version, string Receiver, string Mac);
    private readonly string path;
    internal TrustedMacStore(string? path = null) => this.path = path ?? Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "MacBridge", "trusted-mac.json");

    internal string? Load(string receiver)
    {
        if (!File.Exists(path)) return null;
        if (new FileInfo(path).Length > 4096) throw new FormatException(L10n.S("The pairing record is too large."));
        var record = JsonSerializer.Deserialize<Record>(File.ReadAllBytes(path)) ?? throw new FormatException(L10n.S("The pairing record is empty."));
        if (record.Version != 1 || record.Receiver != CertificatePin.Normalize(receiver))
            throw new FormatException(L10n.S("The pairing belongs to a different Windows identity; approve the device again."));
        return CertificatePin.Normalize(record.Mac);
    }

    internal void Save(string receiver, string mac)
    {
        var record = new Record(1, CertificatePin.Normalize(receiver), CertificatePin.Normalize(mac));
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        var temporary = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllBytes(temporary, JsonSerializer.SerializeToUtf8Bytes(record));
            File.Move(temporary, path, overwrite: true);
        }
        finally { File.Delete(temporary); }
    }

    internal void Forget() => File.Delete(path);
}
