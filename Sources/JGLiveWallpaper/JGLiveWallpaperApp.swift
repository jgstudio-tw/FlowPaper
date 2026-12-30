import AppKit

@main
enum Main {
    // NSApplication.delegate 是弱參考，由這裡持有。
    @MainActor private static var delegate: AppDelegate?

    @MainActor static func main() {
        let app = NSApplication.shared
        LegacyVersion.migrate()
        let appDelegate = AppDelegate()
        delegate = appDelegate
        app.delegate = appDelegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
