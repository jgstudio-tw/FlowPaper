using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace JGLiveWallpaper;

internal sealed class SettingsWindow : Form
{
    private readonly App app;
    private readonly WebView2 view = new() { Dock = DockStyle.Fill };

    public SettingsWindow(App app, Icon icon)
    {
        this.app = app;
        Text = "JG Studio Live Wallpaper";
        Icon = icon;
        AutoScaleMode = AutoScaleMode.Dpi;
        AutoScaleDimensions = new SizeF(96, 96);
        ClientSize = new Size(1000, 700);
        MinimumSize = new Size(760, 520);
        StartPosition = FormStartPosition.CenterScreen;
        Controls.Add(view);
    }

    public async Task StartAsync()
    {
        await Browser.LoadAsync(view, "settings.html");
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
