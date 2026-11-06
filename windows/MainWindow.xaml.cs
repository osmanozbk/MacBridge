using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Windows;
using System.Windows.Input;

namespace MacBridge.Receiver;

public partial class MainWindow : Window
{
    private CancellationTokenSource? probeCancellation;
    private bool isClosing;
    private bool isFullScreen;
    private WindowState previousState;

    public MainWindow()
    {
        InitializeComponent();
        try
        {
            InterfaceBox.ItemsSource = ReceiverProbeServer.LocalAddresses();
            InterfaceBox.SelectedIndex = 0;
        }
        catch (NetworkInformationException) { StatusText.Text = "Yerel ağ adresleri okunamadı."; }
        StartProbeButton.IsEnabled = InterfaceBox.SelectedItem is IPAddress;
    }

    private async void OnStartProbe(object sender, RoutedEventArgs e)
    {
        if (probeCancellation != null || InterfaceBox.SelectedItem is not IPAddress address) return;
        var cancellation = new CancellationTokenSource();
        probeCancellation = cancellation;
        StartProbeButton.IsEnabled = false;
        InterfaceBox.IsEnabled = false;
        StopProbeButton.IsEnabled = true;
        FingerprintBox.Text = "";
        var progress = new Progress<ProbeUpdate>(update =>
        {
            if (isClosing) return;
            StatusText.Text = update.Message;
            if (update.Fingerprint != null) FingerprintBox.Text = update.Fingerprint;
        });
        try { await Task.Run(() => ReceiverProbeServer.RunAsync(address, progress, cancellation.Token)); }
        catch (OperationCanceledException) { if (!isClosing) StatusText.Text = "TLS deneyi durduruldu veya süresi doldu."; }
        catch (Exception error) when (error is SocketException or CryptographicException or IOException or ArgumentException)
        { if (!isClosing) StatusText.Text = $"TLS deneyi başlatılamadı: {error.Message}"; }
        finally
        {
            cancellation.Dispose();
            probeCancellation = null;
            if (!isClosing)
            {
                StartProbeButton.IsEnabled = true;
                InterfaceBox.IsEnabled = true;
                StopProbeButton.IsEnabled = false;
                FingerprintBox.Text = "";
            }
        }
    }

    private void OnStopProbe(object sender, RoutedEventArgs e) => probeCancellation?.Cancel();

    private void OnCopyFingerprint(object sender, RoutedEventArgs e)
    {
        if (FingerprintBox.Text.Length == 0) return;
        try { Clipboard.SetText(FingerprintBox.Text); }
        catch (System.Runtime.InteropServices.ExternalException)
        { StatusText.Text = "Kopyalanamadı; parmak izini seçip elle kopyalayın."; }
    }

    protected override void OnClosed(EventArgs e)
    {
        isClosing = true;
        probeCancellation?.Cancel();
        base.OnClosed(e);
    }

    private void OnToggleFullScreen(object sender, RoutedEventArgs e) => SetFullScreen(!isFullScreen);

    private void OnPreviewKeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.F11 && !e.IsRepeat)
        {
            SetFullScreen(!isFullScreen);
            e.Handled = true;
        }
        else if (e.Key == Key.Escape && isFullScreen)
        {
            SetFullScreen(false);
            e.Handled = true;
        }
    }

    private void SetFullScreen(bool enabled)
    {
        if (isFullScreen == enabled) return;
        if (enabled)
        {
            previousState = WindowState;
            WindowState = WindowState.Normal;
            WindowStyle = WindowStyle.None;
            ResizeMode = ResizeMode.NoResize;
            WindowState = WindowState.Maximized;
        }
        else
        {
            WindowState = WindowState.Normal;
            WindowStyle = WindowStyle.SingleBorderWindow;
            ResizeMode = ResizeMode.CanResize;
            WindowState = previousState;
        }
        isFullScreen = enabled;
        FullScreenButton.Content = enabled ? "Tam ekrandan çık (Esc)" : "Tam ekran (F11)";
    }
}
