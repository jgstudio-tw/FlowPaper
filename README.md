<div align="center">

# FlowPaper

**Mac 與 Windows 的動態桌布 · Live wallpapers for Mac and Windows**

### [⬇ Windows 下載 Download](https://github.com/jgstudio-tw/FlowPaper/actions/runs/52469157436/artifacts/18121848696) · [⬇ Mac 下載 Download](https://github.com/jgstudio-tw/FlowPaper/releases/latest)

[中文說明](#中文說明) · [English](#english)

![內建場景 Built-in scenes](docs/scenes.jpg)

</div>

---

## 中文說明

FlowPaper 讓你的桌面動起來。可以選擇內建的六個動態場景，也可以用自己的影片當桌布。

### 功能

- **六個內建場景**：極光、落日海面、星雲、流光絲綢、城市夜雨、螢火山谷，全部即時運算，不會重複播放同一段影片
- **自己的影片**：匯入或拖放影片，自動循環播放
- **多螢幕**：每個螢幕可以用不同的桌布
- **省電**：桌面被視窗完全遮住、螢幕關閉或鎖定時自動暫停；使用電池時也會暫停（可關閉）
- **開機自動啟動**：預設開啟，可在設定中關閉
- **八種語言**：繁體中文、简体中文、English、日本語、한국어、Español、Français、Deutsch，自動跟隨系統語言

### 下載

依你的電腦點選下載。不需要安裝任何開發工具。

| 你的電腦 | 下載檔案 | 系統需求 |
|---|---|---|
| Mac | [Releases 頁面](https://github.com/jgstudio-tw/FlowPaper/releases/latest)的 `FlowPaper-版本.dmg` | macOS 13 以上，Apple Silicon 或 Intel |
| Windows | [**windows.zip**](https://github.com/jgstudio-tw/FlowPaper/actions/runs/52469157436/artifacts/18121848696) | Windows 10 或 11（64 位元） |

> 下載 windows.zip 前需要先登入 GitHub，否則會看到 404 頁面。

### 在 Mac 上安裝

1. 打開下載的 `.dmg` 檔案。
2. 把 **FlowPaper** 拖到旁邊的 **Applications**（應用程式）資料夾。
3. 從「應用程式」打開 FlowPaper，選單列會出現它的圖示。

**第一次打開時出現「無法驗證開發者」？** 因為 FlowPaper 沒有經過 Apple 公證，需要手動允許一次：

1. 先關閉警告視窗，不要按「移到垃圾桶」。
2. 打開「系統設定」>「隱私權與安全性」，捲到「安全性」。
3. 在 FlowPaper 旁邊按「強制打開」，再輸入密碼確認。

### 在 Windows 上安裝

FlowPaper 是免安裝的單一執行檔。

1. 在下載的 `windows.zip` 上按右鍵，選「解壓縮全部」。
2. 把裡面的 `FlowPaper-1.2.0-windows-x64.exe` 移到你想長期存放的位置，例如「文件」資料夾。
3. 按兩下執行，右下角的系統匣會出現它的圖示。

**出現「Windows 已保護您的電腦」？** 因為執行檔沒有付費的數位簽章。按「其他資訊」，再按「仍要執行」。

**提示需要 WebView2？** 大部分 Windows 10 和 11 已經內建。如果沒有，FlowPaper 會帶你到 Microsoft 的下載頁面。

### 使用方式

- **更換桌布**：點選單列（Mac）或系統匣（Windows）的圖示，選擇喜歡的桌布。
- **使用自己的影片**：打開設定，把影片拖進視窗，或按「匯入影片」。Mac 支援 MP4、MOV、M4V；Windows 支援 MP4、WebM、M4V、MOV，建議使用 H.264 編碼的 MP4。
- **每個螢幕不同桌布**：接上多個螢幕後，在「所有桌布」右上角選擇要套用到哪個螢幕。

### 常見問題

**桌布不會動？** 看看設定視窗左下角的狀態。筆電沒接電源時預設會暫停，可以到「播放與省電」關閉「使用電池時」。

**怎麼移除？**

- Mac：先從選單列圖示結束 FlowPaper，再把「應用程式」裡的 FlowPaper 丟到垃圾桶。
- Windows：先在設定的「一般」關閉自動啟動，再從系統匣圖示按右鍵選「結束」，然後刪除 `.exe`。
- 匯入的影片在 Mac 的 `~/Library/Application Support/FlowPaper`，或 Windows 的 `%LocalAppData%\FlowPaper`，不需要的話可以一併刪除。

**鎖定畫面為什麼沒有變？** FlowPaper 只更換桌面。

---

## English

FlowPaper brings your desktop to life. Pick one of six built-in animated scenes, or use your own videos.

### Features

- **Six built-in scenes**: Aurora, Ocean Sunset, Nebula, Flowing Silk, City Rain and Firefly Valley, all rendered in real time rather than looped from a clip
- **Your own videos**: import or drop in a video and it loops automatically
- **Multiple displays**: use a different wallpaper on each one
- **Easy on power**: pauses when windows cover the desktop, or when the display is off or locked; also pauses on battery (you can turn this off)
- **Opens at login**: on by default, and you can turn it off in Settings
- **Eight languages**: English, 繁體中文, 简体中文, 日本語, 한국어, Español, Français, Deutsch, following your system language

### Download

Choose the file for your computer. You don't need any developer tools.

| Your computer | File | Requirements |
|---|---|---|
| Mac | `FlowPaper-version.dmg` on the [Releases page](https://github.com/jgstudio-tw/FlowPaper/releases/latest) | macOS 13 or later, Apple silicon or Intel |
| Windows | [**windows.zip**](https://github.com/jgstudio-tw/FlowPaper/actions/runs/52469157436/artifacts/18121848696) | Windows 10 or 11 (64-bit) |

> Sign in to GitHub before downloading windows.zip, or you will see a 404 page.

### Install on Mac

1. Open the `.dmg` file you downloaded.
2. Drag **FlowPaper** onto the **Applications** folder next to it.
3. Open FlowPaper from Applications. Its icon appears in the menu bar.

**macOS says it can't verify the developer?** FlowPaper is not notarized by Apple, so you need to allow it once:

1. Close the warning. Don't choose "Move to Trash".
2. Open System Settings > Privacy & Security and scroll down to Security.
3. Click **Open Anyway** next to FlowPaper and enter your password.

### Install on Windows

FlowPaper is a single file with no installer.

1. Right-click the downloaded `windows.zip` and choose **Extract All**.
2. Move `FlowPaper-1.2.0-windows-x64.exe` from it to somewhere you plan to keep it, such as your Documents folder.
3. Double-click it. Its icon appears in the system tray at the bottom right.

**"Windows protected your PC"?** The file doesn't have a paid code-signing certificate. Click **More info**, then **Run anyway**.

**Asked for WebView2?** Most Windows 10 and 11 PCs already have it. If yours doesn't, FlowPaper takes you to Microsoft's download page.

### Using FlowPaper

- **Change the wallpaper**: click the icon in the menu bar (Mac) or system tray (Windows) and pick one.
- **Use your own video**: open Settings and drop a video into the window, or click Import Video. Mac supports MP4, MOV and M4V. Windows supports MP4, WebM, M4V and MOV; H.264 MP4 works best.
- **A different wallpaper per display**: with more than one display connected, choose which one to change at the top right of All Wallpapers.

### Questions

**The wallpaper isn't moving.** Check the status at the bottom left of the Settings window. On a laptop, FlowPaper pauses on battery by default. You can turn off "On battery" under Playback & Power.

**How do I remove it?**

- Mac: quit FlowPaper from its menu bar icon, then drag it from Applications to the Trash.
- Windows: turn off opening at sign-in under General, right-click the tray icon and choose Quit, then delete the `.exe`.
- Imported videos are in `~/Library/Application Support/FlowPaper` on Mac and `%LocalAppData%\FlowPaper` on Windows. Delete that folder too if you don't need them.

**Why didn't the lock screen change?** FlowPaper only changes the desktop.

---

<details>
<summary><b>給開發者 · For developers</b></summary>

| | Mac | Windows |
|---|---|---|
| Code | `Sources/` (Swift, AppKit, Metal) | `windows/` (C#, WinForms, WebView2) |
| Requires | Xcode or Command Line Tools | .NET 10 SDK |
| Build | `./scripts/build.sh --install` or `--dmg` | `dotnet publish windows -c Release -o out` |
| Test | `swift test` (full Xcode) | `windows/smoke-test.ps1 -Exe out/FlowPaper.exe` |

- The scenes in `Sources/FlowPaperCore/Scenes.swift` and the translations in `Resources/*.lproj` are the source for both platforms. After changing them, run `python3 scripts/export_web.py` to update the Windows version.
- 修改場景或翻譯後，執行 `python3 scripts/export_web.py` 同步到 Windows 版。
- Pushing a tag such as `v1.2.0` makes GitHub Actions build both apps and publish a release.
- To sign and notarize the Mac app, see the notes at the top of `scripts/build.sh`.

</details>

---

如果你喜歡 FlowPaper，歡迎分享給朋友，並按一下右上角的 ⭐ Star！
If you like FlowPaper, please share it and give it a ⭐ Star!
