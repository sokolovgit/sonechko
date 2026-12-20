#if os(iOS)
import SpriteKit

/// A clear layer above everything else, for rewards in flight, hearts and confetti. Points have y down, like SwiftUI.
public final class FxScene: SKScene {
    override public init() {
        super.init(size: CGSize(width: 402, height: 874))
        scaleMode = .resizeFill
        backgroundColor = .clear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Sleeps while there's nothing to show.
    override public func didFinishUpdate() { if children.isEmpty { view?.isPaused = true } }
    override public func addChild(_ node: SKNode) {
        super.addChild(node)
        view?.isPaused = false
    }

    private func flip(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: size.height - p.y) }

    /// Pops out of `from`, hangs for a blink, then dives into `to`.
    public func fly(_ texture: SKTexture, from: CGPoint, to: CGPoint, size side: CGFloat = 26, delay: TimeInterval = 0, onArrive: @escaping () -> Void) {
        let node = SKSpriteNode(texture: texture, size: CGSize(width: side, height: side))
        let a = flip(from), b = flip(to), angle = CGFloat.random(in: 0...(2 * .pi)), reach = CGFloat.random(in: 16...46)
        let hover = CGPoint(x: a.x + cos(angle) * reach, y: a.y + sin(angle) * reach)
        node.position = a
        node.setScale(0.2)
        node.zPosition = 10
        addChild(node)
        node.run(.sequence([
            .wait(forDuration: delay),
            .group([.move(to: hover, duration: 0.2).eased(.easeOut), .scale(to: 1.15, duration: 0.2).eased(.easeOut)]),
            .wait(forDuration: 0.08),
            .group([.arc(from: hover, to: b, lift: 30, duration: 0.42), .sequence([.wait(forDuration: 0.2), .scale(to: 0.75, duration: 0.22)])]),
            .run(onArrive),
            .removeFromParent(),
        ]))
    }

    /// With Reduce Motion a few pieces fall slowly, without spinning.
    public func confetti(_ texture: SKTexture, tones: [UIColor], count: Int = 90) {
        let calm = UIAccessibility.isReduceMotionEnabled
        for k in 0..<(calm ? count / 6 : count) {
            let s = CGFloat.random(in: 8...15), node = SKSpriteNode(texture: texture, size: CGSize(width: s, height: s * 0.7))
            node.color = tones[k % tones.count]
            node.colorBlendFactor = 1
            node.position = CGPoint(x: .random(in: 0...size.width), y: size.height + .random(in: 10...160))
            node.zPosition = 5
            addChild(node)
            let time = Double.random(in: 2.2...4.2) * (calm ? 1.6 : 1), sway = CGFloat.random(in: 18...46)
            let swing = SKAction.repeatForever(.sequence([.moveBy(x: sway, y: 0, duration: 0.5).eased(), .moveBy(x: -sway, y: 0, duration: 0.5).eased()]))
            if !calm { node.run(.group([swing, .repeatForever(.rotate(byAngle: .random(in: -5...5), duration: 1)), .repeatForever(.sequence([.scaleY(to: 0.2, duration: 0.24), .scaleY(to: 1, duration: 0.24)]))])) }
            node.run(.sequence([.moveBy(x: 0, y: -size.height - 220, duration: time), .removeFromParent()]))
        }
    }

    public func burst(_ textures: [SKTexture], at point: CGPoint, tones: [UIColor], count: Int, reach: CGFloat) {
        for k in 0..<count {
            let s = CGFloat.random(in: 9...20), node = SKSpriteNode(texture: textures[k % textures.count], size: CGSize(width: s, height: s))
            node.color = tones[k % tones.count]
            node.colorBlendFactor = 1
            node.position = flip(point)
            addChild(node)
            let a = CGFloat.random(in: 0...(2 * .pi)), d = reach * .random(in: 0.5...1.1), life = Double.random(in: 0.6...1.1)
            node.run(.sequence([
                .group([.moveBy(x: cos(a) * d, y: sin(a) * d - 18, duration: life).eased(.easeOut), .rotate(byAngle: .random(in: -3...3), duration: life), .sequence([.wait(forDuration: life * 0.5), .fadeOut(withDuration: life * 0.5)])]),
                .removeFromParent(),
            ]))
        }
    }

    /// A few hearts floating up.
    public func hearts(_ texture: SKTexture, at point: CGPoint, count: Int = 5) {
        for k in 0..<count {
            let s = CGFloat.random(in: 13...22), node = SKSpriteNode(texture: texture, size: CGSize(width: s, height: s))
            node.position = flip(point)
            node.setScale(0.1)
            addChild(node)
            node.run(.sequence([
                .wait(forDuration: Double(k) * 0.08),
                .group([
                    .scale(to: 1, duration: 0.2).eased(.easeOut), .moveBy(x: .random(in: -34...34), y: .random(in: 50...90), duration: 1).eased(.easeOut),
                    .sequence([.wait(forDuration: 0.6), .fadeOut(withDuration: 0.4)]),
                ]),
                .removeFromParent(),
            ]))
        }
    }
}
#endif
