using System.ComponentModel;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Net;
using System.Net.NetworkInformation;
using System.Windows;
using System.Windows.Input;

namespace MacBridge.Receiver;

public partial class MainWindow : Window
{
    private CancellationTokenSource? probeCancellation;
    private Task? probeTask;
    private X509Certificate2? deviceIdentity;
    private readonly TrustedMacStore trustStore = new();
    private string? approvedMac;
    private bool isClosing;
    private bool isFullScreen;
    private WindowState previousState;
    private Rect previousBounds;

    public MainWindow() : this(initializeIdentity: true) { }

    internal MainWindow(bool initializeIdentity)
    {
        InitializeComponent();
        if (!initializeIdentity) { UpdatePairingControls(); return; }
        RefreshAddresses();
        try
        {
            deviceIdentity = DeviceIdentity.LoadOrCreateReceiver();
            FingerprintBox.Text = deviceIdentity.GetCertHashString(HashAlgorithmName.SHA256);
            approvedMac = trustStore.Load(FingerprintBox.Text);
            MacFingerprintBox.Text = approvedMac ?? "";
            StatusText.Text = approvedMac == null ? "Mac ile eşleştir’i seç, ardından Mac’te Ekran ekle’yi aç." : "Kayıtlı Mac hazır. Görüntü alıcısını başlatıp Mac’ten bu cihazı seç.";
        }
        catch (Exception error) { StatusText.Text = $"Kimlik veya eşleştirme yüklenemedi: {error.Message}"; }
        PairingExpander.IsExpanded = false;
        UpdatePairingControls();
        ShowIdleState();
    }

    private void UpdatePairingControls()
    {
        var idle = probeCancellation == null && !isClosing;
        StartProbeButton.IsEnabled = idle && deviceIdentity != null && approvedMac != null && InterfaceBox.SelectedItem is IPAddress;
        StartVideoButton.IsEnabled = StartProbeButton.IsEnabled;
        EasyPairButton.IsEnabled = idle && deviceIdentity != null && InterfaceBox.SelectedItem is IPAddress;
        PairButton.IsEnabled = idle && deviceIdentity != null;
        ForgetButton.IsEnabled = idle && deviceIdentity != null;
        MacFingerprintBox.IsEnabled = idle;
    }

    private void OnPair(object sender, RoutedEventArgs e)
    {
        if (deviceIdentity == null || probeCancellation != null) return;
        try
        {
            var pin = CertificatePin.Normalize(MacFingerprintBox.Text);
            if (MessageBox.Show(this, $"Mac ekranında aynı parmak izinin gösterildiğini doğrulayın:\n\n{pin}\n\nBu Mac’e güvenilsin mi?",
                "Mac’i onayla", MessageBoxButton.YesNo, MessageBoxImage.Question, MessageBoxResult.No) != MessageBoxResult.Yes) return;
            trustStore.Save(FingerprintBox.Text, pin);
            approvedMac = pin;
            MacFingerprintBox.Text = pin;
            PairingExpander.IsExpanded = false;
            StatusText.Text = "Mac kaydedildi. Mac’te de Windows kimliğini onaylayın.";
        }
        catch (Exception error) { StatusText.Text = $"Eşleştirme kaydedilemedi: {error.Message}"; }
        UpdatePairingControls();
        ShowIdleState();
    }

    private void OnForget(object sender, RoutedEventArgs e)
    {
        if (probeCancellation != null) return;
        if (MessageBox.Show(this, "Kayıtlı Mac’e verilen güven kaldırılsın mı?", "Eşleştirmeyi unut",
            MessageBoxButton.YesNo, MessageBoxImage.Question, MessageBoxResult.No) != MessageBoxResult.Yes) return;
        try { trustStore.Forget(); approvedMac = null; MacFingerprintBox.Clear(); StatusText.Text = "Eşleştirme unutuldu."; }
        catch (Exception error) { StatusText.Text = $"Eşleştirme silinemedi: {error.Message}"; }
        UpdatePairingControls();
        ShowIdleState();
    }

    private void ShowState(string title, string hint)
    {
        ConnectionTitle.Text = title;
        ConnectionHint.Text = hint;
    }

    private void ShowIdleState()
    {
        if (deviceIdentity == null) ShowState("MacBridge hazır değil", "Kimlik yüklenemedi. Ayrıntıları tanılama bölümünden kontrol et.");
        else if (InterfaceBox.SelectedItem is not IPAddress) ShowState("Ağ bağlantısı bulunamadı", "Yerel ağa bağlan, ardından Bağlantı ayrıntıları bölümünden adresleri yenile.");
        else if (approvedMac == null) ShowState("Mac’ini eşleştir", "Mac ile eşleştir’i seç; ardından Mac’te Ekran ekle’yi aç.");
        else ShowState("Kayıtlı Mac’in hazır", "Bağlantıya hazır ol’u seç; ardından Mac’te Ekran ekle’den bu bilgisayara bağlan.");
    }

    private void OnInterfaceChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        // Selection can change during InitializeComponent, before all named controls exist.
        if (ConnectionTitle == null || StartVideoButton == null) return;
        UpdatePairingControls();
        if (probeCancellation == null) ShowIdleState();
    }

    private void OnRefreshAddresses(object sender, RoutedEventArgs e)
    {
        RefreshAddresses();
        ShowIdleState();
    }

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
            StatusText.Text = addresses.Length > 0 ? "Ağ adresleri hazır." : "Özel yerel IPv4 bulunamadı; ağ bağlantısını kontrol edip adresleri yenileyin.";
        }
        catch (NetworkInformationException)
        {
            InterfaceBox.ItemsSource = null;
            StatusText.Text = "Yerel ağ adresleri okunamadı; adresleri yeniden yenileyin.";
        }
        UpdatePairingControls();
    }

    private async void OnStartPairing(object sender, RoutedEventArgs e)
    {
        if (isClosing || probeCancellation != null || deviceIdentity == null || InterfaceBox.SelectedItem is not IPAddress address) return;
        SetFullScreen(false);
        var cancellation = new CancellationTokenSource();
        probeCancellation = cancellation;
        InterfaceBox.IsEnabled = false;
        RefreshAddressesButton.IsEnabled = false;
        StopProbeButton.IsEnabled = true;
        StatusText.Text = "Mac’te Ekran ekle’yi açıp bu bilgisayarı seç. Eşleştirme en fazla 15 dakika açık.";
        UpdatePairingControls();
        ShowState("Mac’ini bekliyor", "Mac’te Ekran ekle’yi aç. İki bilgisayardaki kısa kodu karşılaştırıp onayla.");
        string? paired = null;
        var identity = deviceIdentity;
        var task = Task.Run(() => EasyPairingServer.RunAsync(address, identity, ConfirmCodeAsync, cancellation.Token));
        probeTask = task;
        try
        {
            var candidate = await task;
            trustStore.Save(FingerprintBox.Text, candidate);
            paired = candidate;
            approvedMac = paired;
            MacFingerprintBox.Text = paired;
            PairingExpander.IsExpanded = false;
            StatusText.Text = "Mac eşleştirildi. Görüntü alıcısı açılıyor…";
        }
        catch (OperationCanceledException) { StatusText.Text = "Eşleştirme iptal edildi veya süresi doldu."; }
        catch (Exception error) { StatusText.Text = $"Eşleştirme tamamlanamadı: {error.Message}"; }
        finally
        {
            cancellation.Dispose();
            probeCancellation = null;
            probeTask = null;
            if (!isClosing)
            {
                InterfaceBox.IsEnabled = true;
                RefreshAddressesButton.IsEnabled = true;
                StopProbeButton.IsEnabled = false;
                UpdatePairingControls();
            }
        }
        if (paired != null && approvedMac == paired && !isClosing) await StartListenerAsync(true);
        else if (!isClosing) ShowState("Eşleştirme tamamlanmadı", "Yeniden deneyebilir veya tanılama bölümündeki ayrıntıları kontrol edebilirsin.");
    }

    private async Task<bool> ConfirmCodeAsync(string code, CancellationToken token)
    {
        var dialog = await Dispatcher.InvokeAsync(() => new PairingConfirmationWindow(this, code));
        using var cancellation = token.Register(() => Dispatcher.BeginInvoke(new Action(dialog.Close)));
        await Dispatcher.InvokeAsync(dialog.Show);
        return await dialog.Result;
    }

    private async void OnStartProbe(object sender, RoutedEventArgs e) => await StartListenerAsync(false);
    private async void OnStartVideo(object sender, RoutedEventArgs e) => await StartListenerAsync(true);

    private async Task StartListenerAsync(bool video)
    {
        if (isClosing || probeCancellation != null || deviceIdentity == null || approvedMac == null || InterfaceBox.SelectedItem is not IPAddress address) return;
        var window = VideoHost.WindowHandle;
        if (video && window == IntPtr.Zero) { StatusText.Text = "Video penceresi hazır değil."; return; }
        var cancellation = new CancellationTokenSource();
        probeCancellation = cancellation;
        if (video) PairingExpander.IsExpanded = false;
        StartProbeButton.IsEnabled = false;
        InterfaceBox.IsEnabled = false;
        RefreshAddressesButton.IsEnabled = false;
        StopProbeButton.IsEnabled = true;
        UpdatePairingControls();
        ShowState(video ? "Alıcı hazırlanıyor" : "Bağlantı deneyi hazırlanıyor", "Bağlantı ayrıntıları tanılama bölümünde gösterilir.");
        var progress = new Progress<ProbeUpdate>(update =>
        {
            if (isClosing || !ReferenceEquals(probeCancellation, cancellation)) return;
            ApplyProbeUpdate(update, video);
        });
        probeTask = Task.Run(async () =>
        {
            await (video
            ? ReceiverProbeServer.RunVideoAsync(address, deviceIdentity, approvedMac, progress, cancellation.Token,
                async (tls, token) => {
                    try { await VideoReceiver.ReceiveAsync(tls, window, progress, token); }
                    finally { await Dispatcher.InvokeAsync(VideoHost.ClearSurface); }
                })
            : ReceiverProbeServer.RunPairedAsync(address, deviceIdentity, approvedMac, progress, cancellation.Token));
        });
        try { await probeTask; }
        catch (OperationCanceledException)
        {
            if (!isClosing) {
                StatusText.Text = video ? "Görüntü alıcısı durduruldu." : "TLS deneyi durduruldu veya süresi doldu.";
                ShowState("Alıcı durduruldu", "Tekrar kullanmak için Bağlantıya hazır ol’u seç.");
            }
        }
        catch (Exception error)
        {
            if (!isClosing) {
                StatusText.Text = $"Alıcı başlatılamadı: {error.Message}";
                ShowState("Alıcı başlatılamadı", "Ağ bağlantısını ve tanılama bölümündeki hata ayrıntısını kontrol et.");
                PairingExpander.IsExpanded = true;
            }
        }
        finally
        {
            cancellation.Dispose();
            probeCancellation = null;
            probeTask = null;
            if (!isClosing)
            {
                UpdatePairingControls();
                InterfaceBox.IsEnabled = true;
                RefreshAddressesButton.IsEnabled = true;
                StopProbeButton.IsEnabled = false;
            }
        }
    }

    internal void ApplyProbeUpdate(ProbeUpdate update, bool video)
    {
        StatusText.Text = update.Message;
        if (update.Fingerprint != null) FingerprintBox.Text = update.Fingerprint;
        switch (update.Kind)
        {
            case ProbeUpdateKind.Listening:
                ShowState(video ? "Mac’ten bağlantı bekleniyor" : "TLS deneyi hazır", video
                    ? "Mac’te Ekran ekle’yi açıp bu bilgisayarı seç. Alıcı sen durdurana kadar açık kalır."
                    : "Süreli bağlantı deneyi açık; ayrıntılar tanılama bölümünde.");
                break;
            case ProbeUpdateKind.Receiving:
                ShowState("Mac’in ikinci ekranı bağlı", "Tam ekran için F11 · Geri dönmek için Esc · Klavye ve trackpad Mac’te kullanılır.");
                break;
            case ProbeUpdateKind.Completed:
                SetFullScreen(false);
                ShowState("Oturum tamamlandı", "Sonuçlar tanılama bölümünde. Mac’ten yeniden bağlanabilirsin.");
                break;
            case ProbeUpdateKind.Error:
                SetFullScreen(false);
                ShowState("Bağlantı kesildi veya kurulamadı", "Alıcı durumunu ve hata ayrıntısını tanılama bölümünden kontrol et.");
                PairingExpander.IsExpanded = true;
                break;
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
        deviceIdentity?.Dispose();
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
            previousBounds = RestoreBounds;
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
            if (!previousBounds.IsEmpty) {
                Left = previousBounds.Left; Top = previousBounds.Top;
                Width = previousBounds.Width; Height = previousBounds.Height;
            }
            WindowState = previousState;
        }
        TitlePanel.Visibility = enabled ? Visibility.Collapsed : Visibility.Visible;
        ConnectionPanel.Visibility = enabled ? Visibility.Collapsed : Visibility.Visible;
        FooterPanel.Visibility = enabled ? Visibility.Collapsed : Visibility.Visible;
        RootGrid.Margin = enabled ? new Thickness(0) : new Thickness(16);
        System.Windows.Controls.Grid.SetRow(VideoBorder, enabled ? 0 : 2);
        System.Windows.Controls.Grid.SetRowSpan(VideoBorder, enabled ? 4 : 1);
        isFullScreen = enabled;
        FullScreenButton.Content = enabled ? "Tam ekrandan çık (Esc)" : "Tam ekran (F11)";
    }
}
