import AppKit
import JGLiveWallpaperCore
import MetalKit

/// 所有場景共用的 Metal 裝置與已編譯的管線。
@MainActor
final class SceneRenderer {
    static let shared = SceneRenderer()

    let device = MTLCreateSystemDefaultDevice()
    private(set) lazy var queue = device?.makeCommandQueue()
    private var pipelines: [String: MTLRenderPipelineState] = [:]

    func pipeline(for scene: WallpaperScene) -> MTLRenderPipelineState? {
        if let existing = pipelines[scene.id] { return existing }
        guard let device else { return nil }
        do {
            let library = try device.makeLibrary(source: scene.metalSource, options: nil)
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = library.makeFunction(name: "fullscreenVertex")
            descriptor.fragmentFunction = library.makeFunction(name: "sceneFragment")
            descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
            let pipeline = try device.makeRenderPipelineState(descriptor: descriptor)
            pipelines[scene.id] = pipeline
            return pipeline
        } catch {
            NSLog("JGLiveWallpaper：場景 %@ 編譯失敗：%@", scene.id, String(describing: error))
            return nil
        }
    }
}

/// 以 Metal 即時運算的動態場景。
final class SceneContentView: MTKView, WallpaperContent {
    // 與 Scenes.swift 的 Uniforms 版面一致。
    private struct Uniforms {
        var resolution: SIMD2<Float>
        var time: Float
        var padding: Float = 0
    }

    private let pipeline: MTLRenderPipelineState?
    private var maxWidth: CGFloat = 1920
    // 不從 0 開始，讓第一個畫面就有層次。
    private var time: Double = 20
    private var lastFrame: CFTimeInterval?

    init(scene: WallpaperScene) {
        pipeline = SceneRenderer.shared.pipeline(for: scene)
        super.init(frame: .zero, device: SceneRenderer.shared.device)
        colorPixelFormat = .bgra8Unorm
        colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        autoResizeDrawable = false
        preferredFramesPerSecond = 30
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("不支援 Storyboard") }

    func apply(_ settings: WallpaperSettings, playsAudio: Bool) {
        configure(framesPerSecond: settings.framesPerSecond,
                  maxWidth: settings.highResolutionScenes ? .greatestFiniteMagnitude : 1920)
    }

    func configure(framesPerSecond: Int, maxWidth: CGFloat) {
        preferredFramesPerSecond = framesPerSecond
        self.maxWidth = maxWidth
        updateDrawableSize()
    }

    func setPaused(_ paused: Bool) {
        guard paused != isPaused else { return }
        isPaused = paused
        lastFrame = nil
        // 一啟動就處於暫停時，仍畫出一張靜止畫面。
        if paused { draw() }
    }

    func tearDown() {
        isPaused = true
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateDrawableSize()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateDrawableSize()
    }

    // 暫停中的預覽在加入視窗後補畫一張，避免停在黑畫面。
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isPaused else { return }
            self.draw()
        }
    }

    private func updateDrawableSize() {
        let pixels = convertToBacking(bounds).size
        guard pixels.width >= 1, pixels.height >= 1 else { return }
        let scale = min(1, maxWidth / pixels.width)
        let size = CGSize(width: (pixels.width * scale).rounded(), height: (pixels.height * scale).rounded())
        guard size != drawableSize else { return }
        drawableSize = size
        if isPaused { draw() }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let pipeline, drawableSize.width >= 1,
              let pass = currentRenderPassDescriptor, let drawable = currentDrawable,
              let commands = SceneRenderer.shared.queue?.makeCommandBuffer(),
              let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }

        if !isPaused {
            let now = CACurrentMediaTime()
            // 限制單格間隔，恢復播放時畫面不會跳動；每 4 小時重設以維持 Float 精度。
            if let lastFrame { time += min(now - lastFrame, 0.1) }
            if time > 14_400 { time = 20 }
            lastFrame = now
        }

        var uniforms = Uniforms(
            resolution: SIMD2(Float(drawable.texture.width), Float(drawable.texture.height)),
            time: Float(time))
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        commands.present(drawable)
        commands.commit()
    }
}
