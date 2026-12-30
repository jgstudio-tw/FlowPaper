using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;
using Microsoft.Win32;

namespace JGLiveWallpaper;

internal sealed class SettingsWindow : Form
{
    private readonly App app;
    private bool fitted;
    private readonly WebView2 view = new() { Dock = DockStyle.Fill };

    public SettingsWindow(App app, Icon icon)
    {
        this.app = app;
        Text = "JG Studio Live Wallpaper";
        Icon = icon;
        AutoScaleMode = AutoScaleMode.None; // 大小由 FitToScreen 依螢幕與縮放比例決定
        StartPosition = FormStartPosition.Manual;
        Location = Screen.FromPoint(Cursor.Position).WorkingArea.Location;
        // 與 settings.css 的背景色一致，載入時不會閃爍
        var usesLightTheme = Registry.GetValue(@"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme", 1) is not 0;
        BackColor = usesLightTheme ? Color.White : Color.FromArgb(0x1e, 0x1e, 0x21);
        Controls.Add(view);
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        if (!fitted) FitToScreen();
        fitted = true;
    }

    /// <summary>在滑鼠所在的螢幕中央開啟，大小約為可用範圍的八成，不小於 1100 × 760（依縮放比例放大）。</summary>
    private void FitToScreen()
    {
        var area = Screen.FromHandle(Handle).WorkingArea;
        int Length(int available, int minimum) =>
            Math.Min(available, Math.Max(available * 4 / 5, LogicalToDeviceUnits(minimum)));
        var size = new Size(Length(area.Width, 1100), Length(area.Height, 760));
        MinimumSize = new Size(Math.Min(size.Width, LogicalToDeviceUnits(760)), Math.Min(size.Height, LogicalToDeviceUnits(520)));
        Bounds = new Rectangle(area.X + (area.Width - size.Width) / 2, area.Y + (area.Height - size.Height) / 2, size.Width, size.Height);
    }

    public async Task StartAsync()
    {
        await Browser.LoadAsync(view, "settings.html", BackColor);
        view.CoreWebView2.ProcessFailed += (_, _) => BeginInvoke(Close);
        view.CoreWebView2.WebMessageReceived += OnMessage;
    }

    public void Post(JsonObject message)
    {
        if (!IsDisposed) view.Post(message);
    }

    private void OnMessage(object? sender, CoreWebView2WebMessageReceivedEventArgs e)
    {
        using var document = JsonDocument.Parse(e.WebMessageAsJson);
        var message = document.RootElement;
        string Text(string name) => message.GetProperty(name).GetString() ?? "";
        switch (Text("type"))
        {
            case "ready": app.SendState(); break;
            case "assign": app.Assign(Text("wallpaper"), Text("display")); break;
            case "set": app.SetOption(Text("key"), message.GetProperty("value")); break;
            case "togglePause": app.TogglePause(); break;
            case "remove": app.RemoveVideo(Text("file")); break;
            case "autostart": app.SetAutostart(message.GetProperty("value").GetBoolean()); break;
            case "openFolder": app.OpenVideoFolder(); break;
            case "validated": app.OnValidated(Text("token"), message.GetProperty("ok").GetBoolean()); break;
            case "import":
                // 離開網頁事件後才開對話框，避免 WebView2 重入。
                var display = Text("display");
                BeginInvoke(() => ChooseVideos(display));
                break;
            case "drop":
                var paths = e.AdditionalObjects.OfType<CoreWebView2File>().Select(file => file.Path).ToList();
                app.Import(paths, Text("display"));
                break;
        }
    }

    private void ChooseVideos(string display)
    {
        using var dialog = new OpenFileDialog
        {
            Multiselect = true,
            Title = Localization.L("匯入影片"),
            Filter = $"{Localization.L("影片")}|{string.Join(';', VideoLibrary.Extensions.Select(extension => "*" + extension))}",
        };
        if (dialog.ShowDialog(this) == DialogResult.OK) app.Import(dialog.FileNames, display);
    }
}
