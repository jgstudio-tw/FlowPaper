using System.Runtime.InteropServices;
using System.Text.Json.Nodes;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace JGLiveWallpaper;

/// <summary>建立共用同一個瀏覽器程序的 WebView2。</summary>
internal static class Browser
{
    private const string AppHost = "app.jgstudio.example";
    private static Task<CoreWebView2Environment>? environment;

    public static async Task LoadAsync(WebView2 view, string page, Color background)
    {
        environment ??= CoreWebView2Environment.CreateAsync(null, Storage.Browser, new CoreWebView2EnvironmentOptions
        {
            // 桌布永遠在其他視窗後方，不能讓瀏覽器自行判定被遮住而停止繪製；暫停由 App 控制。
            AdditionalBrowserArguments = "--autoplay-policy=no-user-gesture-required --disable-features=CalculateNativeWinOcclusion",
        });
        view.DefaultBackgroundColor = background; // 頁面載入前顯示的底色
        await view.EnsureCoreWebView2Async(await environment);

        var core = view.CoreWebView2;
        core.SetVirtualHostNameToFolderMapping(AppHost, Storage.Web, CoreWebView2HostResourceAccessKind.DenyCors);
        core.SetVirtualHostNameToFolderMapping("videos.jgstudio.example", Storage.Videos, CoreWebView2HostResourceAccessKind.DenyCors);
        core.Settings.AreDefaultContextMenusEnabled = false;
        core.Settings.AreBrowserAcceleratorKeysEnabled = false;
        core.Settings.AreDevToolsEnabled = false;
        core.Settings.IsStatusBarEnabled = false;
        core.Settings.IsZoomControlEnabled = false;
        // 只顯示 App 自己的頁面。
        core.NavigationStarting += (_, e) => e.Cancel = !e.Uri.StartsWith($"https://{AppHost}/");
        core.NewWindowRequested += (_, e) => e.Handled = true;
        core.Navigate($"https://{AppHost}/{page}");
    }

    /// <summary>瀏覽器程序結束後，舊的環境不能再用，下次載入時重新建立。</summary>
    public static void Reset() => environment = null;

    public static void Post(this WebView2 view, JsonObject message)
    {
        try
        {
            view.CoreWebView2?.PostWebMessageAsJson(message.ToJsonString());
        }
        catch (Exception e) when (e is InvalidOperationException or COMException)
        {
            // 視窗剛被銷毀（例如檔案總管重啟），重建後會再送出一次狀態
            Log.Write(e);
        }
    }
}
