import XCTest
@testable import JGLiveWallpaperCore

final class CoreTests: XCTestCase {
    func testSettingsRoundTrip() throws {
        var s = WallpaperSettings()
        s.assign(.video("海: 浪.mp4"), to: "A")
        s.framesPerSecond = 60
        XCTAssertEqual(try JSONDecoder().decode(WallpaperSettings.self, from: JSONEncoder().encode(s)), s)
    }

    func testDamagedFieldsFallBackIndividually() throws {
        let json = #"{"defaultWallpaper":"junk","volume":7,"isMuted":false,"scaling":"zoom","framesPerSecond":0}"#
        let s = try JSONDecoder().decode(WallpaperSettings.self, from: Data(json.utf8))
        XCTAssertEqual(s.defaultWallpaper, .scene("aurora"))
        XCTAssertEqual(s.volume, 1)
        XCTAssertFalse(s.isMuted)
        XCTAssertEqual(s.scaling, .fill)
        XCTAssertEqual(s.framesPerSecond, 30)
    }

    func testAssignAndForget() {
        var s = WallpaperSettings()
        s.assign(.video("a.mp4"), to: nil)
        s.assign(.scene("silk"), to: "B")
        XCTAssertEqual(s.wallpaper(for: "A"), .video("a.mp4"))
        XCTAssertEqual(s.wallpaper(for: "B"), .scene("silk"))
        s.forget(.video("a.mp4"))
        XCTAssertEqual(s.wallpaper(for: "A"), .scene("aurora"))
        XCTAssertEqual(s.wallpaper(for: "B"), .scene("silk"))
        s.assign(.scene("rain"), to: nil)
        XCTAssertEqual(s.wallpaper(for: "B"), .scene("rain"))
    }

    func testPausePolicy() {
        var settings = WallpaperSettings()
        var state = SystemState()
        XCTAssertNil(state.pauseReason(settings: settings, desktopVisible: true))
        XCTAssertEqual(state.pauseReason(settings: settings, desktopVisible: false), .covered)
        state.onBattery = true
        XCTAssertEqual(state.pauseReason(settings: settings), .battery)
        settings.pauseOnBattery = false
        XCTAssertNil(state.pauseReason(settings: settings))
        state.lowPowerMode = true
        XCTAssertEqual(state.pauseReason(settings: settings), .lowPowerMode)
        state.sessionLocked = true
        XCTAssertEqual(state.pauseReason(settings: settings), .screenOff)
        state.userPaused = true
        XCTAssertEqual(state.pauseReason(settings: settings), .user)
    }

    func testVideoNames() {
        XCTAssertTrue(VideoFiles.isSupported("A.MOV"))
        XCTAssertFalse(VideoFiles.isSupported("a.webm"))
        XCTAssertEqual(VideoFiles.uniqueName(for: "a.mp4", existing: []), "a.mp4")
        XCTAssertEqual(VideoFiles.uniqueName(for: "a.mp4", existing: ["A.mp4", "a 2.mp4"]), "a 3.mp4")
    }

    func testDefaultSceneExistsAndIDsAreUnique() {
        XCTAssertEqual(WallpaperSettings().defaultWallpaper, .scene(WallpaperScene.all[0].id))
        XCTAssertEqual(Set(WallpaperScene.all.map(\.id)).count, WallpaperScene.all.count)
    }
}
