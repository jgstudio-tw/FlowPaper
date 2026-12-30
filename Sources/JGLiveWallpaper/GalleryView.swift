import JGLiveWallpaperCore
import SwiftUI

struct GalleryView: View {
    @ObservedObject var model: AppModel
    let title: String
    let showsScenes: Bool
    let showsVideos: Bool
    @State private var isDropTarget = false

    init(model: AppModel, title: String, showsScenes: Bool, showsVideos: Bool) {
        self.model = model
        self.title = title
        self.showsScenes = showsScenes
        self.showsVideos = showsVideos
    }

    private let columns = [GridItem(.adaptive(minimum: 190, maximum: 320), spacing: 16)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                currentWallpaper
                if showsScenes {
                    if showsVideos { sectionTitle(L("內建場景")) }
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(WallpaperScene.all) { scene in card(.scene(scene.id)) }
                    }
                }
                if showsVideos {
                    if showsScenes { sectionTitle(L("我的影片")) }
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(model.videos, id: \.self) { file in
                            card(.video(file)).contextMenu {
                                Button(L("移到垃圾桶"), role: .destructive) { model.removeVideo(file) }
                            }
                        }
                        importCard
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .overlay { if isDropTarget { dropHint } }
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter(\.isFileURL)
            model.importVideos(files, applyTo: model.targetDisplay)
            return !files.isEmpty
        } isTargeted: { isDropTarget = $0 }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text(title).font(.largeTitle.bold())
            Spacer()
            if model.displays.count > 1 {
                Picker(L("套用到"), selection: $model.target) {
                    Text(L("所有螢幕")).tag("")
                    ForEach(model.displays) { display in
                        Text(display.name).tag(display.id)
                    }
                }
                .fixedSize()
            }
        }
    }

    private var currentWallpaper: some View {
        let wallpaper = model.targetWallpaper
        return Color.black
            .frame(height: 220)
            .overlay { WallpaperPreview(wallpaper: wallpaper, isPlaying: model.isPlaying) }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("目前桌布")).font(.subheadline.weight(.medium)).opacity(0.85)
                    Text(model.name(of: wallpaper)).font(.title.bold()).lineLimit(1).truncationMode(.middle)
                }
                .foregroundColor(.white)
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityElement(children: .combine)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.title3.weight(.semibold))
    }

    private func card(_ wallpaper: WallpaperID) -> some View {
        WallpaperCard(wallpaper: wallpaper, name: model.name(of: wallpaper),
                      isSelected: model.isSelected(wallpaper)) {
            model.settings.assign(wallpaper, to: model.targetDisplay)
        }
    }

    private var importCard: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Button {
            model.chooseVideosToImport()
        } label: {
            Color.primary.opacity(0.04)
                .aspectRatio(16.0 / 10.0, contentMode: .fit)
                .overlay {
                    VStack(spacing: 6) {
                        if model.isImporting {
                            ProgressView().controlSize(.small)
                            Text(L("匯入中…")).font(.headline)
                        } else {
                            Image(systemName: "plus").font(.title2)
                            Text(L("匯入影片")).font(.headline)
                            Text(L("MP4、MOV，可直接拖放")).font(.caption)
                        }
                    }
                    .foregroundColor(.secondary)
                }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(Color.primary.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(model.isImporting)
    }

    private var dropHint: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Label(L("放開以匯入影片"), systemImage: "square.and.arrow.down").font(.title2.bold())
        }
        .overlay { Rectangle().strokeBorder(Color.accentColor, lineWidth: 3) }
        .allowsHitTesting(false)
    }
}
