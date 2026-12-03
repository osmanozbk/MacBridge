using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Threading;
using MacBridge.Receiver;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        var app = new Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
        // Isolated UI geometry test: no user identity/trust store or listener is opened.
        var window = new MainWindow(initializeIdentity: false);
        try
        {
            window.Show();
            Pump(window);
            var original = window.RestoreBounds;
            var video = (Border)window.FindName("VideoBorder");
            var settings = (Expander)window.FindName("PairingExpander");
            Require(!settings.IsExpanded, "Paired window defaults to compact settings");
            Require(video.ActualHeight > window.ActualHeight * 0.60, "Video must occupy most of the window");
            settings.IsExpanded = true; Pump(window);
            settings.IsExpanded = false; Pump(window);
            Require(video.ActualHeight > window.ActualHeight * 0.60, "Collapsing settings must restore video space");
            SaveView(window, "build/layout-windowed.png");
            PressKey(window, Key.F11); CheckFullscreen(window);
            SaveView(window, "build/layout-fullscreen.png");
            PressKey(window, Key.Escape);
            Require(window.WindowState == WindowState.Normal && window.WindowStyle == WindowStyle.SingleBorderWindow,
                "Esc must restore the normal window");
            Require(Math.Abs(window.Width - original.Width) < 1 && Math.Abs(window.Height - original.Height) < 1,
                "Esc must restore original dimensions");
            Require(((FrameworkElement)window.FindName("ConnectionPanel")).Visibility == Visibility.Visible,
                "Controls must return after Esc");
            window.WindowState = WindowState.Maximized; Pump(window);
            PressKey(window, Key.F11); CheckFullscreen(window);
            PressKey(window, Key.F11);
            Require(window.WindowState == WindowState.Maximized && window.WindowStyle == WindowStyle.SingleBorderWindow,
                "F11 must restore an originally maximized window");
            window.WindowState = WindowState.Normal; Pump(window);
            PressKey(window, Key.F11); CheckFullscreen(window);
            window.ApplyProbeUpdate(new ProbeUpdate("Session complete", Kind: ProbeUpdateKind.Completed), video: true); Pump(window);
            Require(window.WindowStyle == WindowStyle.SingleBorderWindow, "Session completion must reveal its status outside fullscreen");
            PressKey(window, Key.F11); CheckFullscreen(window);
            window.ApplyProbeUpdate(new ProbeUpdate("Connection interrupted", Kind: ProbeUpdateKind.Error), video: true); Pump(window);
            Require(window.WindowStyle == WindowStyle.SingleBorderWindow && settings.IsExpanded, "Connection errors must reveal recovery and diagnostics");
            SaveView(window, "build/layout-error.png");
            settings.IsExpanded = false;
            window.WindowState = WindowState.Normal;
            window.Width = window.MinWidth; window.Height = window.MinHeight; Pump(window);
            Require(video.ActualWidth > 0 && video.ActualHeight >= 100, "Compact window must keep a visible video area");
            var address = (ComboBox)window.FindName("InterfaceBox");
            Require(!address.IsVisible, "Network address must stay in collapsed diagnostics");
            Require(!((TextBox)window.FindName("StatusText")).IsVisible, "Detailed counters must stay in diagnostics");
            Require(((Button)window.FindName("StartVideoButton")).IsVisible, "Primary receiver action must remain available");
            SaveView(window, "build/layout-compact.png");
            settings.IsExpanded = true; Pump(window);
            Require(address.IsVisible && ((TextBox)window.FindName("StatusText")).IsVisible, "Diagnostics must remain reachable");
            var footer = (FrameworkElement)window.FindName("FooterPanel");
            var root = (Grid)window.FindName("RootGrid");
            var footerBounds = footer.TransformToAncestor(root).TransformBounds(new Rect(footer.RenderSize));
            Require(footerBounds.Bottom <= root.ActualHeight + 1, "Expanded diagnostics must not push actions below the compact window");
            settings.IsExpanded = false; Pump(window);
            var confirmation = new PairingConfirmationWindow(window, "123456");
            confirmation.Show(); Pump(confirmation);
            SaveView(confirmation, "build/layout-pairing-code.png");
            Require(confirmation.ActualWidth < 600 && confirmation.ActualHeight < 500, "Pairing code dialog must stay compact");
            PressKey(confirmation, Key.Escape);
            Require(confirmation.Result.IsCompletedSuccessfully && !confirmation.Result.Result, "Esc must reject pairing");
            Console.WriteLine("PASS: actual WPF layout/native child bounds, compact settings, full video area, F11/Esc and original dimensions/state");
        }
        finally { window.Close(); app.Shutdown(); }
    }

    private static void CheckFullscreen(MainWindow window)
    {
        Require(window.WindowStyle == WindowStyle.None, "Fullscreen must remove chrome");
        foreach (var name in new[] { "TitlePanel", "ConnectionPanel", "FooterPanel" })
            Require(((FrameworkElement)window.FindName(name)).Visibility == Visibility.Collapsed, name + " must be hidden");
        var top = new WindowInteropHelper(window).Handle;
        var video = (VideoSurface)window.FindName("VideoHost");
        Require(GetClientRect(top, out var parent), "Parent client rectangle");
        Require(GetClientRect(video.WindowHandle, out var child), "Video client rectangle");
        Require(parent.Right > 0 && parent.Bottom > 0 && child.Right == parent.Right && child.Bottom == parent.Bottom,
            $"Video must fill client pixels: parent={parent.Right}x{parent.Bottom}, video={child.Right}x{child.Bottom}");
    }
    private static void PressKey(Window window, Key key)
    {
        var source = PresentationSource.FromVisual(window) ?? throw new InvalidOperationException("Window source missing");
        window.RaiseEvent(new KeyEventArgs(Keyboard.PrimaryDevice, source, 0, key) { RoutedEvent = Keyboard.PreviewKeyDownEvent });
        Pump(window);
    }
    private static void Pump(Window window)
    {
        window.UpdateLayout();
        Dispatcher.CurrentDispatcher.Invoke(() => { }, DispatcherPriority.ApplicationIdle);
        window.UpdateLayout();
    }
    private static void SaveView(Window window, string path)
    {
        // WPF layout evidence only; the native GPU video surface is not captured.
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        var bitmap = new RenderTargetBitmap((int)Math.Ceiling(window.ActualWidth),
            (int)Math.Ceiling(window.ActualHeight), 96, 96, PixelFormats.Pbgra32);
        bitmap.Render(window);
        var encoder = new PngBitmapEncoder();
        encoder.Frames.Add(BitmapFrame.Create(bitmap));
        using var file = File.Create(path);
        encoder.Save(file);
    }
    private static void Require(bool valid, string message) { if (!valid) throw new InvalidOperationException(message); }
    [StructLayout(LayoutKind.Sequential)] private struct RectI { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")][return: MarshalAs(UnmanagedType.Bool)] private static extern bool GetClientRect(IntPtr hwnd, out RectI rectangle);
}
