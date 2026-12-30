using static JGLiveWallpaper.Native;

namespace JGLiveWallpaper;

/// <summary>把視窗嵌到桌面圖示後方，並判斷桌面是否被遮住。</summary>
internal static class Desktop
{
    private static readonly HashSet<string> ShellClasses = ["Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd"];

    /// <returns>檔案總管尚未就緒時為 false，稍後可再試。</returns>
    public static bool Attach(IntPtr window, Rectangle bounds)
    {
        var progman = FindWindowW("Progman", null);
        if (progman == IntPtr.Zero) return false;
        // 未公開但行之有年的訊息：要求檔案總管在圖示後方建立 WorkerW 視窗。
        SendMessageTimeoutW(progman, 0x052C, 0xD, 0x1, 0, 1000, out _);

        var icons = FindWindowExW(progman, IntPtr.Zero, "SHELLDLL_DefView", null);
        // Windows 11 24H2 起，圖示與桌布都是 Progman 的子視窗，改以 Z 順序夾在兩者之間。
        var isLayeredDesktop = icons != IntPtr.Zero
            && (GetWindowLongPtrW(progman, GWL_EXSTYLE) & WS_EX_NOREDIRECTIONBITMAP) != 0;
        var parent = isLayeredDesktop ? progman : FindWorker();
        if (parent == IntPtr.Zero)
        {
            if (icons == IntPtr.Zero) return false;
            parent = progman;
        }

        var style = (long)GetWindowLongPtrW(window, GWL_STYLE);
        SetWindowLongPtrW(window, GWL_STYLE, (nint)((style & ~WS_POPUP) | WS_CHILD));
        var extended = (long)GetWindowLongPtrW(window, GWL_EXSTYLE) | WS_EX_NOACTIVATE;
        if (isLayeredDesktop) extended |= WS_EX_LAYERED;
        SetWindowLongPtrW(window, GWL_EXSTYLE, (nint)extended);
        if (isLayeredDesktop) SetLayeredWindowAttributes(window, 0, 255, 0x2);
        SetParent(window, parent);
        if (GetParent(window) != parent) return false;

        var origin = bounds.Location;
        _ = MapWindowPoints(IntPtr.Zero, parent, ref origin, 1);
        var after = parent == progman ? icons : IntPtr.Zero;
        SetWindowPos(window, after, origin.X, origin.Y, bounds.Width, bounds.Height, SWP_NOACTIVATE);
        if (isLayeredDesktop)
        {
            var worker = FindWindowExW(progman, IntPtr.Zero, "WorkerW", null);
            if (worker != IntPtr.Zero) SetWindowPos(worker, 1, 0, 0, 0, 0, SWP_NOSIZE | SWP_NOMOVE | SWP_NOACTIVATE);
        }
        return true;
    }

    private static IntPtr FindWorker()
    {
        var worker = IntPtr.Zero;
        EnumWindows((window, _) =>
        {
            if (FindWindowExW(window, IntPtr.Zero, "SHELLDLL_DefView", null) == IntPtr.Zero) return true;
            worker = FindWindowExW(IntPtr.Zero, window, "WorkerW", null);
            return worker == IntPtr.Zero;
        }, IntPtr.Zero);
        return worker;
    }

    /// <summary>移除桌布視窗後，讓系統重畫原本的桌布。</summary>
    public static void Repaint()
    {
        const uint invalidateEraseAllChildren = 0x1 | 0x4 | 0x80;
        RedrawWindow(IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, invalidateEraseAllChildren);
    }

    /// <summary>找出工作區被單一視窗完全蓋住的螢幕。</summary>
    public static HashSet<string> CoveredScreens(IReadOnlyList<Screen> screens)
    {
        var covered = new HashSet<string>();
        EnumWindows((window, _) =>
        {
            if (!IsWindowVisible(window) || IsIconic(window)) return true;
            // 其他 App 的透明覆蓋層、工具視窗不算遮住桌面。
            var extended = (long)GetWindowLongPtrW(window, GWL_EXSTYLE);
            if ((extended & (WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE)) != 0) return true;
            const int cloaked = 14;
            if (DwmGetWindowAttribute(window, cloaked, out var value, sizeof(int)) == 0 && value != 0) return true;
            if (!GetWindowRect(window, out var rect)) return true;
            foreach (var screen in screens)
            {
                if (rect.Contains(screen.WorkingArea) && !ShellClasses.Contains(ClassName(window))) covered.Add(screen.DeviceName);
            }
            return covered.Count < screens.Count;
        }, IntPtr.Zero);
        return covered;
    }
}
