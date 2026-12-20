#if os(iOS)
import HearthCore
import SpriteKit

/// One piece on the board with everything that shows its state: mat, charge, rest, feeding, wrapping.
final class PieceNode: SKNode {
    private(set) var piece: Piece
    let item: Item
    let body: SKSpriteNode
    private let art: BoardArt
    private let cell: CGFloat
    private let shade: SKSpriteNode
    private var mat: SKSpriteNode?
    private var dial: SKSpriteNode?
    private var badge: SKSpriteNode?
    private var tissue: SKSpriteNode?
    private var bubble: SKSpriteNode?
    private var tick: SKSpriteNode?
    private var halo: SKSpriteNode?
    private var dialStep = -1
    private var resting = false
    private var frames: [SKTexture] = []

    init(_ piece: Piece, _ item: Item, cell: CGFloat, art: BoardArt, now: Date) {
        self.piece = piece
        self.item = item
        self.art = art
        self.cell = cell
        let working = item.isProducer, size = cell * (working ? 0.86 : 0.88)
        body = SKSpriteNode(texture: art.texture(.item(piece.item, boil: 0), size), size: CGSize(width: size, height: size))
        shade = SKSpriteNode(texture: art.texture(.shadow, cell), size: CGSize(width: cell * 0.78, height: cell * 0.3))
        super.init()
        shade.position.y = -cell * 0.36
        shade.zPosition = -0.2
        addChild(shade)
        addChild(body)
        if working || item.isTreat {
            // A mat lies on the floor and the producer stands on it. A doily is seen from above.
            let m = SKSpriteNode(texture: art.texture(working ? .mat(piece.item, ready: true) : .doily, cell), size: working ? CGSize(width: cell, height: cell * 0.4) : CGSize(width: cell * 0.98, height: cell * 0.98))
            m.position.y = working ? -cell * 0.29 : 0
            m.zPosition = -0.3
            addChild(m)
            mat = m
            shade.isHidden = true
        }
        if working { frames = (0..<3).map { art.texture(.item(piece.item, boil: $0), size) } }
        if piece.isBubble { wrapInBubble() }
        refresh(piece, now: now)
        liven()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// A moment of life after something happened to it. Then it's still, so that hints stand out.
    func liven() {
        guard item.isProducer, !resting, body.action(forKey: "breathe") == nil else { return }
        body.run(.sequence([.scaleX(to: 1.03, y: 1.05, duration: 0.5).eased(), .scaleX(to: 1, y: 0.985, duration: 0.5).eased(), .scaleX(to: 1.02, y: 1.03, duration: 0.5).eased(), .scale(to: 1, duration: 0.4).eased()]), withKey: "breathe")
        if !frames.isEmpty { body.run(.sequence([.repeat(.animate(with: frames, timePerFrame: 0.2), count: 3), .setTexture(frames[0])]), withKey: "boil") }
    }

    func calm() {
        body.removeAction(forKey: "breathe")
        body.zRotation = 0
        body.position = .zero
    }

    func squash() {
        calm()
        body.run(.sequence([.squash, .run { [weak self] in self?.liven() }]), withKey: "squash")
    }

    // MARK: State

    func refresh(_ piece: Piece, now: Date) {
        self.piece = piece
        let waiting = piece.isWaiting(at: now)
        if item.isProducer, waiting != resting {
            resting = waiting
            mat?.texture = art.texture(.mat(piece.item, ready: !waiting), cell)
            body.texture = waiting ? art.texture(.resting(piece.item), cell * 0.86) : frames[0]
            body.colorBlendFactor = waiting ? 0.15 : 0
            body.color = UIColor(red: 0.80, green: 0.76, blue: 0.72, alpha: 1)
            if waiting {
                calm()
                body.removeAction(forKey: "boil")
            } else {
                liven()
            }
        }
        if case .parcel = item.role, !waiting, piece.readyAt != nil, body.action(forKey: "ready") == nil {
            body.run(.repeatForever(.sequence([
                .rotate(toAngle: 0.08, duration: 0.07), .rotate(toAngle: -0.08, duration: 0.12), .rotate(toAngle: 0, duration: 0.07), .wait(forDuration: 0.8),
            ])), withKey: "ready")
        }
        updateDial(now: now)
        updateBadge()
    }

    private var waitLength: TimeInterval {
        switch item.role {
        case let .producer(_, _, rest, _): rest
        case let .parcel(_, _, wait): wait
        default: 0
        }
    }

    /// Rest or unwrapping progress, redrawn only when it moves a step.
    func updateDial(now: Date) {
        if let until = piece.bubbleUntil {
            setDial(max(1, Int((until.timeIntervalSince(now) / 90 * 24).rounded(.up))))
            return
        }
        guard let ready = piece.readyAt, ready > now, waitLength > 0 else { return setDial(nil) }
        setDial(24 - min(23, Int(ready.timeIntervalSince(now) / waitLength * 24)))
    }

    private func setDial(_ step: Int?) {
        guard let step else {
            dial?.removeFromParent()
            dial = nil
            dialStep = -1
            return
        }
        guard step != dialStep else { return }
        dialStep = step
        let size = cell * 0.36
        if dial == nil {
            let d = SKSpriteNode(texture: nil, size: CGSize(width: size, height: size))
            d.position = CGPoint(x: cell * 0.3, y: -cell * 0.28)
            d.zPosition = 1
            addChild(d)
            dial = d
        }
        dial?.texture = art.texture(.dial(min(24, step)), size)
    }

    private func updateBadge() {
        let picture: BoardPicture? = item.isProducer && !resting ? .sunBadge : nil
        guard let picture else {
            badge?.removeFromParent()
            badge = nil
            return
        }
        guard badge == nil else { return }
        let s = cell * 0.28, b = SKSpriteNode(texture: art.texture(picture, s), size: CGSize(width: s, height: s))
        b.position = CGPoint(x: cell * 0.36, y: -cell * 0.36)
        b.zPosition = 1
        addChild(b)
        badge = b
    }

    /// A small green tick on pieces that someone is waiting for.
    func mark(_ wanted: Bool) {
        if wanted, tick == nil, piece.bubbleUntil == nil {
            let s = cell * 0.32, t = SKSpriteNode(texture: art.texture(.tick, s), size: CGSize(width: s, height: s))
            t.position = CGPoint(x: -cell * 0.32, y: cell * 0.32)
            t.zPosition = 1.2
            t.setScale(0.2)
            t.run(.pop(1.2))
            addChild(t)
            tick = t
        } else if !wanted, let t = tick {
            tick = nil
            t.run(.sequence([.scale(to: 0.1, duration: 0.1), .removeFromParent()]))
        }
    }

    /// While something is held: its twins light up and grow a little, the rest steps back.
    func stand(out: Bool?) {
        if out == true, halo == nil {
            let h = SKSpriteNode(texture: art.texture(.glow, cell), size: CGSize(width: cell * 1.12, height: cell * 1.12))
            h.zPosition = -0.1
            h.alpha = 0
            h.run(.fadeIn(withDuration: 0.1))
            addChild(h)
            halo = h
        } else if out != true, let h = halo {
            halo = nil
            h.run(.sequence([.fadeOut(withDuration: 0.12), .removeFromParent()]))
        }
        guard out != nil || action(forKey: "stand") != nil || alpha < 1 || xScale != 1 else { return }
        run(.group([.fadeAlpha(to: out == false ? 0.45 : 1, duration: 0.12), .scale(to: out == true ? 1.07 : 1, duration: 0.12).eased(.easeOut)]), withKey: "stand")
    }

    // MARK: Wrapping

    func wrap() {
        guard tissue == nil else { return }
        let t = SKSpriteNode(texture: art.texture(.tissue, cell), size: CGSize(width: cell * 0.98, height: cell * 0.98))
        t.zPosition = 0.5
        addChild(t)
        tissue = t
        body.setScale(0.8)
        calm()
    }

    private func wrapInBubble() {
        let b = SKSpriteNode(texture: art.texture(.bubble, cell), size: CGSize(width: cell, height: cell))
        b.zPosition = 0.6
        b.run(.repeatForever(.sequence([.scaleX(to: 1.05, y: 0.97, duration: 0.8).eased(), .scaleX(to: 0.97, y: 1.05, duration: 0.8).eased()])))
        addChild(b)
        bubble = b
        body.setScale(0.76)
        run(.repeatForever(.sequence([.moveBy(x: 0, y: cell * 0.06, duration: 1.1).eased(), .moveBy(x: 0, y: -cell * 0.06, duration: 1.1).eased()])), withKey: "float")
    }

    func popBubble() {
        removeAction(forKey: "float")
        bubble?.removeAllActions()
        bubble?.run(.sequence([.group([.scale(to: 1.4, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()]))
        bubble = nil
        setDial(nil)
        body.run(.pop(1.2))
    }

    var isWrapped: Bool { tissue != nil }
}
#endif
