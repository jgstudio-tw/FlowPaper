using System.Globalization;
using System.Reflection;
using System.Text.Json;
using Microsoft.Win32;

namespace JGLiveWallpaper;

/// <summary>App 使用的資料夾與內嵌資源。</summary>
internal static class Storage
{
    public static readonly string Version = Application.ProductVersion;
    private static readonly string Root = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "JG Studio Live Wallpaper");
    public static readonly string Videos = Path.Combine(Root, "Videos");
    public static readonly string Browser = Path.Combine(Root, "WebView2");
    public static readonly string Web = Path.Combine(Root, "Web");
    public static readonly string LogFile = Path.Combine(Root, "error.log");
    public static readonly string SettingsFile = Path.Combine(Root, "settings.json");

    /// <summary>建立資料夾，並把內嵌的網頁檔案寫到磁碟供 WebView2 讀取。</summary>
    public static void Prepare()
    {
        LegacyVersion.MoveData(Root);
        Directory.CreateDirectory(Videos);
        Directory.CreateDirectory(Web);
        var assembly = Assembly.GetExecutingAssembly();
        foreach (var name in assembly.GetManifestResourceNames().Where(name => name.StartsWith("web/")))
        {
            using var source = assembly.GetManifestResourceStream(name)!;
            using var target = File.Create(Path.Combine(Web, name["web/".Length..]));
            source.CopyTo(target);
        }
    }

    public static Icon LoadIcon()
    {
        using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("AppIcon.ico")!;
        return new Icon(stream);
    }
}

/// <summary>錯誤紀錄，存放在 %LocalAppData%\JG Studio Live Wallpaper\error.log。</summary>
internal static class Log
{
    private const long MaximumSize = 1_000_000;

    public static void Write(Exception exception)
    {
        try
        {
            var file = new FileInfo(Storage.LogFile);
            if (file.Exists && file.Length > MaximumSize) file.Delete();
            File.AppendAllText(Storage.LogFile, $"{DateTime.Now:O} {Storage.Version}\n{exception}\n\n");
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            // 紀錄失敗不影響 App
        }
    }
}

/// <summary>介面文字，鍵為繁體中文原文。</summary>
internal static class Localization
{
    public static readonly string Language = Choose(CultureInfo.CurrentUICulture);
    public static readonly Dictionary<string, string> Strings = Load();

    public static string L(string key, string argument = "") =>
        Strings.GetValueOrDefault(key, key).Replace("%@", argument);

    private static string Choose(CultureInfo culture)
    {
        if (culture.TwoLetterISOLanguageName == "zh")
        {
            return culture.Name.Contains("Hant") || culture.Name is "zh-TW" or "zh-HK" or "zh-MO" ? "zh-Hant" : "zh-Hans";
        }
        return culture.TwoLetterISOLanguageName is "ja" or "ko" or "es" or "fr" or "de" ? culture.TwoLetterISOLanguageName : "en";
    }

    private static Dictionary<string, string> Load()
    {
        using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("web/i18n.json")!;
        return JsonSerializer.Deserialize<Dictionary<string, Dictionary<string, string>>>(stream)![Language];
    }
}

/// <summary>登入 Windows 時自動啟動（目前使用者的 Run 機碼，不需要系統管理員權限）。</summary>
internal static class Autostart
{
    private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
    private const string AppKey = @"Software\JGLiveWallpaper";
    private static string Command => $"\"{Environment.ProcessPath}\" --background";

    public static bool IsEnabled
    {
        get
        {
            using var key = Registry.CurrentUser.OpenSubKey(RunKey);
            return key?.GetValue("JGLiveWallpaper") is string;
        }
    }

    public static void Set(bool enabled)
    {
        using var key = Registry.CurrentUser.CreateSubKey(RunKey);
        if (enabled) key.SetValue("JGLiveWallpaper", Command);
        else key.DeleteValue("JGLiveWallpaper", throwOnMissingValue: false);
    }

    /// <summary>第一次執行時預設開啟；之後尊重使用者的選擇，只在執行檔搬家後更新路徑。</summary>
    /// <returns>是否為第一次執行。</returns>
    public static bool Initialize()
    {
        LegacyVersion.MoveAutostart(RunKey, AppKey);
        using var app = Registry.CurrentUser.CreateSubKey(AppKey);
        var isFirstLaunch = app.GetValue("Launched") is null;
        if (isFirstLaunch) app.SetValue("Launched", 1);
        if (isFirstLaunch || IsEnabled) Set(true);
        return isFirstLaunch;
    }
}
