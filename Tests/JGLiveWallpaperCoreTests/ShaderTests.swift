#if canImport(Metal)
import Metal
import XCTest
@testable import JGLiveWallpaperCore

final class ShaderTests: XCTestCase {
    func testAllScenesCompile() throws {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("沒有 Metal 裝置") }
        for scene in WallpaperScene.all {
            let library = try device.makeLibrary(source: scene.metalSource, options: nil)
            XCTAssertNotNil(library.makeFunction(name: "fullscreenVertex"), scene.id)
            XCTAssertNotNil(library.makeFunction(name: "sceneFragment"), scene.id)
        }
    }
}
#endif
