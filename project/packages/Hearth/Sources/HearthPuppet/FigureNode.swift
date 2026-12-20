import HearthFigure
import SpriteKit

/// Shows a figure made of solids as a single sprite.
public final class FigureNode: SKNode {
    /// The part of figure space that can be seen, in figure units. The figure stands at (0, 0).
    public static let stage = CGRect(x: -150, y: -60, width: 300, height: 260)

    public let sprite = SKSpriteNode()
    private var tracer: Tracer

    public init(_ sheet: Sheet) {
        let s = Self.stage
        tracer = Tracer(corner: V2(Float(s.minX), Float(s.minY)), size: V2(Float(s.width), Float(s.height)), tiles: sheet.tiles)
        super.init()
        sprite.size = s.size
        sprite.anchorPoint = CGPoint(x: -s.minX / s.width, y: -s.minY / s.height)
        sprite.subdivisionLevels = 0
        addChild(sprite)
        dress(sheet)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// SpriteKit draws about 20000 of these a frame, for the whole scene.
    public var quads: Int { tracer.strips.rows }

    public func dress(_ sheet: Sheet) {
        sprite.texture = SKTexture(cgImage: sheet.image)
        sprite.size = Self.stage.size
        tracer.tiles = sheet.tiles
    }

    public func show(_ solids: [Solid]) {
        tracer.trace(solids)
        let s = tracer.strips
        guard s.rows > 0 else { return sprite.isHidden = true }
        sprite.isHidden = false
        sprite.warpGeometry = SKWarpGeometryGrid(columns: 1, rows: s.rows, sourcePositions: s.source, destinationPositions: s.target)
    }
}
