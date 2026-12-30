using Microsoft.Win32;

namespace JGLiveWallpaper;

/// <summary>1.2 以前的版本名為 FlowPaper；第一次執行時沿用它的設定、影片與自動啟動選擇。</summary>
internal static class LegacyVersion
{
    private const string Name = "FlowPaper";
    private const string AppKey = @"Software\FlowPaper";

    public static void MoveData(string root)
    {
        var old = Path.Combine(Path.GetDirectoryName(root)!, Name);
        if (Directory.Exists(root) || !Directory.Exists(old)) return;
        // 只搬設定與影片，其餘是可重新產生的暫存檔。
        Directory.CreateDirectory(root);
        try
        {
            var settings = Path.Combine(old, "settings.json");
            if (File.Exists(settings)) File.Copy(settings, Path.Combine(root, "settings.json"));
            var videos = Path.Combine(old, "Videos");
            if (!Directory.Exists(videos)) return;
            var target = Directory.CreateDirectory(Path.Combine(root, "Videos")).FullName;
            foreach (var video in Directory.GetFiles(videos)) File.Move(video, Path.Combine(target, Path.GetFileName(video)));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            // 舊版還在執行時影片可能被占用，留在原處
            Log.Write(e);
        }
    }

    /// <summary>移除舊版的自動啟動，避免登入時同時執行兩個版本。</summary>
    public static void MoveAutostart(string runKey, string appKey)
    {
        using var old = Registry.CurrentUser.OpenSubKey(AppKey);
        if (old is null) return;
        using var run = Registry.CurrentUser.CreateSubKey(runKey);
        var wasEnabled = run.GetValue(Name) is string;
        run.DeleteValue(Name, throwOnMissingValue: false);
        Registry.CurrentUser.DeleteSubKeyTree(AppKey, throwOnMissingSubKey: false);
        // 使用者關閉過自動啟動時，新版不再自動開啟。
        if (wasEnabled) return;
        using var app = Registry.CurrentUser.CreateSubKey(appKey);
        app.SetValue("Launched", 1);
    }
}
