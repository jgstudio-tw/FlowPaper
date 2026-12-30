import JGLiveWallpaperCore
import SwiftUI

/// 依實際排列畫出每個螢幕，點選後就能單獨更換它的桌布。
struct DisplayMap: View {
    @ObservedObject var model: AppModel

    private var selected: DisplayInfo? {
        model.displays.first { $0.id == model.target }
    }

    var body: some View {
        let bounds = model.displays.dropFirst().reduce(model.displays[0].frame) { $0.union($1.frame) }
        VStack(spacing: 16) {
            GeometryReader { proxy in
                let scale = min(proxy.size.width / bounds.width, proxy.size.height / bounds.height)
                let inset = (proxy.size.width - bounds.width * scale) / 2
                ForEach(model.displays) { display in
                    // AppKit 的座標原點在左下，畫面則在左上。
                    screen(display)
                        .frame(width: display.frame.width * scale - 8, height: display.frame.height * scale - 8)
                        .position(x: inset + (display.frame.midX - bounds.minX) * scale,
                                  y: (bounds.maxY - display.frame.midY) * scale)
                }
            }
            .frame(height: 230)
            controls
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.primary.opacity(0.05)))
    }

    private func screen(_ display: DisplayInfo) -> some View {
        let wallpaper = model.settings.wallpaper(for: display.id)
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        let isSelected = selected == nil || selected == display
        return Button {
            model.target = display.id
        } label: {
            Color.black
                .overlay { WallpaperPreview(wallpaper: wallpaper, isPlaying: model.isPlaying) }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(display.name).font(.headline)
                        Text(model.name(of: wallpaper)).font(.caption)
                    }
                    .lineLimit(1)
                    .foregroundColor(.white)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.2), lineWidth: isSelected ? 3 : 1)
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected == display ? .isSelected : [])
    }

    private var controls: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L("正在設定：%@", selected?.name ?? L("所有螢幕"))).font(.headline)
                Text(selected == nil ? L("在下方選一張桌布，會套用到所有螢幕。點一下螢幕可以單獨設定。")
                                     : L("在下方選一張桌布，只會更換這個螢幕。"))
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if let selected {
                Button(L("選取所有螢幕")) { model.target = "" }
                Button(L("全部螢幕都用這張")) {
                    model.settings.assign(model.settings.wallpaper(for: selected.id), to: nil)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
