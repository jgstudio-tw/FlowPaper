using Microsoft.VisualBasic.FileIO;

namespace JGLiveWallpaper;

/// <summary>影片會複製到 App 自己的資料夾，原檔移動或刪除後仍可播放。</summary>
internal static class VideoLibrary
{
    public static readonly string[] Extensions = [".mp4", ".m4v", ".mov", ".webm"];
    private const string PartialPrefix = ".importing-";

    public static bool IsSupported(string path) => Extensions.Contains(Path.GetExtension(path).ToLowerInvariant());

    public static List<string> Files() =>
        [.. new DirectoryInfo(Storage.Videos).EnumerateFiles()
            .Select(file => file.Name)
            .Where(name => IsSupported(name) && !name.StartsWith(PartialPrefix))
            .Order(StringComparer.CurrentCultureIgnoreCase)];

    /// <summary>複製成暫存檔，確認可播放後再以 Commit 改名。</summary>
    public static async Task<string> CopyAsync(string source)
    {
        var name = PartialPrefix + Guid.NewGuid().ToString("N") + Path.GetExtension(source).ToLowerInvariant();
        var target = Path.Combine(Storage.Videos, name);
        try
        {
            await Task.Run(() => File.Copy(source, target));
        }
        catch
        {
            Discard(name);
            throw;
        }
        return name;
    }

    public static async Task<string> CommitAsync(string partial, string originalName)
    {
        var stem = Path.GetFileNameWithoutExtension(originalName);
        var extension = Path.GetExtension(originalName);
        var name = originalName;
        for (var n = 2; File.Exists(Path.Combine(Storage.Videos, name)); n++) name = $"{stem} {n}{extension}";
        await RetryAsync(() => File.Move(Path.Combine(Storage.Videos, partial), Path.Combine(Storage.Videos, name)));
        return name;
    }

    public static void Discard(string partial)
    {
        try { File.Delete(Path.Combine(Storage.Videos, partial)); }
        catch (IOException) { /* 下次啟動時清除 */ }
        catch (UnauthorizedAccessException) { }
    }

    public static void DiscardLeftovers()
    {
        foreach (var file in Directory.EnumerateFiles(Storage.Videos, PartialPrefix + "*")) Discard(Path.GetFileName(file));
    }

    public static Task RecycleAsync(string file)
    {
        // 只接受檔名，避免路徑跳出影片資料夾。
        var path = Path.Combine(Storage.Videos, Path.GetFileName(file));
        return RetryAsync(() => FileSystem.DeleteFile(path, UIOption.OnlyErrorDialogs, RecycleOption.SendToRecycleBin));
    }

    // 瀏覽器放開檔案需要一點時間。
    private static async Task RetryAsync(Action action)
    {
        for (var attempt = 1; ; attempt++)
        {
            try
            {
                action();
                return;
            }
            catch (IOException) when (attempt < 10)
            {
                await Task.Delay(200);
            }
        }
    }
}
