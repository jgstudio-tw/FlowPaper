import JGLiveWallpaperCore
import SwiftUI

/// 點選選單列圖示後出現的面板。
struct MenuPanel: View {
    @ObservedObject var model: AppModel
    let openSettings: () -> Void
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            preview
            PlaybackStatus(model: model)
            volume
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(model.allWallpapers, id: \.self) { wallpaper in
                        WallpaperCard(wallpaper: wallpaper, name: model.name(of: wallpaper),
                                      isSelected: model.isUsedEverywhere(wallpaper), isCompact: true) {
                            model.settings.assign(wallpaper, to: nil)
                        }
                        .frame(width: 88)
                    }
                }
                .padding(.vertical, 4)
            }
            Divider()
            HStack {
                Button(L("設定…"), action: openSettings).keyboardShortcut(",")
                Spacer()
                Button(L("結束"), action: quit).keyboardShortcut("q")
            }
        }
        .padding(16)
        .frame(width: 320)
    }

    private var preview: some View {
        let wallpaper = model.primaryWallpaper
        return Color.black
            .frame(height: 162)
            .overlay { WallpaperPreview(wallpaper: wallpaper, isPlaying: model.isPlaying) }
            .overlay(alignment: .bottomLeading) {
                Text(model.name(of: wallpaper))
                    .font(.title3.bold())
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // 內建場景沒有聲音，只有播放影片時才顯示音量。
    @ViewBuilder private var volume: some View {
        if case .video = model.primaryWallpaper {
            HStack(spacing: 8) {
                Button {
                    model.settings.isMuted.toggle()
                } label: {
                    Image(systemName: model.settings.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(model.settings.isMuted ? L("開啟聲音") : L("靜音"))
                .accessibilityLabel(model.settings.isMuted ? L("開啟聲音") : L("靜音"))
                Slider(value: $model.settings.volume, in: 0...1)
                    .disabled(model.settings.isMuted)
                    .accessibilityLabel(L("音量"))
            }
        }
    }
}
