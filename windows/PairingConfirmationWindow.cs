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
        Language = owner.Language;
        Title = L10n.S("Pair with Mac");
        SizeToContent = SizeToContent.WidthAndHeight;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;
        Resources.MergedDictionaries.Add(owner.Resources);
        SetResourceReference(BackgroundProperty, "WindowBackgroundBrush");
        SetResourceReference(ForegroundProperty, "PrimaryTextBrush");
        FontFamily = new FontFamily("Segoe UI");
        var content = new StackPanel { Margin = new Thickness(24), MaxWidth = 420 };
        content.Children.Add(new TextBlock { Text = L10n.S("Does the Mac show the same code?"), TextWrapping = TextWrapping.Wrap, FontSize = 18 });
        var digits = new TextBlock { Text = code, FontSize = 38, FontFamily = new FontFamily("Consolas"), Margin = new Thickness(0, 20, 0, 20) };
        System.Windows.Automation.AutomationProperties.SetName(digits, L10n.S("Pairing code ") + string.Join(" ", code.ToCharArray()));
        content.Children.Add(digits);
        content.Children.Add(new TextBlock { Text = L10n.S("Approve only if both screens show the same code. This pairing replaces any previously saved device."), TextWrapping = TextWrapping.Wrap });
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right, Margin = new Thickness(0, 20, 0, 0) };
        var cancel = new Button { Content = L10n.S("Cancel"), IsCancel = true, Padding = new Thickness(12, 6, 12, 6), Margin = new Thickness(0, 0, 8, 0) };
        cancel.Click += (_, _) => Close();
        var approve = new Button { Content = L10n.S("Same code, pair"), Padding = new Thickness(12, 6, 12, 6) };
        approve.SetResourceReference(StyleProperty, "PrimaryButtonStyle");
        approve.Click += (_, _) => { result.TrySetResult(true); Close(); };
        buttons.Children.Add(cancel); buttons.Children.Add(approve);
        content.Children.Add(buttons);
        Content = content;
        Closed += (_, _) => result.TrySetResult(false);
        PreviewKeyDown += (_, e) => { if (e.Key == Key.Escape) { e.Handled = true; Close(); } };
    }
}
