using System.Windows;
using System.Windows.Input;

namespace MacBridge.Receiver;

public partial class MainWindow : Window
{
    private bool isFullScreen;
    private WindowState previousState;

    public MainWindow()
    {
        InitializeComponent();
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
