using System.Windows;

namespace MacBridge.Receiver;

public partial class App : Application
{
    public App()
    {
        System.Globalization.CultureInfo.DefaultThreadCurrentUICulture = L10n.Culture;
        System.Globalization.CultureInfo.CurrentUICulture = L10n.Culture;
    }
}
