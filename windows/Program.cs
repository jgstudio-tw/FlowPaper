using System.Runtime.InteropServices;

namespace JGLiveWallpaper;

internal static class Program
{
    [DllImport("user32.dll")] private static extern bool PostMessageW(IntPtr window, uint message, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] private static extern bool AllowSetForegroundWindow(int processId);

    [STAThread]
    private static void Main(string[] arguments)
    {
        using var mutex = new Mutex(true, @"Local\JGLiveWallpaper.SingleInstance", out var isFirst);
        if (!isFirst)
        {
            // 已在執行：請它顯示設定視窗後結束。
            const int anyProcess = -1, broadcast = 0xFFFF;
            AllowSetForegroundWindow(anyProcess);
            PostMessageW(broadcast, ShellListener.ShowMessage, 0, 0);
            return;
        }

        ApplicationConfiguration.Initialize();
        // 背景執行的 App 不該跳出技術性的錯誤視窗，改為記錄下來。
        Application.ThreadException += (_, e) => Log.Write(e.Exception);
        Storage.Prepare();
        var isFirstLaunch = Autostart.Initialize();
        // 手動開啟時顯示設定，登入時自動啟動則安靜地在背景執行。
        Application.Run(new App(showSettings: isFirstLaunch || !arguments.Contains("--background")));
    }
}
