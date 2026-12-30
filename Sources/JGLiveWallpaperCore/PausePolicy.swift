public enum PauseReason: Equatable, Sendable {
    case user, screenOff, lowPowerMode, battery, covered
}

/// 影響所有螢幕的系統狀態。
public struct SystemState: Equatable, Sendable {
    public var userPaused = false
    public var displaysAsleep = false
    public var sessionLocked = false
    public var onBattery = false
    public var lowPowerMode = false
    public init() {}

    public func pauseReason(settings: WallpaperSettings) -> PauseReason? {
        if userPaused { return .user }
        if displaysAsleep || sessionLocked { return .screenOff }
        if lowPowerMode && settings.pauseInLowPowerMode { return .lowPowerMode }
        if onBattery && settings.pauseOnBattery { return .battery }
        return nil
    }

    /// 單一螢幕：桌面被視窗完全蓋住時也暫停。
    public func pauseReason(settings: WallpaperSettings, desktopVisible: Bool) -> PauseReason? {
        pauseReason(settings: settings) ?? (desktopVisible ? nil : .covered)
    }
}
