import AppKit
import IOKit.ps

/// 監看電源、睡眠與鎖定狀態，並寫入 model.system。與 App 同生命週期。
@MainActor
final class SystemMonitor {
    private let model: AppModel
    private var observers: [NSObjectProtocol] = []

    init(model: AppModel) {
        self.model = model

        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.system.displaysAsleep = true }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { $0.system.displaysAsleep = false }
        observe(workspace, NSWorkspace.sessionDidResignActiveNotification) { $0.system.sessionLocked = true }
        observe(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { $0.system.sessionLocked = false }

        let distributed = DistributedNotificationCenter.default()
        observe(distributed, Notification.Name("com.apple.screenIsLocked")) { $0.system.sessionLocked = true }
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked")) { $0.system.sessionLocked = false }

        observe(NotificationCenter.default, .NSProcessInfoPowerStateDidChange) {
            $0.system.lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        model.system.lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled

        refreshPowerSource()
        let context = Unmanaged.passUnretained(self).toOpaque()
        let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<SystemMonitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.refreshPowerSource() }
        }, context)
        if let source = source?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name,
                         _ update: @escaping @MainActor (AppModel) -> Void) {
        let model = self.model
        observers.append(center.addObserver(forName: name, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { update(model) }
        })
    }

    private func refreshPowerSource() {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(snapshot)?.takeUnretainedValue() else { return }
        let onBattery = (type as String) == "Battery Power"
        if model.system.onBattery != onBattery { model.system.onBattery = onBattery }
    }
}
