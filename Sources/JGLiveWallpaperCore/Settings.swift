import Foundation

/// 一張桌布：內建場景或匯入的影片。以字串儲存，例如 "scene:aurora"、"video:beach.mp4"。
public enum WallpaperID: Hashable, Codable, Sendable {
    case scene(String)
    case video(String)

    public init?(string: String) {
        guard let colon = string.firstIndex(of: ":") else { return nil }
        let value = String(string[string.index(after: colon)...])
        guard !value.isEmpty else { return nil }
        switch string[..<colon] {
        case "scene": self = .scene(value)
        case "video": self = .video(value)
        default: return nil
        }
    }

    public var string: String {
        switch self {
        case .scene(let id): return "scene:" + id
        case .video(let file): return "video:" + file
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let id = WallpaperID(string: raw) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "未知的桌布：\(raw)")
        }
        self = id
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(string)
    }
}

public enum VideoScaling: String, Codable, CaseIterable, Sendable {
    case fill, fit, stretch
}

public struct WallpaperSettings: Codable, Equatable, Sendable {
    public var defaultWallpaper: WallpaperID = .scene("aurora")
    /// 個別螢幕的桌布，鍵為螢幕 UUID；沒有設定的螢幕使用 defaultWallpaper。
    public var perDisplay: [String: WallpaperID] = [:]
    public var scaling: VideoScaling = .fill
    public var isMuted = true
    public var volume = 0.5
    public var framesPerSecond = 30
    public var highResolutionScenes = false
    public var pauseOnBattery = true
    public var pauseInLowPowerMode = true

    public init() {}

    // 逐欄容錯：舊版設定缺欄位，或某欄損壞時，只有該欄回到預設值。
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback
        }
        let d = WallpaperSettings()
        defaultWallpaper = read(.defaultWallpaper, d.defaultWallpaper)
        perDisplay = read(.perDisplay, d.perDisplay)
        scaling = read(.scaling, d.scaling)
        isMuted = read(.isMuted, d.isMuted)
        volume = min(max(read(.volume, d.volume), 0), 1)
        framesPerSecond = read(.framesPerSecond, d.framesPerSecond) >= 60 ? 60 : 30
        highResolutionScenes = read(.highResolutionScenes, d.highResolutionScenes)
        pauseOnBattery = read(.pauseOnBattery, d.pauseOnBattery)
        pauseInLowPowerMode = read(.pauseInLowPowerMode, d.pauseInLowPowerMode)
    }

    public func wallpaper(for display: String) -> WallpaperID {
        perDisplay[display] ?? defaultWallpaper
    }

    /// display 為 nil 時套用到所有螢幕，並清除個別設定。
    public mutating func assign(_ wallpaper: WallpaperID, to display: String?) {
        if let display {
            perDisplay[display] = wallpaper
        } else {
            defaultWallpaper = wallpaper
            perDisplay = [:]
        }
    }

    /// 桌布被移除時，讓使用它的螢幕回到預設。
    public mutating func forget(_ wallpaper: WallpaperID) {
        perDisplay = perDisplay.filter { $0.value != wallpaper }
        if defaultWallpaper == wallpaper { defaultWallpaper = WallpaperSettings().defaultWallpaper }
    }
}
