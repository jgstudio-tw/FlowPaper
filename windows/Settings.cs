using System.Text.Json;
using System.Text.Json.Nodes;

namespace JGLiveWallpaper;

/// <summary>使用者設定。欄位名稱與網頁端及 Mac 版一致。</summary>
internal sealed class Settings
{
    public const string FallbackWallpaper = "scene:aurora";
    private static readonly JsonSerializerOptions Options = new(JsonSerializerDefaults.Web) { WriteIndented = true };

    public string DefaultWallpaper { get; set; } = FallbackWallpaper;
    public Dictionary<string, string> PerDisplay { get; set; } = [];
    public string Scaling { get; set; } = "fill";
    public bool IsMuted { get; set; } = true;
    public double Volume { get; set; } = 0.5;
    public int FramesPerSecond { get; set; } = 30;
    public bool HighResolutionScenes { get; set; }
    public bool PauseOnBattery { get; set; } = true;
    public bool PauseInLowPowerMode { get; set; } = true;

    public static Settings Load(string path)
    {
        try
        {
            var settings = JsonSerializer.Deserialize<Settings>(File.ReadAllText(path), Options) ?? new();
            settings.DefaultWallpaper ??= FallbackWallpaper;
            settings.PerDisplay ??= [];
            settings.Normalize();
            return settings;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or JsonException)
        {
            return new();
        }
    }

    public void Save(string path)
    {
        // 先寫暫存檔再取代，寫到一半當機也不會弄壞設定。
        var temporary = path + ".tmp";
        File.WriteAllText(temporary, JsonSerializer.Serialize(this, Options));
        File.Move(temporary, path, overwrite: true);
    }

    public JsonNode ToJson() => JsonSerializer.SerializeToNode(this, Options)!;

    /// <summary>套用設定頁送來的單一欄位；名稱或型別不符時忽略。</summary>
    public void Set(string key, JsonElement value)
    {
        switch (key, value.ValueKind)
        {
            case ("scaling", JsonValueKind.String): Scaling = value.GetString()!; break;
            case ("volume", JsonValueKind.Number): Volume = value.GetDouble(); break;
            case ("framesPerSecond", JsonValueKind.Number): FramesPerSecond = (int)value.GetDouble(); break;
            case ("isMuted", JsonValueKind.True or JsonValueKind.False): IsMuted = value.GetBoolean(); break;
            case ("highResolutionScenes", JsonValueKind.True or JsonValueKind.False): HighResolutionScenes = value.GetBoolean(); break;
            case ("pauseOnBattery", JsonValueKind.True or JsonValueKind.False): PauseOnBattery = value.GetBoolean(); break;
            case ("pauseInLowPowerMode", JsonValueKind.True or JsonValueKind.False): PauseInLowPowerMode = value.GetBoolean(); break;
        }
        Normalize();
    }

    private void Normalize()
    {
        if (Scaling is not ("fill" or "fit" or "stretch")) Scaling = "fill";
        Volume = Math.Clamp(Volume, 0, 1);
        FramesPerSecond = FramesPerSecond >= 60 ? 60 : 30;
    }

    public string WallpaperFor(string display) => PerDisplay.GetValueOrDefault(display, DefaultWallpaper);

    /// <summary>display 為空時套用到所有螢幕，並清除個別設定。</summary>
    public void Assign(string wallpaper, string display)
    {
        if (display.Length > 0)
        {
            PerDisplay[display] = wallpaper;
            return;
        }
        DefaultWallpaper = wallpaper;
        PerDisplay.Clear();
    }

    public void Forget(string wallpaper)
    {
        foreach (var display in PerDisplay.Where(pair => pair.Value == wallpaper).Select(pair => pair.Key).ToList())
        {
            PerDisplay.Remove(display);
        }
        if (DefaultWallpaper == wallpaper) DefaultWallpaper = FallbackWallpaper;
    }
}
