using System.ComponentModel;
using System.Net;
using System.Net.NetworkInformation;
using System.Windows;
using System.Windows.Input;

namespace MacBridge.Receiver;

public partial class MainWindow : Window
{
    private CancellationTokenSource? probeCancellation;
    private Task? probeTask;
    private bool isClosing;
    private bool isFullScreen;
    private WindowState previousState;

    public MainWindow()
    {
        InitializeComponent();
        RefreshAddresses();
    }

    private void OnRefreshAddresses(object sender, RoutedEventArgs e) => RefreshAddresses();

    private void RefreshAddresses()
    {
        if (probeCancellation != null || isClosing) return;
        var previous = InterfaceBox.SelectedItem as IPAddress;
        try
        {
            var addresses = ReceiverProbeServer.LocalAddresses();
            InterfaceBox.ItemsSource = addresses;
            if (previous != null && addresses.Contains(previous)) InterfaceBox.SelectedItem = previous;
            else InterfaceBox.SelectedIndex = addresses.Length > 0 ? 0 : -1;
            StatusText.Text = addresses.Length > 0 ? "TLS deneyi başlatılmadı" : "Özel yerel IPv4 bulunamadı; ağ bağlantısını kontrol edip adresleri yenileyin.";
        }
        catch (NetworkInformationException)
        {
            InterfaceBox.ItemsSource = null;
            StatusText.Text = "Yerel ağ adresleri okunamadı; adresleri yeniden yenileyin.";
        }
        StartProbeButton.IsEnabled = InterfaceBox.SelectedItem is IPAddress;
    }

    private async void OnStartProbe(object sender, RoutedEventArgs e)
    {
        if (isClosing || probeCancellation != null || InterfaceBox.SelectedItem is not IPAddress address) return;
        var cancellation = new CancellationTokenSource();
        probeCancellation = cancellation;
        StartProbeButton.IsEnabled = false;
        InterfaceBox.IsEnabled = false;
        RefreshAddressesButton.IsEnabled = false;
        StopProbeButton.IsEnabled = true;
        FingerprintBox.Text = "";
        var progress = new Progress<ProbeUpdate>(update =>
        {
            if (isClosing || !ReferenceEquals(probeCancellation, cancellation)) return;
            StatusText.Text = update.Message;
            if (update.Fingerprint != null) FingerprintBox.Text = update.Fingerprint;
        });
        probeTask = Task.Run(() => ReceiverProbeServer.RunAsync(address, progress, cancellation.Token));
        try { await probeTask; }
        catch (OperationCanceledException) { if (!isClosing) StatusText.Text = "TLS deneyi durduruldu veya süresi doldu."; }
        catch (Exception error)
        { if (!isClosing) StatusText.Text = $"TLS deneyi başlatılamadı: {error.Message}"; }
        finally
        {
            cancellation.Dispose();
            probeCancellation = null;
            probeTask = null;
            if (!isClosing)
            {
                StartProbeButton.IsEnabled = InterfaceBox.SelectedItem is IPAddress;
                InterfaceBox.IsEnabled = true;
                RefreshAddressesButton.IsEnabled = true;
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

    protected override async void OnClosing(CancelEventArgs e)
    {
        base.OnClosing(e);
        if (e.Cancel || probeTask is not { IsCompleted: false } running) return;
        e.Cancel = true;
        if (isClosing) return;
        isClosing = true;
        probeCancellation?.Cancel();
        try { await running; }
        catch (OperationCanceledException) { }
        catch (Exception) when (running.IsFaulted) { /* The start handler observes the failure. */ }
        // Queue Close even if cancellation completed synchronously; Closing must unwind first.
        if (!Dispatcher.HasShutdownStarted) _ = Dispatcher.BeginInvoke(new Action(Close));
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
