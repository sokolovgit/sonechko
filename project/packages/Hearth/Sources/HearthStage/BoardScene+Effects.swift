#if os(iOS)
import HearthCore
import SpriteKit

extension PieceTable {
    var gold: UIColor { UIColor(red: 1, green: 0.84, blue: 0.43, alpha: 1) }

    func burst(at p: CGPoint, count: Int, reach: CGFloat, tones: [UIColor]) {
        let n = min(count, 110 - liveSparks)
        guard n > 0 else { return }
        for k in 0..<n {
            let s = cell * .random(in: 0.12...0.3)
            let spark = SKSpriteNode(texture: art.texture(k.isMultiple(of: 3) ? .petal : .spark, 24), size: CGSize(width: s, height: s))
            spark.color = tones[k % tones.count]
            spark.colorBlendFactor = 1
            spark.position = p
            spark.zPosition = 65
            let a = CGFloat.random(in: 0...(2 * .pi)), d = cell * reach * .random(in: 0.55...1.1), life = Double.random(in: 0.4...0.75)
            liveSparks += 1
            board.addChild(spark)
            spark.run(.sequence([
                .group([
                    .moveBy(x: cos(a) * d, y: sin(a) * d - cell * 0.12, duration: life).eased(.easeOut), .rotate(byAngle: .random(in: -2...2), duration: life),
                    .sequence([.wait(forDuration: life * 0.45), .group([.fadeOut(withDuration: life * 0.55), .scale(to: 0.2, duration: life * 0.55)])]),
                ]),
                .removeFromParent(),
            ])) { [weak self] in self?.liveSparks -= 1 }
        }
    }

    func ring(at p: CGPoint, scale: CGFloat, tone: UIColor, after delay: TimeInterval = 0, duration: TimeInterval = 0.34) {
        let ring = SKSpriteNode(texture: art.texture(.ring, cell), size: CGSize(width: cell, height: cell))
        ring.color = tone
        ring.colorBlendFactor = 1
        ring.position = p
        ring.zPosition = 4
        ring.setScale(0.5)
        ring.alpha = 0
        board.addChild(ring)
        ring.run(.sequence([.wait(forDuration: delay), .fadeIn(withDuration: 0), .group([.scale(to: scale, duration: duration).eased(.easeOut), .fadeOut(withDuration: duration)]), .removeFromParent()]))
    }

    func shake(_ amount: CGFloat) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        board.removeAction(forKey: "shake")
        board.position = .zero
        let steps = (0..<5).map { i -> SKAction in
            let k = amount * CGFloat(5 - i) / 5
            return .move(to: CGPoint(x: .random(in: -k...k), y: .random(in: -k...k)), duration: 0.028)
        }
        board.run(.sequence(steps + [.move(to: .zero, duration: 0.03)]), withKey: "shake")
    }

    func say(_ text: String, at p: CGPoint, size: CGFloat, _ tone: BoardTone) {
        let outlined = art.label(text, size: size, tone: tone), plain = NSMutableAttributedString(attributedString: outlined)
        plain.removeAttribute(.strokeWidth, range: NSRange(location: 0, length: plain.length))
        // The outline eats half of each letter, so the letters come again on top of it.
        let label = SKLabelNode(attributedText: outlined), letters = SKLabelNode(attributedText: plain)
        for l in [label, letters] { l.verticalAlignmentMode = .center }
        letters.zPosition = 0.1
        label.addChild(letters)
        label.position = p
        label.zPosition = 70
        label.setScale(0.4)
        board.addChild(label)
        label.run(.sequence([
            .scale(to: 1.15, duration: 0.1).eased(.easeOut), .scale(to: 1, duration: 0.08),
            .group([.moveBy(x: 0, y: cell * 0.5, duration: 0.6), .sequence([.wait(forDuration: 0.34), .fadeOut(withDuration: 0.26)])]),
            .removeFromParent(),
        ]))
    }
}
#endif
