using System.Windows;
using System.Windows.Media;

namespace MacBridge.Receiver;

/// Small app-local palette; no theme runtime, animations or system preference writes.
internal static class ReceiverTheme
{
    internal static void Apply(Window window, bool highContrast)
    {
        Brush ColorBrush(string value)
        {
            var brush = new SolidColorBrush((Color)ColorConverter.ConvertFromString(value));
            brush.Freeze();
            return brush;
        }
        window.Resources["WindowBackgroundBrush"] = highContrast ? SystemColors.WindowBrush : ColorBrush("#101217");
        window.Resources["SurfaceBrush"] = highContrast ? SystemColors.ControlBrush : ColorBrush("#1C2029");
        window.Resources["OutlineBrush"] = highContrast ? SystemColors.WindowTextBrush : ColorBrush("#333A48");
        window.Resources["PrimaryTextBrush"] = highContrast ? SystemColors.WindowTextBrush : ColorBrush("#F2F5FA");
        window.Resources["SecondaryTextBrush"] = highContrast ? SystemColors.WindowTextBrush : ColorBrush("#A5AEBD");
        window.Resources["DisabledTextBrush"] = highContrast ? SystemColors.GrayTextBrush : ColorBrush("#727C8C");
        window.Resources["AccentBrush"] = highContrast ? SystemColors.HighlightBrush : ColorBrush("#2581EF");
        window.Resources["AccentTextBrush"] = highContrast ? SystemColors.HighlightTextBrush : Brushes.White;
    }
}
