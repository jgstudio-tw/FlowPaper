import AppKit
import Combine
import JGLiveWallpaperCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let model = AppModel()
    private var controller: WallpaperController?
    private var settingsWindow: SettingsWindowController?
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var iconSubscription: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        controller = WallpaperController(model: model)
        settingsWindow = SettingsWindowController(model: model)
        model.registerLoginItemIfNeeded()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        statusItem = item
        popover.behavior = .transient
        popover.delegate = self
        iconSubscription = model.$system
            .map(\.userPaused)
            .removeDuplicates()
            .sink { [weak self] paused in self?.updateIcon(paused: paused) }

        if !UserDefaults.standard.bool(forKey: "hasLaunched") {
            UserDefaults.standard.set(true, forKey: "hasLaunched")
            settingsWindow?.show()
        }
    }

    // 在 Finder 再次開啟 App 時顯示設定，選單列圖示被瀏海遮住時也能操作。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindow?.show()
        return false
    }

    private func updateIcon(paused: Bool) {
        let image = NSImage(systemSymbolName: paused ? "pause.rectangle" : "sparkles.rectangle.stack",
                            accessibilityDescription: "JG Studio Live Wallpaper")
        image?.isTemplate = true
        statusItem?.button?.image = image
    }

    @objc private func togglePanel() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let button = statusItem?.button else { return }
        model.reloadVideos()
        let panel = MenuPanel(model: model, openSettings: { [weak self] in
            self?.popover.performClose(nil)
            self?.settingsWindow?.show()
        }, quit: { NSApp.terminate(nil) })
        popover.contentViewController = NSHostingController(rootView: panel)
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    // 關閉後釋放內容，預覽才不會在背景繼續播放。
    func popoverDidClose(_ notification: Notification) {
        popover.contentViewController = nil
    }
}
