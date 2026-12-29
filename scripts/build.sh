#!/bin/bash
# 用法：
#   scripts/build.sh             建置 dist/FlowPaper.app（本機架構）
#   scripts/build.sh --install   建置後安裝到 /Applications 並開啟
#   scripts/build.sh --dmg       製作可分發的 dist/FlowPaper-版本.dmg（Apple Silicon 與 Intel 通用）
#
# 有 Apple 開發者帳號時，設定下列環境變數，--dmg 就會正式簽署並公證：
#   SIGN_IDENTITY    例如 "Developer ID Application: 名稱 (TEAMID)"
#   NOTARY_PROFILE   以 xcrun notarytool store-credentials 建立的設定檔名稱
set -euo pipefail
cd "$(dirname "$0")/.."

mode="${1:-}"
case "$mode" in
    ""|--install|--dmg) ;;
    *) echo "未知的選項：$mode" >&2; exit 2 ;;
esac
if [[ "$(uname)" != Darwin ]]; then
    echo "FlowPaper 只能在 macOS 上建置。" >&2
    exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
    echo "找不到開發工具，請先執行：xcode-select --install" >&2
    exit 1
fi

archs=("$(uname -m)")
if [[ "$mode" == --dmg ]]; then archs=(arm64 x86_64); fi

# 各架構分開建置再合併，只裝 Command Line Tools 也能做出通用版本。
binaries=()
for arch in "${archs[@]}"; do
    swift build -c release --product FlowPaper --arch "$arch"
    binaries+=("$(swift build -c release --arch "$arch" --show-bin-path)/FlowPaper")
done

app=dist/FlowPaper.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
lipo -create "${binaries[@]}" -output "$app/Contents/MacOS/FlowPaper"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp -R Resources/*.lproj "$app/Contents/Resources/"

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
else
    codesign --force --sign - "$app"
fi
codesign --verify --strict "$app"
echo "完成：$PWD/$app"

if [[ "$mode" == --install ]]; then
    pkill -x FlowPaper || true
    rm -rf /Applications/FlowPaper.app
    ditto "$app" /Applications/FlowPaper.app
    open /Applications/FlowPaper.app
    echo "已安裝到 /Applications 並啟動。"
fi

if [[ "$mode" == --dmg ]]; then
    version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)"
    dmg="dist/FlowPaper-$version.dmg"
    stage="$(mktemp -d)"
    trap 'rm -rf "$stage"' EXIT
    ditto "$app" "$stage/FlowPaper.app"
    ln -s /Applications "$stage/Applications"
    if [[ -z "${NOTARY_PROFILE:-}" ]]; then cp "Resources/Install 安裝說明.txt" "$stage/"; fi
    hdiutil create -volname FlowPaper -srcfolder "$stage" -format UDZO -ov "$dmg"
    if [[ -n "${SIGN_IDENTITY:-}" ]]; then
        codesign --force --timestamp --sign "$SIGN_IDENTITY" "$dmg"
        if [[ -n "${NOTARY_PROFILE:-}" ]]; then
            xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait
            xcrun stapler staple "$dmg"
        fi
    fi
    echo "安裝檔：$PWD/$dmg"
fi
