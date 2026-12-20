import HearthFigure
import SpriteKit

/// Shows a puppet as a single sprite, so it has one depth among the furniture.
public final class FigureNode: SKNode {
    /// The part of figure space that can be seen, in figure units. The figure stands at (0, 0).
    public static let stage = CGRect(x: -150, y: -60, width: 300, height: 260)

    public let sprite = SKSpriteNode()
    public let puppet: Puppet?
    /// Points for one unit of this figure. Its floor is measured in the same units.
    public let unit: CGFloat
    /// What the drawings take up in memory.
    public private(set) var sheetBytes = 0.0
    private var tracer: Tracer
    private var veil: SKEffectNode?

    /// - Parameters:
    ///   - unit: points for one unit of a grown-up.
    ///   - sharpness: pixels in the drawings for one figure unit.
    public init(_ puppet: Puppet, unit: CGFloat = 1, sharpness: CGFloat = 3) {
        self.puppet = puppet
        self.unit = unit * CGFloat(puppet.size)
        let sheet = Sheet(puppet.cutouts, density: sharpness)
        tracer = Self.tracer(sheet)
        super.init()
        setUp(sheet)
        setScale(self.unit)
        live(0)
    }

    /// For showing solids that come from somewhere else.
    public init(_ sheet: Sheet) {
        puppet = nil
        unit = 1
        tracer = Self.tracer(sheet)
        super.init()
        setUp(sheet)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private static func tracer(_ sheet: Sheet) -> Tracer {
        Tracer(corner: V2(Float(stage.minX), Float(stage.minY)), size: V2(Float(stage.width), Float(stage.height)), tiles: sheet.tiles)
    }

    private func setUp(_ sheet: Sheet) {
        let s = Self.stage
        sheetBytes = Double(sheet.image.width * sheet.image.height * 4)
        sprite.texture = SKTexture(cgImage: sheet.image)
        sprite.size = s.size
        sprite.anchorPoint = CGPoint(x: -s.minX / s.width, y: -s.minY / s.height)
        sprite.subdivisionLevels = 0
        addChild(sprite)
    }

    // MARK: Living

    /// Where a point of the picture is on the puppet's floor. The floor begins where the parent has its zero.
    public func floor(_ p: CGPoint) -> V2 {
        let x = Float(p.x / unit), y = Float(p.y / unit)
        return V2(x, -y / Ground.slope)
    }

    /// Lives on by `dt` seconds. The node goes where the puppet goes.
    public func live(_ dt: TimeInterval) {
        guard let puppet else { return }
        show(puppet.live(Float(dt)))
        let up = puppet.height - puppet.place.y * Ground.slope
        position = CGPoint(x: CGFloat(puppet.place.x) * unit, y: CGFloat(up) * unit)
    }

    /// Lives by itself from now on, as long as it's in a scene that runs. `then` comes after every move, to find its depth among the furniture.
    /// On a screen with 120 frames a second half of the figures move in one frame and half in the next, which nobody can see and saves half of the time.
    public func wakeUp(rate: Double = 60, _ then: @escaping (FigureNode) -> Void = { _ in }) {
        var last: CGFloat = 0, owed = Double.random(in: 0...(1 / rate))
        run(.repeatForever(.customAction(withDuration: 3600) { node, time in
            // After a pause they go on where they were.
            owed += min(0.05, max(0, Double(time - last)))
            last = time
            guard owed > 1 / rate - 0.002, let figure = node as? FigureNode else { return }
            figure.live(owed)
            owed = 0
            then(figure)
        }), withKey: "life")
    }

    /// Every width the pen had in the last picture, in points.
    public func penWidths() -> [CGFloat] {
        tracer.measurePens()
        live(0)
        return (tracer.pens ?? []).map { CGFloat($0) * unit }
    }

    /// SpriteKit draws about 20000 of these a frame, for the whole scene.
    public var quads: Int { tracer.strips.rows }

    public func show(_ solids: [Solid]) {
        tracer.trace(solids)
        let s = tracer.strips
        sprite.isHidden = s.rows == 0
        guard s.rows > 0 else { return }
        sprite.warpGeometry = SKWarpGeometryGrid(columns: 1, rows: s.rows, sourcePositions: s.source, destinationPositions: s.target)
    }

    /// Fades as one picture. Its parts overlap, so plain transparency would show them through each other.
    public func fade(to alpha: CGFloat, duration: TimeInterval) {
        let cover = veil ?? SKEffectNode()
        if veil == nil {
            sprite.removeFromParent()
            cover.addChild(sprite)
            addChild(cover)
            veil = cover
        }
        cover.run(.sequence([.fadeAlpha(to: alpha, duration: duration), .run { [weak self] in
            guard let self, alpha >= 1 else { return }
            sprite.removeFromParent()
            addChild(sprite)
            cover.removeFromParent()
            veil = nil
        }]), withKey: "fade")
    }
}
