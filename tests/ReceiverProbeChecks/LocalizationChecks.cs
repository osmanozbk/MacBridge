using System.Globalization;
using System.Text.Json;
using MacBridge.Receiver;

internal static class LocalizationChecks
{
    internal static void Run()
    {
        static void Require(bool value) { if (!value) throw new Exception("Localization regression"); }
        Require(L10n.Normalize(null) == "en" && L10n.Normalize("fr") == "en" && L10n.Normalize("tr") == "tr");
        Require(L10n.Get("Ready to connect", CultureInfo.GetCultureInfo("en")) == "Ready to connect");
        Require(L10n.Get("Ready to connect", CultureInfo.GetCultureInfo("tr-TR")) == "Bağlantıya hazır ol");
        Require(L10n.Get("Ready to connect", CultureInfo.GetCultureInfo("fr")) == "Ready to connect");
        var format = L10n.Get("Could not load the identity or pairing: {0}", CultureInfo.GetCultureInfo("tr"));
        Require(string.Format(CultureInfo.InvariantCulture, format, "100% {1}") == "Kimlik veya eşleştirme yüklenemedi: 100% {1}");
        var directory = Path.Combine(Path.GetTempPath(), "MacBridge-language-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(directory);
        try
        {
            var path = Path.Combine(directory, "language.json");
            Require(L10n.ReadLanguage(path) == "en");
            File.WriteAllText(path, JsonSerializer.Serialize("tr"));
            Require(L10n.ReadLanguage(path) == "tr");
            File.WriteAllText(path, "invalid JSON");
            Require(L10n.ReadLanguage(path) == "en");
            File.WriteAllText(path, new string('x', 100));
            Require(L10n.ReadLanguage(path) == "en");
        }
        finally { Directory.Delete(directory, true); }
        Console.WriteLine("PASS: English default, Turkish/fallback resources, safe interpolation and language preference recovery");
    }
}
