# FlowPaper

[English](README.md)

macOS 動態桌布 App（macOS 13 以上，Apple Silicon 與 Intel）。

![內建場景](docs/scenes.jpg)

- 六個以 Metal 即時運算的內建場景：極光、落日海面、星雲、流光絲綢、城市夜雨、螢火山谷
- 匯入 MP4、MOV、M4V 影片作為桌布，自動循環播放
- 多螢幕可各自設定不同桌布
- 桌面被完全遮住、螢幕關閉或鎖定時自動暫停；使用電池或低耗電模式時也可暫停
- 從選單列面板快速切換，登入 Mac 時自動啟動（可關閉）
- 介面支援繁體中文、簡體中文、英文、日文、韓文、西班牙文、法文、德文，跟隨系統語言

## 給一般使用者

從本專案的 Releases 頁面下載 DMG，打開後把 FlowPaper 拖到「應用程式」即可，不需要安裝任何開發工具。

## 從原始碼建置

需要 Xcode 或 Command Line Tools（`xcode-select --install`）。

```bash
./scripts/build.sh --install
```

只想建置而不安裝，拿掉 `--install`，結果在 `dist/FlowPaper.app`。

製作可分發的安裝檔（Apple Silicon 與 Intel 通用）：

```bash
./scripts/build.sh --dmg
```

## 已知限制

- 鎖定畫面與登入畫面仍顯示系統桌布，macOS 沒有開放第三方 App 更換。
- 不支援 WebM、MKV、GIF，請先轉成 MP4。
- 預設未經 Apple 公證，別人第一次開啟時要到「系統設定 > 隱私權與安全性」按「強制打開」。有 Apple 開發者帳號時，可依 `scripts/build.sh` 開頭的說明簽署並公證。

## 開發

`Sources/FlowPaperCore` 是不依賴 AppKit 的設定、暫停規則與場景著色器，`Sources/FlowPaper` 是 App 本身。
執行 `swift test` 需要安裝完整的 Xcode。要新增場景，在 `Scenes.swift` 加入一段 `scene` 函式並登記到 `WallpaperScene.all`。
匯入的影片存放在 `~/Library/Application Support/FlowPaper/Videos`。

翻譯放在 `Resources/*.lproj/Localizable.strings`，鍵為繁體中文原文；`swift test` 會檢查有沒有漏翻。
推送 `v1.2.0` 這類標籤，GitHub Actions 就會建置 DMG 並發佈到 Releases。
