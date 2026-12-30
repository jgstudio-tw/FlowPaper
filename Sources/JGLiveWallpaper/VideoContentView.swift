import AVFoundation
import AppKit
import JGLiveWallpaperCore

/// 無縫循環播放影片。
final class VideoContentView: NSView, WallpaperContent {
    private let player = AVQueuePlayer()
    private let looper: AVPlayerLooper
    private let playerLayer: AVPlayerLayer

    init(url: URL) {
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        playerLayer = AVPlayerLayer(player: player)
        super.init(frame: .zero)
        // 預設值會讓播放中的影片阻止螢幕進入睡眠。
        player.preventsDisplaySleepDuringVideoPlayback = false
        player.isMuted = true
        playerLayer.backgroundColor = NSColor.black.cgColor
        layer = playerLayer
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("不支援 Storyboard") }

    func apply(_ settings: WallpaperSettings, playsAudio: Bool) {
        switch settings.scaling {
        case .fill: playerLayer.videoGravity = .resizeAspectFill
        case .fit: playerLayer.videoGravity = .resizeAspect
        case .stretch: playerLayer.videoGravity = .resize
        }
        player.isMuted = settings.isMuted || !playsAudio
        player.volume = Float(settings.volume)
    }

    func setPaused(_ paused: Bool) {
        if paused { player.pause() } else if player.rate == 0 { player.play() }
    }

    func tearDown() {
        player.pause()
        looper.disableLooping()
        player.removeAllItems()
    }
}
