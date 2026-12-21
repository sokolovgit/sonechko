import CoreGraphics
import Metal
import SpriteKit

/// Takes pictures of SpriteKit nodes without a view.
public final class Camera {
    private let device: MTLDevice, queue: MTLCommandQueue, renderer: SKRenderer
    private var film: MTLTexture?

    public init?() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { return nil }
        self.device = device
        self.queue = queue
        renderer = SKRenderer(device: device)
        renderer.ignoresSiblingOrder = true
    }

    /// What a view of this scene would show now, with a clear background.
    public func photograph(_ scene: SKScene, at time: TimeInterval, width: Int, height: Int) -> CGImage? {
        guard let film = expose(scene, at: time, width: width, height: height), let buffer = queue.makeCommandBuffer(), let copy = buffer.makeBlitCommandEncoder(),
              let bytes = device.makeBuffer(length: width * height * 4, options: .storageModeShared) else { return nil }
        // Not every device lets us read what it has drawn on, but all of them can copy it.
        copy.copy(from: film, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(), sourceSize: MTLSize(width: width, height: height, depth: 1),
                  to: bytes, destinationOffset: 0, destinationBytesPerRow: width * 4, destinationBytesPerImage: width * height * 4)
        copy.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
        let info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        // The picture owns its memory, so nothing it's made from can go away while it's copied.
        guard let paper = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info), let pixels = paper.data else { return nil }
        pixels.copyMemory(from: bytes.contents(), byteCount: width * height * 4)
        return paper.makeImage()
    }

    /// Milliseconds this thread has worked so far, without the time other programs took from it.
    public static var worked: Double { Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)) / 1e6 }
    /// Milliseconds the last picture took on the processor and on the graphics chip.
    public private(set) var cost: (cpu: Double, gpu: Double) = (0, 0)

    public func expose(_ scene: SKScene, at time: TimeInterval, width: Int, height: Int) -> MTLTexture? {
        if film?.width != width || film?.height != height {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
            d.usage = [.renderTarget, .shaderRead]
            #if os(macOS)
            d.storageMode = .shared
            #else
            d.storageMode = .private
            #endif
            film = device.makeTexture(descriptor: d)
        }
        guard let film, let buffer = queue.makeCommandBuffer() else { return nil }
        if renderer.scene !== scene { renderer.scene = scene }
        let start = Self.worked
        // A scene that starts at 0 counts as one that hasn't started, and its actions never run.
        renderer.update(atTime: time + 1)
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = film
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.colorAttachments[0].storeAction = .store
        renderer.render(withViewport: CGRect(x: 0, y: 0, width: width, height: height), commandBuffer: buffer, renderPassDescriptor: pass)
        buffer.commit()
        cost.cpu = Self.worked - start
        buffer.waitUntilCompleted()
        cost.gpu = (buffer.gpuEndTime - buffer.gpuStartTime) * 1000
        return film
    }
}

/// Still pictures for portraits, the album and the creator. They're made of the same solids and drawings as the living figures, so both always match.
@MainActor public enum Portrait {
    private static let camera = Camera()

    /// The puppet as it is at this moment, on a clear background. Settle it in a pose first, and let it live a little to find a good moment.
    /// - Parameters:
    ///   - box: the part to show, in units of a grown-up. It stands at (0, 0), and y goes up.
    ///   - width: points, with `scale` pixels each.
    public static func image(_ puppet: Puppet, box: CGRect, width: CGFloat, scale: CGFloat = 3) -> CGImage? {
        let w = width * scale, scene = SKScene(size: box.size), node = FigureNode(puppet, sharpness: min(8, max(2, w / box.width)))
        node.position = CGPoint(x: -box.minX, y: -box.minY)
        scene.addChild(node)
        return camera?.photograph(scene, at: 0, width: Int(w), height: Int(w * box.height / box.width))
    }
}
