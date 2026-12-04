using System.Globalization;
using System.IO;
using System.Resources;
using System.Text.Json;

namespace MacBridge.Receiver;

internal static class L10n
{
    private static readonly ResourceManager Messages = new("MacBridge.Receiver.Strings", typeof(L10n).Assembly);
    private static readonly string PreferencePath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "MacBridge", "language.json");
    internal static readonly string LanguageCode = OperatingSystem.IsWindows() ? ReadLanguage(PreferencePath) : "en";
    internal static readonly CultureInfo Culture = CultureInfo.GetCultureInfo(LanguageCode);

    internal static string Normalize(string? value) => value == "tr" ? "tr" : "en";
    internal static string S(string key) => Get(key, Culture);
    internal static string Get(string key, CultureInfo culture) => Messages.GetString(key, culture) ?? key;
    internal static string F(FormattableString message) =>
        string.Format(Culture, Get(message.Format, Culture), message.GetArguments());

    internal static string ReadLanguage(string path)
    {
        try
        {
            if (!File.Exists(path) || new FileInfo(path).Length > 64) return "en";
            return Normalize(JsonSerializer.Deserialize<string>(File.ReadAllText(path)));
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException or JsonException) { return "en"; }
    }

    internal static void SaveLanguage(string code)
    {
        if (code is not ("en" or "tr")) throw new ArgumentException("Unsupported language.", nameof(code));
        Directory.CreateDirectory(Path.GetDirectoryName(PreferencePath)!);
        File.WriteAllText(PreferencePath, JsonSerializer.Serialize(code));
    }
}
