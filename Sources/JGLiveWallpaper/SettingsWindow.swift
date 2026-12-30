import AppKit
import JGLiveWallpaperCore
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let model: AppModel
    private var window: NSWindow?

    init(model: AppModel) { self.model = model }

    func show() {
        model.refreshLoginItem()
        model.reloadVideos()
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
            window.title = "JG Studio Live Wallpaper"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.setContentSize(Self.initialSize())
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    /// 約為螢幕可用範圍的七成，不小於 1000 × 700。
    private static func initialSize() -> NSSize {
        let area = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1440, height: 900)
        return NSSize(width: min(area.width, max(area.width * 0.7, 1000)),
                      height: min(area.height, max(area.height * 0.7, 700)))
    }

    // 在「系統設定」核准登入項目後切回來時，更新狀態。
    func windowDidBecomeKey(_ notification: Notification) {
        model.refreshLoginItem()
    }

    // 關閉後釋放整個視窗，預覽動畫才不會在背景耗電。
    func windowWillClose(_ notification: Notification) {
        window = nil
    }
}

enum Page: Hashable {
    case all, scenes, videos, playback, general
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @State private var page: Page?

    init(model: AppModel) {
        self.model = model
        _page = State(initialValue: .all)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar.frame(width: 220)
            Divider().ignoresSafeArea()
            detail.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 760, minHeight: 520)
        .alert(L("發生問題"), isPresented: hasError) {
            Button(L("好")) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(selection: $page) {
                Section(L("桌布")) {
                    Label(L("所有桌布"), systemImage: "square.grid.2x2").tag(Page.all)
                    Label(L("內建場景"), systemImage: "sparkles").tag(Page.scenes)
                    Label(L("我的影片"), systemImage: "film").tag(Page.videos)
                }
                Section(L("設定")) {
                    Label(L("播放與省電"), systemImage: "play.circle").tag(Page.playback)
                    Label(L("一般"), systemImage: "gearshape").tag(Page.general)
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            Divider()
            PlaybackStatus(model: model).padding(12)
        }
        .background(SidebarMaterial().ignoresSafeArea())
    }

    @ViewBuilder private var detail: some View {
        switch page ?? .all {
        case .all: GalleryView(model: model, title: L("所有桌布"), showsScenes: true, showsVideos: true)
        case .scenes: GalleryView(model: model, title: L("內建場景"), showsScenes: true, showsVideos: false)
        case .videos: GalleryView(model: model, title: L("我的影片"), showsScenes: false, showsVideos: true)
        case .playback: PlaybackOptionsView(model: model)
        case .general: GeneralOptionsView(model: model)
        }
    }

    private var hasError: Binding<Bool> {
        Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })
    }
}

/// 播放狀態與暫停按鈕，用於側邊欄與選單列面板。
struct PlaybackStatus: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(model.isPlaying ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            Text(model.statusText)
                .font(.callout)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            Button {
                model.system.userPaused.toggle()
            } label: {
                Image(systemName: model.system.userPaused ? "play.fill" : "pause.fill")
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.primary.opacity(0.10)))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help(model.system.userPaused ? L("繼續播放") : L("暫停播放"))
            .accessibilityLabel(model.system.userPaused ? L("繼續播放") : L("暫停播放"))
        }
    }
}

private struct SidebarMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .sidebar
        view.blendingMode = .behindWindow
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
