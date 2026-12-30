// swift-tools-version:5.9
import PackageDescription

var targets: [Target] = [
    // 不依賴 AppKit 的純邏輯與場景著色器，可在任何平台測試。
    .target(name: "JGLiveWallpaperCore"),
    .testTarget(name: "JGLiveWallpaperCoreTests", dependencies: ["JGLiveWallpaperCore"]),
]
#if os(macOS)
targets.append(.executableTarget(name: "JGLiveWallpaper", dependencies: ["JGLiveWallpaperCore"]))
#endif

let package = Package(name: "JGLiveWallpaper", platforms: [.macOS(.v13)], targets: targets)
