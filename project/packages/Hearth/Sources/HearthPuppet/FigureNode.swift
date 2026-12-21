import HearthFigure
import SpriteKit

/// Shows a puppet as a single sprite, so it has one depth among the furniture.
public final class FigureNode: SKNode {
    /// The part of figure space that can be seen, in figure units. The figure stands at (0, 0).
    public static let stage = CGRect(x: -150, y: -60, width: 300, height: 260)

    public let sprite = SKSpriteNode()
    public let puppet: Puppet
    /// Points for one unit of this figure. Its floor is measured in the same units.
    public let unit: CGFloat
    /// What the drawings take up in memory.
    public let sheetBytes: Double
    private var tracer: Tracer
    /// Whatever comes or goes, like a mug that's picked up, drawn over the rest as one picture that fades.
    private let glaze = SKSpriteNode()
    private var glazing: Tracer
    private var veil: SKEffectNode?
    private var box: CGRect?
    private static var count = 0

    /// - Parameters:
    ///   - unit: points for one unit of a grown-up.
    ///   - sharpness: pixels in the drawings for one figure unit.
    public init(_ puppet: Puppet, unit: CGFloat = 1, sharpness: CGFloat = 3) {
        let sheet = Sheet(puppet.cutouts, density: sharpness), s = Self.stage
        self.puppet = puppet
        self.unit = unit * CGFloat(puppet.size)
        sheetBytes = Double(sheet.image.width * sheet.image.height * 4)
        tracer = Tracer(corner: V2(Float(s.minX), Float(s.minY)), size: V2(Float(s.width), Float(s.height)), tiles: sheet.tiles)
        glazing = tracer
        super.init()
        let texture = SKTexture(cgImage: sheet.image)
        for part in [sprite, glaze] {
            part.texture = texture
            part.size = s.size
            part.anchorPoint = CGPoint(x: -s.minX / s.width, y: -s.minY / s.height)
            part.subdivisionLevels = 0
            addChild(part)
        }
        glaze.zPosition = 0.001
        glaze.isHidden = true
        setScale(self.unit)
        live(0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Living

    /// Where a point of the picture is on the puppet's floor. The floor begins where the parent has its zero.
    public func floor(_ p: CGPoint) -> V2 {
        let x = Float(p.x / unit), y = Float(p.y / unit)
        return V2(x, -y / Ground.slope)
    }

    /// Lives on by `dt` seconds. The node goes where the puppet goes.
    public func live(_ dt: TimeInterval) {
        show(puppet.live(Float(dt)))
        let up = puppet.height - puppet.place.y * Ground.slope
        position = CGPoint(x: CGFloat(puppet.place.x) * unit, y: CGFloat(up) * unit)
    }

    /// Lives by itself from now on, as long as it's in a scene that runs. `then` comes after every move, to find its depth among the furniture.
    /// The node keeps `then` as long as it lives, so `then` mustn't hold on to the scene: take it from the node it's given.
    /// On a screen with 120 frames a second every other figure moves in one frame and the rest in the next, which nobody can see and saves half of the time.
    public func wakeUp(rate: Double = 60, _ then: @escaping (FigureNode) -> Void = { _ in }) {
        Self.count += 1
        var last: CGFloat = 0, owed = Self.count.isMultiple(of: 2) ? 0 : 0.5 / rate
        run(.repeatForever(.customAction(withDuration: 3600) { node, time in
            // After a pause they go on where they were.
            let gap = Double(time - last)
            owed += min(0.05, max(0, gap))
            last = time
            // On a slower screen every frame moves, or the steps would come in pairs.
            guard owed > 1 / rate - 0.002 || gap > 0.0095, let figure = node as? FigureNode else { return }
            figure.live(owed)
            owed = 0
            then(figure)
        }), withKey: "life")
    }

    /// Every width the pen had in the last picture, in points.
    public func penWidths() -> [CGFloat] {
        var meter = tracer
        meter.measurePens()
        meter.trace(puppet.live(0))
        return (meter.pens ?? []).map { CGFloat($0) * unit }
    }

    /// SpriteKit draws about 20000 of these a frame, for the whole scene.
    public var quads: Int { tracer.strips.rows + (glaze.isHidden ? 0 : glazing.strips.rows) }

    /// The box round what can be seen of the figure, in the parent's coordinates, as for a sprite. Taps are tested against it.
    public override var frame: CGRect {
        if box == nil { box = Self.bounds(tracer.strips) }
        guard let b = box, !b.isNull else { return CGRect(origin: position, size: .zero) }
        return CGRect(x: position.x + b.minX * xScale, y: position.y + b.minY * yScale, width: b.width * xScale, height: b.height * yScale)
    }

    public override func contains(_ p: CGPoint) -> Bool { frame.contains(p) }

    private static func bounds(_ s: Strips) -> CGRect {
        guard var low = s.target.first else { return .null }
        var high = low
        for t in s.target {
            low = simd_min(low, t)
            high = simd_max(high, t)
        }
        let a = low * s.size + s.corner, b = high * s.size + s.corner
        return CGRect(x: CGFloat(a.x), y: CGFloat(a.y), width: CGFloat(b.x - a.x), height: CGFloat(b.y - a.y))
    }

    private func show(_ solids: [Solid]) {
        box = nil
        let faint = solids.filter { $0.fade < 0.999 }
        tracer.trace(faint.isEmpty ? solids : solids.filter { $0.fade >= 0.999 })
        warp(sprite, tracer.strips)
        glaze.isHidden = faint.isEmpty
        guard !faint.isEmpty else { return }
        glazing.trace(faint)
        glaze.alpha = CGFloat(faint.map(\.fade).min() ?? 1)
        warp(glaze, glazing.strips)
    }

    private func warp(_ part: SKSpriteNode, _ s: Strips) {
        part.isHidden = s.rows == 0
        guard s.rows > 0 else { return }
        part.warpGeometry = SKWarpGeometryGrid(columns: 1, rows: s.rows, sourcePositions: s.source, destinationPositions: s.target)
    }

    /// Fades as one picture. Its parts overlap, so plain transparency would show them through each other.
    public func fade(to alpha: CGFloat, duration: TimeInterval) {
        let cover = veil ?? SKEffectNode()
        if veil == nil {
            for part in [sprite, glaze] {
                part.removeFromParent()
                cover.addChild(part)
            }
            addChild(cover)
            veil = cover
        }
        cover.run(.sequence([.fadeAlpha(to: alpha, duration: duration), .run { [weak self] in
            guard let self, alpha >= 1 else { return }
            for part in [sprite, glaze] {
                part.removeFromParent()
                addChild(part)
            }
            cover.removeFromParent()
            veil = nil
        }]), withKey: "fade")
    }
}
