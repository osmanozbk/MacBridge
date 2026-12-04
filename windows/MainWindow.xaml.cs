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
    private readonly bool developerToolsEnabled;
    private bool initializingLanguage = true;
    private WindowState previousState;
    private Rect previousBounds;

    public MainWindow() : this(initializeIdentity: true) { }

    internal MainWindow(bool initializeIdentity, bool? enableDeveloperTools = null)
    {
        developerToolsEnabled = enableDeveloperTools ?? DeveloperTools.IsEnabled;
        InitializeComponent();
        Language = System.Windows.Markup.XmlLanguage.GetLanguage(L10n.LanguageCode);
        LanguageBox.SelectedValue = L10n.LanguageCode;
        initializingLanguage = false;
        ReceiverTheme.Apply(this, SystemParameters.HighContrast);
        SystemParameters.StaticPropertyChanged += OnSystemSettingChanged;
        PairingExpander.Visibility = developerToolsEnabled ? Visibility.Visible : Visibility.Collapsed;
        PairingExpander.IsEnabled = developerToolsEnabled;
        if (!initializeIdentity) { UpdatePairingControls(); return; }
        RefreshAddresses();
        try
        {
            deviceIdentity = DeviceIdentity.LoadOrCreateReceiver();
            FingerprintBox.Text = deviceIdentity.GetCertHashString(HashAlgorithmName.SHA256);
            approvedMac = trustStore.Load(FingerprintBox.Text);
            MacFingerprintBox.Text = approvedMac ?? "";
            StatusText.Text = approvedMac == null ? L10n.S("Choose Pair with Mac, then open Add display on your Mac.") : L10n.S("Your saved Mac is ready. Choose Ready to connect, then connect from your Mac.");
        }
        catch (Exception error) { StatusText.Text = L10n.F($"Could not load the identity or pairing: {error.Message}"); }
        PairingExpander.IsExpanded = false;
        UpdatePairingControls();
        ShowIdleState();
    }

    private void OnLanguageChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        if (initializingLanguage || LanguageBox.SelectedValue is not string code) return;
        try
        {
            L10n.SaveLanguage(code);
            LanguageHint.Visibility = code == L10n.LanguageCode ? Visibility.Collapsed : Visibility.Visible;
        }
        catch (Exception error) when (error is System.IO.IOException or UnauthorizedAccessException)
        {
            MessageBox.Show(this, L10n.F($"Could not save the language preference: {error.Message}"), "MacBridge");
        }
    }

    private void UpdatePairingControls()
    {
        var idle = probeCancellation == null && !isClosing;
        var canListen = idle && deviceIdentity != null && approvedMac != null && InterfaceBox.SelectedItem is IPAddress;
        StartVideoButton.IsEnabled = canListen;
        StartProbeButton.IsEnabled = developerToolsEnabled && canListen;
        EasyPairButton.IsEnabled = idle && deviceIdentity != null && InterfaceBox.SelectedItem is IPAddress;
        PairButton.IsEnabled = developerToolsEnabled && idle && deviceIdentity != null;
        ForgetButton.IsEnabled = idle && deviceIdentity != null;
        MacFingerprintBox.IsEnabled = developerToolsEnabled && idle;
        var listening = probeCancellation != null;
        StartVideoButton.Visibility = !listening && approvedMac != null ? Visibility.Visible : Visibility.Collapsed;
        EasyPairButton.Visibility = !listening ? Visibility.Visible : Visibility.Collapsed;
        EasyPairButton.Style = (Style)FindResource(approvedMac == null ? "PrimaryButtonStyle" : typeof(System.Windows.Controls.Button));
        StopProbeButton.Visibility = listening ? Visibility.Visible : Visibility.Collapsed;
        ForgetButton.Visibility = idle && approvedMac != null ? Visibility.Visible : Visibility.Collapsed;
    }

    private void OnPair(object sender, RoutedEventArgs e)
    {
        if (!developerToolsEnabled || deviceIdentity == null || probeCancellation != null) return;
        try
        {
            var pin = CertificatePin.Normalize(MacFingerprintBox.Text);
            if (MessageBox.Show(this, L10n.F($"Verify that the Mac shows the same fingerprint:\n\n{pin}\n\nTrust this Mac?"),
                L10n.S("Approve Mac"), MessageBoxButton.YesNo, MessageBoxImage.Question, MessageBoxResult.No) != MessageBoxResult.Yes) return;
            trustStore.Save(FingerprintBox.Text, pin);
            approvedMac = pin;
            MacFingerprintBox.Text = pin;
            PairingExpander.IsExpanded = false;
            StatusText.Text = L10n.S("Mac saved. Approve the Windows identity on the Mac too.");
        }
        catch (Exception error) { StatusText.Text = L10n.F($"Could not save pairing: {error.Message}"); }
        UpdatePairingControls();
        ShowIdleState();
    }

    private void OnForget(object sender, RoutedEventArgs e)
    {
        if (probeCancellation != null) return;
        if (MessageBox.Show(this, L10n.S("Remove trust in the saved Mac?"), L10n.S("Forget pairing"),
            MessageBoxButton.YesNo, MessageBoxImage.Question, MessageBoxResult.No) != MessageBoxResult.Yes) return;
        try { trustStore.Forget(); approvedMac = null; MacFingerprintBox.Clear(); StatusText.Text = L10n.S("Pairing forgotten."); }
        catch (Exception error) { StatusText.Text = L10n.F($"Could not remove pairing: {error.Message}"); }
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
        if (deviceIdentity == null) ShowState(L10n.S("MacBridge is not ready"), L10n.S("Reopen the app and try again."));
        else if (InterfaceBox.SelectedItem is not IPAddress) ShowState(L10n.S("No network connection found"), L10n.S("Connect to your local network, then choose Refresh network."));
        else if (approvedMac == null) ShowState(L10n.S("Pair your Mac"), L10n.S("Choose Pair with Mac, then open Add display on your Mac."));
        else ShowState(L10n.S("Your saved Mac is ready"), L10n.S("Choose Ready to connect, then select this computer in Add display on your Mac."));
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
            StatusText.Text = addresses.Length > 0 ? L10n.S("Network addresses ready.") : L10n.S("No private local IPv4 address was found; check your connection and refresh the addresses.");
        }
        catch (NetworkInformationException)
        {
            InterfaceBox.ItemsSource = null;
            StatusText.Text = L10n.S("Could not read local network addresses; refresh them and try again.");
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
        StatusText.Text = L10n.S("Open Add display on your Mac and select this computer. Pairing stays open for up to 15 minutes.");
        UpdatePairingControls();
        ShowState(L10n.S("Waiting for your Mac"), L10n.S("Open Add display on your Mac. Compare and approve the short code on both computers."));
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
            StatusText.Text = L10n.S("Mac paired. Starting the video receiver…");
        }
        catch (OperationCanceledException) { StatusText.Text = L10n.S("Pairing was cancelled or timed out."); }
        catch (Exception error) { StatusText.Text = L10n.F($"Could not complete pairing: {error.Message}"); }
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
        else if (!isClosing) ShowState(L10n.S("Pairing not completed"), L10n.S("Check that both devices are on the same network, then compare and approve the code on both screens."));
    }

    private async Task<bool> ConfirmCodeAsync(string code, CancellationToken token)
    {
        var dialog = await Dispatcher.InvokeAsync(() => new PairingConfirmationWindow(this, code));
        using var cancellation = token.Register(() => Dispatcher.BeginInvoke(new Action(dialog.Close)));
        await Dispatcher.InvokeAsync(dialog.Show);
        return await dialog.Result;
    }

    private async void OnStartProbe(object sender, RoutedEventArgs e)
    {
        if (developerToolsEnabled) await StartListenerAsync(false);
    }
    private async void OnStartVideo(object sender, RoutedEventArgs e) => await StartListenerAsync(true);

    private async Task StartListenerAsync(bool video)
    {
        if (isClosing || probeCancellation != null || deviceIdentity == null || approvedMac == null || InterfaceBox.SelectedItem is not IPAddress address) return;
        var window = VideoHost.WindowHandle;
        if (video && window == IntPtr.Zero) {
            StatusText.Text = L10n.S("The video window is not ready.");
            ShowState(L10n.S("The video area is not ready"), L10n.S("Reopen the app and try again."));
            return;
        }
        var cancellation = new CancellationTokenSource();
        probeCancellation = cancellation;
        if (video) PairingExpander.IsExpanded = false;
        StartProbeButton.IsEnabled = false;
        InterfaceBox.IsEnabled = false;
        RefreshAddressesButton.IsEnabled = false;
        StopProbeButton.IsEnabled = true;
        UpdatePairingControls();
        ShowState(video ? L10n.S("Preparing receiver") : L10n.S("Preparing connection test"), L10n.S("MacBridge is preparing the connection. Choose Stop to cancel."));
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
                SetVideoActive(false);
                StatusText.Text = video ? L10n.S("The video receiver was stopped.") : L10n.S("The TLS test was stopped or timed out.");
                ShowState(L10n.S("Receiver stopped"), L10n.S("Choose Ready to connect to use it again."));
            }
        }
        catch (Exception error)
        {
            if (!isClosing) {
                SetVideoActive(false);
                StatusText.Text = L10n.F($"Could not start the receiver: {error.Message}");
                ShowState(L10n.S("Could not start the receiver"), L10n.S("Check that you are on the same local network, then choose Refresh network and try again."));
                PairingExpander.IsExpanded = developerToolsEnabled;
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
                ShowState(video ? L10n.S("Waiting for a connection from your Mac") : L10n.S("TLS test ready"), video
                    ? L10n.S("Open Add display on your Mac and select this computer. The receiver stays open until you stop it.")
                    : L10n.S("A time-limited connection test is running; see diagnostics for details."));
                break;
            case ProbeUpdateKind.Receiving:
                SetVideoActive(true);
                ShowState(L10n.S("Your Mac's second display is connected"), L10n.S("F11 for full screen · Esc to go back · Use the keyboard and trackpad on your Mac."));
                break;
            case ProbeUpdateKind.Completed:
                SetFullScreen(false);
                SetVideoActive(false);
                ShowState(L10n.S("Session completed"), L10n.S("You can connect again from your Mac."));
                break;
            case ProbeUpdateKind.Error:
                SetFullScreen(false);
                SetVideoActive(false);
                ShowState(L10n.S("Connection lost or could not be established"), L10n.S("Check that both devices are on the same network and reconnect from your Mac. Stop and restart the receiver if needed."));
                PairingExpander.IsExpanded = developerToolsEnabled;
                break;
        }
    }

    private void SetVideoActive(bool active)
    {
        VideoHost.Visibility = active ? Visibility.Visible : Visibility.Hidden;
        EmptyStatePanel.Visibility = active ? Visibility.Collapsed : Visibility.Visible;
    }

    private void OnSystemSettingChanged(object? sender, PropertyChangedEventArgs e)
    {
        if (e.PropertyName != nameof(SystemParameters.HighContrast) || isClosing || Dispatcher.HasShutdownStarted) return;
        _ = Dispatcher.InvokeAsync(() => {
            if (!isClosing) ReceiverTheme.Apply(this, SystemParameters.HighContrast);
        });
    }

    private void OnStopProbe(object sender, RoutedEventArgs e) => probeCancellation?.Cancel();

    private void OnCopyFingerprint(object sender, RoutedEventArgs e)
    {
        if (!developerToolsEnabled || FingerprintBox.Text.Length == 0) return;
        try { Clipboard.SetText(FingerprintBox.Text); }
        catch (System.Runtime.InteropServices.ExternalException)
        { StatusText.Text = L10n.S("Could not copy; select the fingerprint and copy it manually."); }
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
        SystemParameters.StaticPropertyChanged -= OnSystemSettingChanged;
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
        RootGrid.Margin = enabled ? new Thickness(0) : new Thickness(20);
        System.Windows.Controls.Grid.SetRow(VideoBorder, enabled ? 0 : 2);
        System.Windows.Controls.Grid.SetRowSpan(VideoBorder, enabled ? 4 : 1);
        isFullScreen = enabled;
        FullScreenButton.Content = enabled ? L10n.S("Exit full screen (Esc)") : L10n.S("Full screen (F11)");
    }
}
