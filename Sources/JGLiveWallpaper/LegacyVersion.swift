import AppKit

/// 1.2 以前的版本名為 FlowPaper；第一次執行時沿用它的設定與影片。
enum LegacyVersion {
    private static let bundleID = "app.flowpaper.FlowPaper"

    @MainActor static func migrate() {
        // 兩個版本同時執行會疊出兩層桌布。
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).forEach { $0.terminate() }

        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "hasLaunched"), let old = defaults.persistentDomain(forName: bundleID) else { return }
        for key in ["settings", "launchAtLogin"] {
            if let value = old[key] { defaults.set(value, forKey: key) }
        }

        let files = FileManager.default
        let oldVideos = VideoLibrary.folder.deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FlowPaper/Videos", isDirectory: true)
        guard files.fileExists(atPath: oldVideos.path), !files.fileExists(atPath: VideoLibrary.folder.path) else { return }
        do {
            try files.createDirectory(at: VideoLibrary.folder.deletingLastPathComponent(), withIntermediateDirectories: true)
            try files.moveItem(at: oldVideos, to: VideoLibrary.folder)
        } catch {
            NSLog("JGLiveWallpaper：無法轉移舊版影片：%@", error.localizedDescription)
        }
    }
}
