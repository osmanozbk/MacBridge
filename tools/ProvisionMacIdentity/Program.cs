using System.Diagnostics;
using System.Security.Cryptography;
using System.Text.Json;
using MacBridge.Receiver;

if (!OperatingSystem.IsMacOS() || args.Length != 1 || !File.Exists(args[0]))
    throw new ArgumentException("Usage on Mac: ProvisionMacIdentity /absolute/path/MacBridge.app/Contents/MacOS/MacBridge");
using var certificate = DeviceIdentity.CreateClient();
var password = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
var pfx = certificate.Export(System.Security.Cryptography.X509Certificates.X509ContentType.Pfx, password);
try
{
    var start = new ProcessStartInfo(Path.GetFullPath(args[0]))
    { UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true };
    start.ArgumentList.Add("--install-tls-identity");
    using var process = Process.Start(start) ?? throw new InvalidOperationException("Could not open MacBridge.");
    await process.StandardInput.WriteAsync(JsonSerializer.Serialize(new { pfx, password }));
    process.StandardInput.Close();
    // The app returns public metadata only. Never print or save the import payload.
    var result = await process.StandardOutput.ReadToEndAsync();
    await process.WaitForExitAsync();
    Console.Write(result);
    using var parsed = JsonDocument.Parse(result);
    if (process.ExitCode != 0 || !parsed.RootElement.GetProperty("passed").GetBoolean()) Environment.ExitCode = 1;
}
finally { CryptographicOperations.ZeroMemory(pfx); }
