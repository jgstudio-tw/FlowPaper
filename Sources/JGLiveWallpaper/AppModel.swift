import AppKit
import Combine
import JGLiveWallpaperCore
import ServiceManagement
import UniformTypeIdentifiers

struct DisplayInfo: Identifiable, Equatable {
    let id: String
    let name: String
    let frame: CGRect
}

/// App 的唯一狀態來源：設定、影片庫、螢幕清單與系統狀態。
@MainActor
final class AppModel: ObservableObject {
    @Published var settings: WallpaperSettings {
        didSet { if settings != oldValue { save() } }
    }
    @Published var system = SystemState()
    @Published var displays: [DisplayInfo] = []
    @Published private(set) var videos: [String] = []
    @Published private(set) var isImporting = false
    @Published var errorMessage: String?
    @Published private(set) var loginStatus = SMAppService.mainApp.status
    /// 設定視窗正在編輯的螢幕，空字串代表所有螢幕。
    @Published var target = ""

    private static let settingsKey = "settings"
    private static let loginKey = "launchAtLogin"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.settingsKey),
           let saved = try? JSONDecoder().decode(WallpaperSettings.self, from: data) {
            settings = saved
        } else {
            settings = WallpaperSettings()
        }
        reloadVideos()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        UserDefaults.standard.set(data, forKey: Self.settingsKey)
    }

    var allWallpapers: [WallpaperID] {
        WallpaperScene.all.map { WallpaperID.scene($0.id) } + videos.map { WallpaperID.video($0) }
    }

    func name(of wallpaper: WallpaperID) -> String {
        switch wallpaper {
        case .scene(let id): return WallpaperScene.named(id).map { L($0.name) } ?? id
        case .video(let file): return (file as NSString).deletingPathExtension
        }
    }

    /// 已選的螢幕；選「所有螢幕」或該螢幕已拔除時為 nil。
    var targetDisplay: String? {
        displays.contains { $0.id == target } ? target : nil
    }

    var primaryWallpaper: WallpaperID {
        settings.wallpaper(for: displays.first?.id ?? "")
    }

    var targetWallpaper: WallpaperID {
        targetDisplay.map { settings.wallpaper(for: $0) } ?? primaryWallpaper
    }

    func isSelected(_ wallpaper: WallpaperID) -> Bool {
        if let targetDisplay { return settings.wallpaper(for: targetDisplay) == wallpaper }
        return displays.contains { settings.wallpaper(for: $0.id) == wallpaper }
    }

    func isUsedEverywhere(_ wallpaper: WallpaperID) -> Bool {
        displays.allSatisfy { settings.wallpaper(for: $0.id) == wallpaper }
    }

    var isPlaying: Bool { system.pauseReason(settings: settings) == nil }

    var statusText: String {
        switch system.pauseReason(settings: settings) {
        case nil: return L("播放中")
        case .user?: return L("已暫停")
        case .screenOff?: return L("螢幕關閉，已暫停")
        case .lowPowerMode?: return L("低耗電模式，已暫停")
        case .battery?: return L("使用電池中，已暫停")
        case .covered?: return L("桌面被遮住，已暫停")
        }
    }

    // MARK: 影片庫

    func reloadVideos() {
        videos = VideoLibrary.fileNames()
    }

    func chooseVideosToImport() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = VideoFiles.extensions.compactMap { UTType(filenameExtension: $0) }
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.prompt = L("匯入")
        guard panel.runModal() == .OK else { return }
        importVideos(panel.urls)
    }

    /// 複製影片到影片庫；只匯入一支時直接套用到 display（nil 為所有螢幕）。
    func importVideos(_ urls: [URL], applyTo display: String? = nil) {
        guard !urls.isEmpty, !isImporting else { return }
        isImporting = true
        Task {
            var imported: [String] = []
            var failures: [String] = []
            for url in urls {
                do {
                    imported.append(try await VideoLibrary.add(url))
                } catch {
                    failures.append("\(url.lastPathComponent): \(error.localizedDescription)")
                }
            }
            reloadVideos()
            if imported.count == 1 { settings.assign(.video(imported[0]), to: display) }
            if !failures.isEmpty { errorMessage = failures.joined(separator: "\n") }
            isImporting = false
        }
    }

    func removeVideo(_ file: String) {
        do {
            try FileManager.default.trashItem(at: VideoLibrary.url(for: file), resultingItemURL: nil)
            settings.forget(.video(file))
        } catch {
            errorMessage = L("無法移除影片：%@", error.localizedDescription)
        }
        reloadVideos()
    }

    func revealVideoFolder() {
        try? FileManager.default.createDirectory(at: VideoLibrary.folder, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([VideoLibrary.folder])
    }

    // MARK: 登入時啟動

    /// 登入項目會記住 App 的位置，因此只在 App 位於「應用程式」資料夾時自動註冊。
    var isInstalled: Bool {
        let folders = FileManager.default.urls(for: .applicationDirectory, in: [.localDomainMask, .userDomainMask])
        return folders.contains { Bundle.main.bundlePath.hasPrefix($0.path + "/") }
    }

    /// 預設開機啟動。使用者在 App 內關閉過就不再註冊；
    /// 在「系統設定」關閉時狀態為 requiresApproval，也不會覆寫。
    func registerLoginItemIfNeeded() {
        refreshLoginItem()
        let isWanted = UserDefaults.standard.object(forKey: Self.loginKey) as? Bool ?? true
        guard isWanted, isInstalled, loginStatus == .notRegistered || loginStatus == .notFound else { return }
        do {
            try SMAppService.mainApp.register()
        } catch {
            NSLog("JGLiveWallpaper：無法註冊登入項目：%@", error.localizedDescription)
        }
        refreshLoginItem()
    }

    func setLaunchesAtLogin(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: Self.loginKey)
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // 等待使用者核准時 register 也會拋出錯誤，畫面上另有說明。
            if SMAppService.mainApp.status != .requiresApproval {
                errorMessage = L("無法變更開機啟動：%@", error.localizedDescription)
            }
        }
        refreshLoginItem()
        if enabled && loginStatus == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    // 使用者可能在「系統設定」改過，因此每次顯示設定時重新讀取。
    func refreshLoginItem() {
        let status = SMAppService.mainApp.status
        if loginStatus != status { loginStatus = status }
    }
}
