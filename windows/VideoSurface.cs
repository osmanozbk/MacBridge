using System.Runtime.InteropServices;
using System.Windows.Interop;

namespace MacBridge.Receiver;

/// Native child window: video remains outside the WPF pixel/data-binding path.
internal sealed class VideoSurface : HwndHost
{
    internal IntPtr WindowHandle { get; private set; }
    protected override HandleRef BuildWindowCore(HandleRef parent)
    {
        WindowHandle = CreateWindowEx(0, "STATIC", "", 0x50000004, 0, 0, 1, 1,
                                      parent.Handle, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
        if (WindowHandle == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
        return new HandleRef(this, WindowHandle);
    }
    protected override void DestroyWindowCore(HandleRef window) { DestroyWindow(window.Handle); WindowHandle = IntPtr.Zero; }
    internal void ClearSurface() { if (WindowHandle != IntPtr.Zero) RedrawWindow(WindowHandle, IntPtr.Zero, IntPtr.Zero, 0x185); }
    [DllImport("user32.dll", EntryPoint = "CreateWindowExW", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern IntPtr CreateWindowEx(uint exStyle, string className, string name, uint style,
        int x, int y, int width, int height, IntPtr parent, IntPtr menu, IntPtr instance, IntPtr parameter);
    [DllImport("user32.dll")][return: MarshalAs(UnmanagedType.Bool)] private static extern bool DestroyWindow(IntPtr window);
    [DllImport("user32.dll")][return: MarshalAs(UnmanagedType.Bool)] private static extern bool RedrawWindow(IntPtr window, IntPtr rectangle, IntPtr region, uint flags);
}
