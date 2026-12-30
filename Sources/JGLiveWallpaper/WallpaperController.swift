import AppKit
import ColorSync
import Combine
import JGLiveWallpaperCore

/// 可放在桌面上的動態內容（影片或場景）。
@MainActor
protocol WallpaperContent: NSView {
    func apply(_ settings: WallpaperSettings, playsAudio: Bool)
    func setPaused(_ paused: Bool)
    func tearDown()
}

/// 位於系統桌布之上、桌面圖示之下的視窗；不接收滑鼠事件。
final class DesktopWindow: NSWindow {
    init(frame: NSRect) {
        super.init(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        hasShadow = false
        animationBehavior = .none
        backgroundColor = .black
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    // 不讓系統把視窗擠到選單列下方。
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// 為每個螢幕維持一個桌面視窗，並依設定與系統狀態更新內容。
@MainActor
final class WallpaperController {
    private final class Surface {
        let window: DesktopWindow
        var wallpaper: WallpaperID?
        var content: WallpaperContent?
        init(window: DesktopWindow) { self.window = window }
    }

    private let model: AppModel
    private let monitor: SystemMonitor
    private var surfaces: [String: Surface] = [:]
    private var subscriptions: Set<AnyCancellable> = []

    init(model: AppModel) {
        self.model = model
        monitor = SystemMonitor(model: model)

        let center = NotificationCenter.default
        center.publisher(for: NSApplication.didChangeScreenParametersNotification)
            // 接上螢幕時會連續發出多次通知，等穩定後再處理。
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.updateScreens() } }
            .store(in: &subscriptions)
        center.publisher(for: NSWindow.didChangeOcclusionStateNotification)
            .filter { $0.object is DesktopWindow }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.updatePlayback() } }
            .store(in: &subscriptions)
        // @Published 在值改變前發出，因此延到下一輪 run loop 再讀取 model。
        model.$settings.map { _ in }.merge(with: model.$system.map { _ in })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.updateContents() } }
            .store(in: &subscriptions)

        updateScreens()
    }

    private func updateScreens() {
        var displays: [DisplayInfo] = []
        for screen in NSScreen.screens {
            guard let id = Self.identifier(of: screen), !displays.contains(where: { $0.id == id }) else { continue }
            displays.append(DisplayInfo(id: id, name: screen.localizedName, frame: screen.frame))
            if let window = surfaces[id]?.window {
                window.setFrame(screen.frame, display: true)
            } else {
                let window = DesktopWindow(frame: screen.frame)
                surfaces[id] = Surface(window: window)
                window.orderFrontRegardless()
            }
        }
        for id in surfaces.keys where !displays.contains(where: { $0.id == id }) {
            guard let surface = surfaces.removeValue(forKey: id) else { continue }
            surface.content?.tearDown()
            surface.window.close()
        }
        if let m = displays.first { displays.append(DisplayInfo(id: "fake", name: "Side Display", frame: CGRect(x: m.frame.maxX, y: 200, width: 1200, height: 1920))) }
        if model.displays != displays { model.displays = displays }
        updateContents()
    }

    private func updateContents() {
        for (id, surface) in surfaces {
            let wallpaper = model.settings.wallpaper(for: id)
            if surface.wallpaper != wallpaper {
                surface.content?.tearDown()
                let content = Self.makeContent(for: wallpaper)
                surface.content = content
                surface.wallpaper = wallpaper
                surface.window.contentView = content
            }
            // 只由主螢幕發聲，避免多個螢幕的聲音重疊。
            surface.content?.apply(model.settings, playsAudio: id == model.displays.first?.id)
        }
        updatePlayback()
    }

    private func updatePlayback() {
        for surface in surfaces.values {
            let visible = surface.window.occlusionState.contains(.visible)
            let reason = model.system.pauseReason(settings: model.settings, desktopVisible: visible)
            surface.content?.setPaused(reason != nil)
        }
    }

    private static func makeContent(for wallpaper: WallpaperID) -> WallpaperContent {
        switch wallpaper {
        case .video(let file):
            let url = VideoLibrary.url(for: file)
            if FileManager.default.fileExists(atPath: url.path) { return VideoContentView(url: url) }
            return SceneContentView(scene: WallpaperScene.all[0])
        case .scene(let id):
            return SceneContentView(scene: WallpaperScene.named(id) ?? WallpaperScene.all[0])
        }
    }

    /// 螢幕 UUID 在重新開機或重新接線後保持不變，顯示器編號則不會。
    private static func identifier(of screen: NSScreen) -> String? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        guard let number = screen.deviceDescription[key] as? NSNumber else { return nil }
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue(),
              let string = CFUUIDCreateString(nil, uuid) else { return "display-\(number)" }
        return string as String
    }
}
