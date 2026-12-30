using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.Web.WebView2.Core;
using Microsoft.Win32;
using static JGLiveWallpaper.Localization;

namespace JGLiveWallpaper;

/// <summary>App 主體：系統匣圖示、桌布視窗、設定視窗與播放狀態。</summary>
internal sealed class App : ApplicationContext
{
    private readonly Settings settings = Settings.Load(Storage.SettingsFile);
    private readonly Icon icon = Storage.LoadIcon();
    private readonly NotifyIcon tray;
    private readonly ShellListener listener;
    private readonly System.Windows.Forms.Timer timer = new() { Interval = 1000 };
    private readonly Dictionary<string, WallpaperWindow> windows = [];
    private readonly Dictionary<string, TaskCompletionSource<bool>> validations = [];
    private SettingsWindow? settingsWindow;
    private List<Screen> screens = [];
    private HashSet<string> covered = [];
    private int failedStarts;
    private bool userPaused, sessionLocked, displayOff, importing, rebuildScheduled, exiting;

    public App(bool showSettings)
    {
        VideoLibrary.DiscardLeftovers();
        listener = new ShellListener();
        listener.TaskbarCreated += ScheduleRebuild; // 檔案總管重新啟動時，桌布視窗會一併被銷毀
        listener.DisplayStateChanged += isOff => { displayOff = isOff; Refresh(); };
        listener.ShowRequested += ShowSettings;

        tray = new NotifyIcon { Icon = icon, Text = "JG Studio Live Wallpaper", Visible = true, ContextMenuStrip = new ContextMenuStrip() };
        tray.MouseClick += (_, e) => { if (e.Button == MouseButtons.Left) ShowSettings(); };
        tray.ContextMenuStrip.Opening += (_, e) => { BuildMenu(); e.Cancel = false; };

        SystemEvents.DisplaySettingsChanged += OnDisplaySettingsChanged;
        SystemEvents.SessionSwitch += OnSessionSwitch;
        timer.Tick += (_, _) => Refresh();
        timer.Start();

        Rebuild();
        if (showSettings) ShowSettings();
    }

    // MARK: 桌布視窗

    private void OnDisplaySettingsChanged(object? sender, EventArgs e) => ScheduleRebuild();

    private void OnSessionSwitch(object? sender, SessionSwitchEventArgs e)
    {
        if (e.Reason is SessionSwitchReason.SessionLock or SessionSwitchReason.ConsoleDisconnect) sessionLocked = true;
        if (e.Reason is SessionSwitchReason.SessionUnlock or SessionSwitchReason.ConsoleConnect) sessionLocked = false;
        Refresh();
    }

    // 接上螢幕或檔案總管重啟時會連續觸發，等穩定後再重建一次。
    private async void ScheduleRebuild()
    {
        if (rebuildScheduled || exiting) return;
        rebuildScheduled = true;
        await Task.Delay(1500);
        rebuildScheduled = false;
        if (!exiting) Rebuild();
    }

    private void Rebuild()
    {
        foreach (var window in windows.Values) DisposeQuietly(window);
        windows.Clear();
        screens = [.. Screen.AllScreens.OrderByDescending(screen => screen.Primary).ThenBy(screen => screen.Bounds.X)];
        foreach (var screen in screens)
        {
            var window = new WallpaperWindow(screen.Bounds);
            window.Failed += ScheduleRebuild;
            windows[screen.DeviceName] = window;
            if (!Desktop.Attach(window.Handle, screen.Bounds))
            {
                // 開機時檔案總管可能還沒就緒，不讓桌布蓋住其他視窗，稍後重試。
                DisposeQuietly(window);
                windows.Remove(screen.DeviceName);
                ScheduleRebuild();
                continue;
            }
            window.Show(); // 已嵌入桌面，此時才顯示就不會閃過其他視窗
            Start(window.StartAsync);
        }
        Refresh();
    }

    // 檔案總管重啟時視窗已被系統銷毀，WebView2 釋放時可能丟出例外。
    private static void DisposeQuietly(WallpaperWindow window)
    {
        try
        {
            window.Dispose();
        }
        catch (Exception e) when (e is COMException or InvalidOperationException)
        {
            Log.Write(e);
        }
    }

    private async void Start(Func<Task> start)
    {
        try
        {
            await start();
            failedStarts = 0;
        }
        catch (WebView2RuntimeNotFoundException)
        {
            if (exiting) return;
            exiting = true;
            var answer = MessageBox.Show(L("JG Studio Live Wallpaper 需要 Microsoft Edge WebView2 執行階段。要現在前往下載嗎？"),
                "JG Studio Live Wallpaper", MessageBoxButtons.YesNo, MessageBoxIcon.Information);
            if (answer == DialogResult.Yes) Open("https://developer.microsoft.com/microsoft-edge/webview2/");
            ExitThread();
        }
        catch (Exception e) when (e is ObjectDisposedException or OperationCanceledException or InvalidOperationException)
        {
            Log.Write(e); // 載入途中視窗已關閉或重建
        }
        catch (COMException e)
        {
            // 瀏覽器程序已失效（例如隨檔案總管重啟而結束），換新的環境再試，連續失敗就停止。
            Log.Write(e);
            Browser.Reset();
            settingsWindow?.Close();
            if (++failedStarts <= 5) ScheduleRebuild();
        }
    }

    // MARK: 狀態

    private string? SystemPauseReason()
    {
        if (userPaused) return "已暫停";
        if (displayOff || sessionLocked) return "螢幕關閉，已暫停";
        var power = SystemInformation.PowerStatus;
        if (settings.PauseInLowPowerMode && Power.IsBatterySaverOn) return "省電模式，已暫停";
        if (settings.PauseOnBattery && power.PowerLineStatus == PowerLineStatus.Offline) return "使用電池中，已暫停";
        return null;
    }

    private void Refresh()
    {
        if (exiting) return;
        covered = Desktop.CoveredScreens(screens);
        var paused = SystemPauseReason() != null;
        foreach (var (display, window) in windows)
        {
            var wallpaper = settings.WallpaperFor(display);
            if (wallpaper.StartsWith("video:") && !File.Exists(Path.Combine(Storage.Videos, wallpaper["video:".Length..])))
            {
                wallpaper = Settings.FallbackWallpaper;
            }
            window.Update(new JsonObject
            {
                ["wallpaper"] = wallpaper,
                ["scaling"] = settings.Scaling,
                // 只由主螢幕發聲，避免多個螢幕的聲音重疊。
                ["isMuted"] = settings.IsMuted || display != screens[0].DeviceName,
                ["volume"] = settings.Volume,
                ["framesPerSecond"] = settings.FramesPerSecond,
                ["highResolutionScenes"] = settings.HighResolutionScenes,
                ["paused"] = paused || covered.Contains(display),
            });
        }
        SendState();
    }

    public void SendState()
    {
        if (settingsWindow == null) return;
        settingsWindow.Post(new JsonObject
        {
            ["type"] = "state",
            ["language"] = Language,
            ["strings"] = JsonSerializer.SerializeToNode(Strings),
            ["version"] = Storage.Version,
            ["autostart"] = Autostart.IsEnabled,
            ["importing"] = importing,
            ["userPaused"] = userPaused,
            ["pauseReason"] = SystemPauseReason(),
            ["videos"] = JsonSerializer.SerializeToNode(VideoLibrary.Files()),
            ["displays"] = new JsonArray([.. screens.Select((screen, index) => new JsonObject
            {
                ["id"] = screen.DeviceName,
                ["name"] = L("螢幕 %@", $"{index + 1}"),
                ["x"] = screen.Bounds.X,
                ["y"] = screen.Bounds.Y,
                ["width"] = screen.Bounds.Width,
                ["height"] = screen.Bounds.Height,
            })]),
            ["settings"] = settings.ToJson(),
        });
    }

    private void SaveAndRefresh()
    {
        try
        {
            settings.Save(Storage.SettingsFile);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            ShowError(e.Message);
        }
        Refresh();
    }

    // MARK: 操作

    public void Assign(string wallpaper, string display) { settings.Assign(wallpaper, display); SaveAndRefresh(); }
    public void SetOption(string key, JsonElement value) { settings.Set(key, value); SaveAndRefresh(); }
    public void TogglePause() { userPaused = !userPaused; Refresh(); }
    public void SetAutostart(bool enabled) { Autostart.Set(enabled); SendState(); }
    public void OpenVideoFolder() => Open(Storage.Videos);

    public void OnValidated(string token, bool ok)
    {
        if (validations.Remove(token, out var completion)) completion.TrySetResult(ok);
    }

    public async void Import(IReadOnlyList<string> paths, string display)
    {
        if (importing || paths.Count == 0) return;
        importing = true;
        SendState();
        var imported = new List<string>();
        var failures = new List<string>();
        foreach (var path in paths)
        {
            var name = Path.GetFileName(path);
            if (!VideoLibrary.IsSupported(path))
            {
                failures.Add(L("只支援 MP4、M4V、MOV、WebM 格式：%@", name));
                continue;
            }
            try
            {
                var partial = await VideoLibrary.CopyAsync(path);
                if (await ValidateAsync(partial))
                {
                    imported.Add(await VideoLibrary.CommitAsync(partial, name));
                }
                else
                {
                    VideoLibrary.Discard(partial);
                    failures.Add(L("無法播放這支影片，請轉成 H.264 的 MP4 後再試：%@", name));
                }
            }
            catch (Exception e) when (e is IOException or UnauthorizedAccessException)
            {
                failures.Add($"{name}: {e.Message}");
            }
        }
        importing = false;
        if (imported.Count == 1) Assign("video:" + imported[0], display);
        else Refresh();
        if (failures.Count > 0) ShowError(string.Join('\n', failures));
    }

    private async Task<bool> ValidateAsync(string file)
    {
        if (settingsWindow == null) return false;
        var token = Guid.NewGuid().ToString("N");
        var completion = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        validations[token] = completion;
        settingsWindow.Post(new JsonObject { ["type"] = "validate", ["file"] = file, ["token"] = token });
        // 設定視窗中途關閉時不會收到回覆。
        await Task.WhenAny(completion.Task, Task.Delay(TimeSpan.FromSeconds(20)));
        validations.Remove(token);
        return completion.Task.IsCompletedSuccessfully && completion.Task.Result;
    }

    public async void RemoveVideo(string file)
    {
        settings.Forget("video:" + file);
        SaveAndRefresh();
        try
        {
            await VideoLibrary.RecycleAsync(file);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or OperationCanceledException)
        {
            ShowError(L("無法移除影片：%@", e.Message));
        }
        SendState();
    }

    private void ShowError(string message) =>
        settingsWindow?.Post(new JsonObject { ["type"] = "error", ["message"] = message });

    private static void Open(string target) =>
        Process.Start(new ProcessStartInfo(target) { UseShellExecute = true })?.Dispose();

    // MARK: 視窗與系統匣

    private void ShowSettings()
    {
        if (exiting) return;
        if (settingsWindow == null)
        {
            settingsWindow = new SettingsWindow(this, icon);
            settingsWindow.FormClosed += (_, _) => settingsWindow = null;
            settingsWindow.Show();
            Start(settingsWindow.StartAsync);
        }
        if (settingsWindow.WindowState == FormWindowState.Minimized) settingsWindow.WindowState = FormWindowState.Normal;
        settingsWindow.Activate();
    }

    private void BuildMenu()
    {
        var items = tray.ContextMenuStrip!.Items;
        items.Clear();
        items.Add(new ToolStripMenuItem(L(SystemPauseReason() ?? "播放中")) { Enabled = false });
        items.Add(new ToolStripSeparator());
        items.Add(L(userPaused ? "繼續播放" : "暫停播放"), null, (_, _) => TogglePause());
        items.Add(new ToolStripMenuItem(L("靜音"), null, (_, _) => { settings.IsMuted = !settings.IsMuted; SaveAndRefresh(); }) { Checked = settings.IsMuted });
        items.Add(L("設定…"), null, (_, _) => ShowSettings());
        items.Add(new ToolStripSeparator());
        items.Add(L("結束"), null, (_, _) => ExitThread());
    }

    protected override void ExitThreadCore()
    {
        exiting = true;
        timer.Stop();
        SystemEvents.DisplaySettingsChanged -= OnDisplaySettingsChanged;
        SystemEvents.SessionSwitch -= OnSessionSwitch;
        tray.Visible = false;
        tray.Dispose();
        settingsWindow?.Dispose();
        foreach (var window in windows.Values) DisposeQuietly(window);
        listener.Dispose();
        Desktop.Repaint();
        base.ExitThreadCore();
    }
}
