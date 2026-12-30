using System.Text.Json.Nodes;
using Microsoft.Web.WebView2.WinForms;

namespace JGLiveWallpaper;

/// <summary>單一螢幕的桌布視窗，位於桌面圖示後方。</summary>
internal sealed class WallpaperWindow : Form
{
    private readonly WebView2 view = new() { Dock = DockStyle.Fill };
    private JsonObject? state;
    private bool isReady;

    /// <summary>瀏覽器程序意外結束，需要重建這個視窗。</summary>
    public event Action? Failed;

    public WallpaperWindow(Rectangle bounds)
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        AutoScaleMode = AutoScaleMode.None;
        BackColor = Color.Black;
        Bounds = bounds;
        Controls.Add(view);
    }

    protected override bool ShowWithoutActivation => true;

    public async Task StartAsync()
    {
        await Browser.LoadAsync(view, "wallpaper.html", Color.Black);
        view.CoreWebView2.ProcessFailed += (_, _) => Failed?.Invoke();
        view.CoreWebView2.WebMessageReceived += (_, _) =>
        {
            isReady = true;
            if (state != null) view.Post(state);
        };
    }

    public void Update(JsonObject next)
    {
        if (JsonNode.DeepEquals(state, next)) return;
        state = next;
        if (isReady) view.Post(next);
    }
}
