import AppKit
import JGLiveWallpaperCore
import SwiftUI

/// 桌布預覽。不播放時顯示靜止畫面，只有需要動態的地方才耗用 GPU。
struct WallpaperPreview: View {
    let wallpaper: WallpaperID
    let isPlaying: Bool

    var body: some View {
        content
            .id(wallpaper)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        switch wallpaper {
        case .scene(let id):
            ScenePreview(scene: WallpaperScene.named(id) ?? WallpaperScene.all[0], isPlaying: isPlaying)
        case .video(let file):
            ZStack {
                VideoThumbnail(file: file)
                if isPlaying { VideoPreview(file: file) }
            }
        }
    }
}

private struct ScenePreview: NSViewRepresentable {
    let scene: WallpaperScene
    let isPlaying: Bool

    func makeNSView(context: Context) -> SceneContentView {
        let view = SceneContentView(scene: scene)
        view.configure(framesPerSecond: 30, maxWidth: 1280)
        view.setPaused(!isPlaying)
        return view
    }

    func updateNSView(_ view: SceneContentView, context: Context) {
        view.setPaused(!isPlaying)
    }

    static func dismantleNSView(_ view: SceneContentView, coordinator: ()) {
        view.tearDown()
    }
}

private struct VideoPreview: NSViewRepresentable {
    let file: String

    func makeNSView(context: Context) -> VideoContentView {
        let view = VideoContentView(url: VideoLibrary.url(for: file))
        view.apply(WallpaperSettings(), playsAudio: false)
        view.setPaused(false)
        return view
    }

    func updateNSView(_ view: VideoContentView, context: Context) {}

    static func dismantleNSView(_ view: VideoContentView, coordinator: ()) {
        view.tearDown()
    }
}

private struct VideoThumbnail: View {
    let file: String
    @State private var image: NSImage?

    init(file: String) { self.file = file }

    var body: some View {
        // 以 Color 決定大小，圖片才不會依自己的比例撐開版面。
        Color.black.overlay {
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "film").font(.title).foregroundColor(.gray)
            }
        }
        .clipped()
        .task(id: file) { image = await VideoLibrary.thumbnail(for: file) }
    }
}

/// 圖庫與選單列共用的桌布卡片。滑鼠移上去時才播放預覽。
struct WallpaperCard: View {
    let wallpaper: WallpaperID
    let name: String
    let isSelected: Bool
    let isCompact: Bool
    let action: () -> Void

    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(wallpaper: WallpaperID, name: String, isSelected: Bool, isCompact: Bool = false,
         action: @escaping () -> Void) {
        self.wallpaper = wallpaper
        self.name = name
        self.isSelected = isSelected
        self.isCompact = isCompact
        self.action = action
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: isCompact ? 8 : 12, style: .continuous)
        Button(action: action) {
            Color.black
                .aspectRatio(16.0 / 10.0, contentMode: .fit)
                .overlay { WallpaperPreview(wallpaper: wallpaper, isPlaying: isHovered && !reduceMotion) }
                .overlay(alignment: .bottomLeading) { if !isCompact { caption } }
                .overlay(alignment: .topTrailing) { if isSelected { checkmark } }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(isHovered ? 0.35 : 0.12),
                                       lineWidth: isSelected ? 3 : 1)
                }
                .shadow(color: .black.opacity(isHovered ? 0.28 : 0.10), radius: isHovered ? 10 : 3, y: isHovered ? 5 : 1)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .scaleEffect(isHovered && !reduceMotion ? 1.02 : 1)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { isHovered = $0 }
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var caption: some View {
        Text(name)
            .font(.headline)
            .foregroundColor(.white)
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, 12)
            .padding(.top, 24)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .top, endPoint: .bottom))
    }

    private var checkmark: some View {
        Image(systemName: "checkmark.circle.fill")
            .symbolRenderingMode(.palette)
            .foregroundStyle(Color.white, Color.accentColor)
            .font(isCompact ? .body : .title2)
            .padding(isCompact ? 5 : 9)
    }
}
