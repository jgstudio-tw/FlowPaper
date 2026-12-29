# FlowPaper

[繁體中文](README.zh-Hant.md)

Live wallpapers for macOS 13 and later, on Apple silicon and Intel.

![Built-in scenes](docs/scenes.jpg)

- Six built-in scenes rendered in real time with Metal
- Use your own MP4, MOV or M4V videos, looped automatically
- A different wallpaper on each display
- Pauses when the desktop is covered or the display is off or locked, and optionally on battery or in Low Power Mode
- Quick controls in the menu bar; opens at login (can be turned off)
- Follows your system language: English, 繁體中文, 简体中文, 日本語, 한국어, Español, Français, Deutsch

## Install

Download the DMG from this project's Releases page, open it, and drag FlowPaper to Applications. No developer tools needed.

FlowPaper is not notarized by Apple. The first time you open it, go to System Settings > Privacy & Security and click **Open Anyway**.

## Build from source

Requires Xcode or the Command Line Tools (`xcode-select --install`).

```bash
./scripts/build.sh --install   # build and install to /Applications
./scripts/build.sh --dmg       # build a universal DMG in dist/
```

`swift test` requires the full Xcode. Pushing a tag such as `v1.2.0` makes GitHub Actions build the DMG and publish a release.

## Limitations

- The lock screen and login window keep showing the system wallpaper; macOS doesn't let third-party apps change them.
- WebM, MKV and GIF are not supported. Convert them to MP4 first.
