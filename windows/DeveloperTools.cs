namespace MacBridge.Receiver;

internal static class DeveloperTools
{
    internal static readonly bool IsEnabled = Environment.GetEnvironmentVariable("MACBRIDGE_DEVELOPER_TOOLS") == "1";
}
