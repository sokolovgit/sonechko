import HearthFigure
import SpriteKit

/// A drawn blanket over somebody in bed. It's pulled up from the foot end on the right, and every breath lifts it.
@MainActor public final class Blanket {
    public let sprite: SKSpriteNode
    private var up: Float = 0, lift = Spring<Float>(0)

    public init(_ sprite: SKSpriteNode) {
        self.sprite = sprite
        sprite.subdivisionLevels = 1
        sprite.isHidden = true
    }

    /// - Parameters:
    ///   - covers: whether there's somebody to cover.
    ///   - breath: how full their lungs are, 0 to 1.
    public func live(_ dt: Float, covers: Bool, breath: Float) {
        up = min(1, max(0, up + (covers ? dt / 0.6 : -dt / 0.35)))
        sprite.isHidden = up == 0
        guard up > 0 else { return }
        let edge = eased(up), pull = sin(edge * .pi)
        lift.swing(up < 1 ? 0 : breath, rate: 1.4, damping: 0.6, dt)
        var still: [V2] = [], moved: [V2] = []
        for row in 0...4 {
            for column in 0...6 {
                let x = Float(column) / 6, y = Float(row) / 4
                still.append(V2(x, y))
                // What isn't pulled up yet lies in folds behind its edge.
                let left = 1 - (0.35 + 0.65 * edge), at = left + (1 - left) * (x * edge + pow(x, 0.6) * (1 - edge))
                let chest = exp(-pow((x - 0.22) / 0.2, 2)), high = y * y
                moved.append(V2(at, y + high * (0.11 * pull * exp(-x * 4) + 0.035 * chest * lift.value)))
            }
        }
        sprite.warpGeometry = SKWarpGeometryGrid(columns: 6, rows: 4, sourcePositions: still, destinationPositions: moved)
    }
}
