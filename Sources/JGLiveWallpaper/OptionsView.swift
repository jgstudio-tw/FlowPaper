import JGLiveWallpaperCore
import ServiceManagement
import SwiftUI

private struct OptionsPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.largeTitle.bold())
                .padding(.horizontal, 24)
                .padding(.top, 8)
            Form { content }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
        }
    }
}

/// 標題下方附一行說明的開關標籤。
private struct OptionLabel: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(detail).font(.callout).foregroundColor(.secondary)
        }
    }
}

struct PlaybackOptionsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        OptionsPage(title: L("播放與省電")) {
            Section(L("影片")) {
                Picker(L("顯示方式"), selection: $model.settings.scaling) {
                    Text(L("填滿螢幕")).tag(VideoScaling.fill)
                    Text(L("完整顯示")).tag(VideoScaling.fit)
                    Text(L("延展")).tag(VideoScaling.stretch)
                }
                Toggle(L("播放聲音"), isOn: Binding(
                    get: { !model.settings.isMuted },
                    set: { model.settings.isMuted = !$0 }))
                Slider(value: $model.settings.volume, in: 0...1) { Text(L("音量")) }
                    .disabled(model.settings.isMuted)
            }
            Section(L("內建場景")) {
                Picker(L("更新率"), selection: $model.settings.framesPerSecond) {
                    Text("30 fps").tag(30)
                    Text("60 fps").tag(60)
                }
                .pickerStyle(.segmented)
                Toggle(isOn: $model.settings.highResolutionScenes) {
                    OptionLabel(title: L("原生解析度"), detail: L("畫面更銳利，但比較耗電。"))
                }
            }
            Section(L("自動暫停")) {
                Toggle(isOn: $model.settings.pauseOnBattery) {
                    OptionLabel(title: L("使用電池時"), detail: L("沒接電源時顯示靜止畫面。"))
                }
                Toggle(L("低耗電模式時"), isOn: $model.settings.pauseInLowPowerMode)
                Text(L("桌面被視窗完全遮住、螢幕關閉或鎖定時，一律自動暫停。"))
                    .font(.callout)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct GeneralOptionsView: View {
    @ObservedObject var model: AppModel

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    var body: some View {
        OptionsPage(title: L("一般")) {
            Section(L("開機啟動")) {
                Toggle(isOn: Binding(
                    get: { model.loginStatus == .enabled },
                    set: { model.setLaunchesAtLogin($0) })) {
                    OptionLabel(title: L("登入 Mac 時自動啟動"), detail: loginDetail)
                }
                if model.loginStatus == .requiresApproval {
                    Button(L("打開系統設定…")) { SMAppService.openSystemSettingsLoginItems() }
                }
            }
            Section(L("關於")) {
                LabeledContent(L("版本"), value: version)
                Button(L("在 Finder 中顯示影片資料夾")) { model.revealVideoFolder() }
            }
        }
    }

    private var loginDetail: String {
        if model.loginStatus == .requiresApproval {
            return L("macOS 尚未允許。請在「系統設定 > 一般 > 登入項目」中開啟 JG Studio Live Wallpaper。")
        }
        if !model.isInstalled {
            return L("請先把 JG Studio Live Wallpaper 移到「應用程式」資料夾再開啟這個選項。")
        }
        return model.loginStatus == .enabled ? L("已啟用，下次開機登入後會自動執行。") : L("未啟用，開機後需要手動打開。")
    }
}
