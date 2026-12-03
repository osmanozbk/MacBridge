using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;

namespace MacBridge.Receiver;

internal sealed class PairingConfirmationWindow : Window
{
    private readonly TaskCompletionSource<bool> result = new(TaskCreationOptions.RunContinuationsAsynchronously);
    internal Task<bool> Result => result.Task;
    internal PairingConfirmationWindow(Window owner, string code)
    {
        Owner = owner;
        Title = "Mac ile eşleştir";
        SizeToContent = SizeToContent.WidthAndHeight;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;
        Resources.MergedDictionaries.Add(owner.Resources);
        SetResourceReference(BackgroundProperty, "WindowBackgroundBrush");
        SetResourceReference(ForegroundProperty, "PrimaryTextBrush");
        FontFamily = new FontFamily("Segoe UI");
        var content = new StackPanel { Margin = new Thickness(24), MaxWidth = 420 };
        content.Children.Add(new TextBlock { Text = "Mac ekranında aynı kod var mı?", TextWrapping = TextWrapping.Wrap, FontSize = 18 });
        var digits = new TextBlock { Text = code, FontSize = 38, FontFamily = new FontFamily("Consolas"), Margin = new Thickness(0, 20, 0, 20) };
        System.Windows.Automation.AutomationProperties.SetName(digits, "Eşleştirme kodu " + string.Join(" ", code.ToCharArray()));
        content.Children.Add(digits);
        content.Children.Add(new TextBlock { Text = "Yalnızca iki ekranda aynı kodu gördüğünde onayla. Kayıtlı cihaz varsa bu eşleştirme onun yerini alır.", TextWrapping = TextWrapping.Wrap });
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right, Margin = new Thickness(0, 20, 0, 0) };
        var cancel = new Button { Content = "İptal", IsCancel = true, Padding = new Thickness(12, 6, 12, 6), Margin = new Thickness(0, 0, 8, 0) };
        cancel.Click += (_, _) => Close();
        var approve = new Button { Content = "Kod aynı, eşleştir", Padding = new Thickness(12, 6, 12, 6) };
        approve.SetResourceReference(StyleProperty, "PrimaryButtonStyle");
        approve.Click += (_, _) => { result.TrySetResult(true); Close(); };
        buttons.Children.Add(cancel); buttons.Children.Add(approve);
        content.Children.Add(buttons);
        Content = content;
        Closed += (_, _) => result.TrySetResult(false);
        PreviewKeyDown += (_, e) => { if (e.Key == Key.Escape) { e.Handled = true; Close(); } };
    }
}
