import AVFoundation
import AppKit
import JGLiveWallpaperCore

/// 影片複製到 App 自己的資料夾：原檔移動或刪除後仍可播放，也不必反覆要求資料夾權限。
/// 在同一個 APFS 磁碟上，複製是即時且不佔額外空間的。
enum VideoLibrary {
    enum ImportError: LocalizedError {
        case unsupported, unplayable
        var errorDescription: String? {
            switch self {
            case .unsupported: return L("只支援 MP4、MOV、M4V 格式")
            case .unplayable: return L("macOS 無法播放這支影片，請轉成 H.264 或 HEVC 後再試")
            }
        }
    }

    static let folder = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("JG Studio Live Wallpaper/Videos", isDirectory: true)

    static func url(for fileName: String) -> URL {
        folder.appendingPathComponent(fileName, isDirectory: false)
    }

    static func fileNames() -> [String] {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return files.filter { !$0.hasPrefix(".") && VideoFiles.isSupported($0) }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    static func add(_ source: URL) async throws -> String {
        guard VideoFiles.isSupported(source.lastPathComponent) else { throw ImportError.unsupported }
        let asset = AVURLAsset(url: source)
        let playable = try await asset.load(.isPlayable)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        guard playable, !tracks.isEmpty else { throw ImportError.unplayable }

        return try await Task.detached(priority: .userInitiated) {
            let files = FileManager.default
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
            let existing = try files.contentsOfDirectory(atPath: folder.path)
            let name = VideoFiles.uniqueName(for: source.lastPathComponent, existing: existing)
            // 先寫到隱藏檔再改名，複製中斷時不會留下壞掉的影片。
            let partial = folder.appendingPathComponent(".\(UUID().uuidString).partial")
            do {
                try files.copyItem(at: source, to: partial)
                try files.moveItem(at: partial, to: url(for: name))
            } catch {
                try? files.removeItem(at: partial)
                throw error
            }
            return name
        }.value
    }

    static func thumbnail(for fileName: String) async -> NSImage? {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url(for: fileName)))
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 480, height: 480)
        guard let image = try? await generator.image(at: CMTime(seconds: 0, preferredTimescale: 600)).image else { return nil }
        return NSImage(cgImage: image, size: .zero)
    }
}
