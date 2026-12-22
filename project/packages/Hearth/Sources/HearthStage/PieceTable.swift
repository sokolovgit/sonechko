#if os(iOS)
import HearthCore
import SpriteKit

/// A scene where pieces lie on cells: the board at home, and any other board she plays on. Things move, merge and sparkle the same way on all of them.
protocol PieceTable: SKScene {
    var art: BoardArt { get }
    var board: SKNode { get }
    var cell: CGFloat { get }
    var shown: [Spot: PieceNode] { get set }
    var liveSparks: Int { get set }
    /// The scene's time, from its last frame.
    var clock: TimeInterval { get }
    /// What's in her hand right now.
    var held: PieceNode? { get }
    func point(_ spot: Spot) -> CGPoint
    @discardableResult func add(_ piece: Piece, at spot: Spot) -> PieceNode
    func fire(_ cue: Cue)
}

/// How a thing feels in her hand, the same on every board.
enum Hand {
    /// How far above the finger a held piece floats.
    static let lift: CGFloat = 26
    /// How close it has to come to another one, in cells.
    static let magnet: CGFloat = 0.78
    /// A finger that moves less than this only touches.
    static let start: CGFloat = 8

    static func pickUp(_ node: PieceNode, at home: CGPoint) {
        node.removeAllActions()
        node.zRotation = 0
        node.setScale(1)
        node.alpha = 1
        node.zPosition = 50
        node.position = home
        node.calm()
        node.body.run(.scale(to: 1.16, duration: 0.08).eased(.easeOut))
    }

    /// Glides after the finger, leans into the turn, and is pulled towards whatever it would merge with.
    static func follow(_ node: PieceNode, finger: CGPoint, match: CGPoint?, _ dt: TimeInterval) {
        let held = CGPoint(x: finger.x, y: finger.y + lift)
        let goal = match.map { CGPoint(x: held.x * 0.55 + $0.x * 0.45, y: held.y * 0.55 + $0.y * 0.45) } ?? held
        let k = 1 - exp(-dt * 42), dx = (goal.x - node.position.x) * k
        node.position = CGPoint(x: node.position.x + dx, y: node.position.y + (goal.y - node.position.y) * k)
        let tilt = max(-0.22, min(0.22, -dx * 0.03))
        node.zRotation += (tilt - node.zRotation) * (1 - exp(-dt * 16))
    }
}

// MARK: What happens on every board

extension PieceTable {
    func spawn(_ piece: Piece, _ from: Spot, _ to: Spot) {
        shown[from]?.squash()
        let node = add(piece, at: to)
        node.lands = clock + 0.2
        fire(.spawn)
        guard from != to else { return node.body.run(.pop(1.2)) }
        let a = point(from), b = point(to)
        node.position = a
        node.zPosition = 45
        node.setScale(0.3)
        node.run(.sequence([
            .group([.arc(from: a, to: b, lift: cell * 0.9, duration: 0.2), .scale(to: 1, duration: 0.16).eased(.easeOut)]),
            .run { [weak self, weak node] in
                guard let self, let node, held !== node else { return }
                node.zPosition = 5
                node.squash()
            },
        ]), withKey: "spawn")
    }

    func merge(_ piece: Piece, _ from: Spot, _ to: Spot, run: Int, twin: Spot?, after delay: TimeInterval) {
        let held = shown.removeValue(forKey: from), target = shown.removeValue(forKey: to)
        let p = point(to), close = delay + 0.05
        held?.zPosition = 50
        held?.run(.sequence([.wait(forDuration: delay), .move(to: p, duration: 0.05).eased(.easeIn), .removeFromParent()]))
        held?.body.run(.sequence([.wait(forDuration: delay), .scale(to: 0.75, duration: 0.05)]))
        if let target {
            let wrapped = target.isWrapped
            target.calm()
            target.body.run(.sequence([.wait(forDuration: delay), .scaleX(to: 1.2, y: 0.8, duration: 0.05)]))
            target.run(.sequence([.wait(forDuration: close), .removeFromParent()]))
            if wrapped {
                board.run(.sequence([.wait(forDuration: close), .run { [weak self] in self?.throwTissue(at: p) }]))
                fire(.unwrap)
            }
        }
        let node = add(piece, at: to)
        node.isHidden = true
        let tier = node.item.tier, tones = art.sparkTones(for: piece.item)
        let step = CGFloat(min(run, 7)), grand = CGFloat(min(6, max(0, tier - 4)))
        board.run(.sequence([.wait(forDuration: close), .run { [weak self, weak node] in
            guard let self, let node else { return }
            fire(.merge(run: run, tier: tier))
            node.isHidden = false
            node.calm()
            node.body.setScale(0.35)
            node.body.run(.sequence([.pop(1.22 + 0.05 * step), .run { [weak node] in node?.liven() }]))
            if self.held !== node {
                node.zPosition = 30
                node.run(.sequence([.wait(forDuration: 0.35), .run { [weak node] in node?.zPosition = 5 }]), withKey: "drop")
            }
            ring(at: p, scale: 1.5 + 0.22 * step + 0.25 * grand, tone: tones[0])
            burst(at: p, count: 6 + run * 4 + Int(grand) * 4, reach: 0.95 + 0.14 * step + 0.18 * grand, tones: tones)
            if run >= 2 { say("×\(run)", at: CGPoint(x: p.x, y: p.y + cell * 0.55), size: 15 + CGFloat(min(run, 8)) * 2.5, run >= 5 ? .hot : .plain) }
            if run >= 4 { shake(CGFloat(min(run, 8)) * 0.8) } else if tier >= 6 { shake(grand) }
        }]))
        if let twin { nudge(shown[twin], after: close + 0.45) }
    }

    /// Something never made before: a little fanfare on the piece itself.
    func announce(at spot: Spot) {
        let p = point(spot)
        fire(.discover)
        ring(at: p, scale: 2.1, tone: gold)
        burst(at: p, count: 9, reach: 1.25, tones: [UIColor(red: 1, green: 0.86, blue: 0.45, alpha: 1), .white])
        say("New!", at: CGPoint(x: min(max(p.x, cell), size.width - cell), y: p.y + cell * 0.72), size: 19, .hot)
    }

    func throwTissue(at p: CGPoint) {
        let t = SKSpriteNode(texture: art.texture(.tissue, cell), size: CGSize(width: cell, height: cell))
        t.position = p
        t.zPosition = 44
        board.addChild(t)
        t.run(.sequence([
            .group([
                .moveBy(x: .random(in: -20...20), y: cell * 0.9, duration: 0.34).eased(.easeOut), .rotate(byAngle: .random(in: -0.8...0.8), duration: 0.34),
                .scaleX(to: 1.3, y: 0.6, duration: 0.34), .sequence([.wait(forDuration: 0.12), .fadeOut(withDuration: 0.22)]),
            ]),
            .removeFromParent(),
        ]))
    }

    /// Goes into another thing, once both have landed if they're still flying in. Says how long until it gets there.
    @discardableResult
    func swallow(_ from: Spot, into spot: Spot) -> TimeInterval {
        guard let node = shown.removeValue(forKey: from) else { return 0 }
        let lands = max(node.lands, shown[spot]?.lands ?? 0), wait = lands > clock ? lands - clock + 0.02 : 0
        node.run(.sequence([
            .wait(forDuration: wait), .run { [weak node] in node?.zPosition = 50 },
            .group([.move(to: point(spot), duration: 0.12).eased(.easeIn), .scale(to: 0.3, duration: 0.12)]), .removeFromParent(),
        ]))
        return wait + 0.12
    }

    /// Flies away from the board and is gone.
    func sendOff(_ spot: Spot, to p: CGPoint, after delay: TimeInterval = 0) {
        guard let node = shown.removeValue(forKey: spot) else { return }
        node.removeAllActions()
        node.mark(false)
        node.calm()
        node.zPosition = 80
        node.run(.sequence([
            .wait(forDuration: delay),
            .group([.arc(from: node.position, to: p, lift: cell * 1.1, duration: 0.36), .sequence([.scale(to: 1.3, duration: 0.14).eased(.easeOut), .scale(to: 0.7, duration: 0.22)])]),
            .removeFromParent(),
        ]))
    }

    func arrive(_ piece: Piece, _ spot: Spot, from start: CGPoint, after delay: TimeInterval = 0) {
        let node = add(piece, at: spot)
        node.lands = clock + delay + 0.28
        node.position = start
        node.zPosition = 60
        node.setScale(delay > 0 ? 0 : 0.5)
        if delay == 0 { fire(.spawn) }
        node.run(.sequence([
            .wait(forDuration: delay),
            .run { [weak self, weak node] in
                guard delay > 0 else { return }
                node?.setScale(0.5)
                self?.fire(.spawn)
            },
            .group([.arc(from: start, to: point(spot), lift: cell * 0.7, duration: 0.28), .scale(to: 1, duration: 0.24)]),
            .run { [weak self, weak node] in
                guard let self, let node, held !== node else { return }
                node.zPosition = 5
                node.squash()
                fire(.drop)
            },
        ]), withKey: "spawn")
    }

    func settle(_ node: PieceNode, to p: CGPoint, _ duration: TimeInterval) {
        node.zPosition = 20
        node.run(.sequence([.move(to: p, duration: duration).eased(.easeOut), .run { [weak node] in node?.zPosition = 5 }]), withKey: "move")
    }

    func puff(_ text: String, at spot: Spot, _ tone: BoardTone, cue: Cue?) {
        if let cue { fire(cue) }
        let p = point(spot), margin = cell * 1.3
        say(text, at: CGPoint(x: min(max(p.x, margin), size.width - margin), y: p.y + cell * 0.55), size: 16, tone)
    }

    /// Wiggles now and then, until something else is touched.
    func nudge(_ node: PieceNode?, after delay: TimeInterval) {
        guard let node else { return }
        node.run(.sequence([
            .wait(forDuration: delay),
            .repeat(.sequence([.rotate(toAngle: 0.11, duration: 0.06), .rotate(toAngle: -0.11, duration: 0.12), .rotate(toAngle: 0, duration: 0.06), .wait(forDuration: 0.75)]), count: 4),
        ]), withKey: "hint")
    }

    /// Two quick hops towards each other. With Reduce Motion they only light up.
    func hop(_ pair: (from: Spot, to: Spot), glowing: Bool) {
        guard let first = shown[pair.from], let second = shown[pair.to] else { return }
        // A hop starts from the cell, even if the last one is still going on.
        for (spot, node) in [(pair.from, first), (pair.to, second)] where node.action(forKey: "hint") != nil {
            node.removeAction(forKey: "hint")
            node.position = point(spot)
        }
        let calm = UIAccessibility.isReduceMotionEnabled
        for (node, other) in [(first, second), (second, first)] {
            let dx = other.position.x - node.position.x, dy = other.position.y - node.position.y, d = max(1, hypot(dx, dy))
            let lean = CGVector(dx: dx / d * cell * 0.13, dy: dy / d * cell * 0.13 + cell * 0.1)
            let hop = SKAction.sequence([.move(by: lean, duration: 0.1).eased(.easeOut), .move(by: CGVector(dx: -lean.dx, dy: -lean.dy), duration: 0.14).eased(.easeIn)])
            if !calm { node.run(.sequence([hop, hop]), withKey: "hint") }
            guard glowing || calm else { continue }
            node.stand(out: true)
            run(.sequence([.wait(forDuration: 1.5), .run { [weak self, weak node] in if self?.held == nil { node?.stand(out: nil) } }]))
        }
    }

    func stopHints() {
        for (spot, node) in shown where node.action(forKey: "hint") != nil {
            node.removeAction(forKey: "hint")
            node.zRotation = 0
            // A hop that's cut short would leave it beside its cell.
            node.position = point(spot)
        }
    }
}
#endif
