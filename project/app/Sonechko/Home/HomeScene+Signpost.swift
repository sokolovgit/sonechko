import HearthCore
import HearthStage
import SonechkoArt
import SpriteKit

/// The way behind the school starts at the path in front of the house.
extension HomeScene {
    /// The children's crown hangs on it while an afternoon is waiting.
    private var signpostPicture: Sprite { .wall(.signpost(waiting: store.isAtTheWall)) }

    func putUpSignpost() {
        signpost?.removeFromParent()
        signpost = nil
        guard store.knowsTheWall else { return }
        // In the garden it stands right outside, in front of the gate.
        let inGarden = builtStage == 4, y: CGFloat = inGarden ? 440 : 556, node = sprite(signpostPicture, 58, z: depth(inGarden ? 4 : 0, y))
        node.anchorPoint = CGPoint(x: 0.5, y: 0.06)
        node.position = inGarden ? point(4, 156, y) : point(0, 292, y)
        if light != .day {
            node.color = light == .night ? UIColor(red: 0.27, green: 0.32, blue: 0.54, alpha: 1) : UIColor(red: 0.9, green: 0.6, blue: 0.42, alpha: 1)
            node.colorBlendFactor = light == .night ? 0.36 : 0.14
        }
        node.isAccessibilityElement = true
        node.accessibilityLabel = "Signpost to the old wall"
        node.accessibilityTraits = .button
        world.addChild(node)
        signpost = node
    }

    /// It's new, or the crown has come or gone.
    func signpostChanged() {
        guard builtStage >= 0 else { return }
        let isNew = signpost == nil
        putUpSignpost()
        guard isNew, let signpost else { return }
        signpost.setScale(0)
        signpost.run(.sequence([.wait(forDuration: 0.6), .run { [weak self] in self?.store.fire(.hammer) }, .pop(1.2)]))
    }
}

extension HomeScene {
    /// A find has got another colour for its line.
    func repaint(_ find: ItemID) {
        things.removeValue(forKey: find)?.removeFromParent()
        refreshThings()
    }
}
