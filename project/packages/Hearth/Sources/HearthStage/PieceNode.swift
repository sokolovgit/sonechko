#if os(iOS)
import HearthCore
import SpriteKit

/// One piece on the board with everything that shows its state: mat, warmth, price, wrapping.
final class PieceNode: SKNode {
    private(set) var piece: Piece
    let item: Item
    let body: SKSpriteNode
    /// When it comes to rest after flying in, on the scene's clock.
    var lands: TimeInterval = 0
    private let art: BoardArt
    private let cell: CGFloat
    private let shade: SKSpriteNode
    private var mat: SKSpriteNode?
    private var dial: SKSpriteNode?
    private var badge: SKSpriteNode?
    private var badgePicture: BoardPicture?
    private var tissue: SKSpriteNode?
    private var bubble: SKSpriteNode?
    private var tick: SKSpriteNode?
    private var places: SKSpriteNode?
    private var shownPieces = -1
    private var halo: SKSpriteNode?
    private var ring: WarmRing?
    private var dialStep = -1
    private var frames: [SKTexture] = []

    init(_ piece: Piece, _ item: Item, cell: CGFloat, art: BoardArt) {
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
        if working || item.isParcel {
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
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// A moment of life after something happened to it. Then it's still, so that hints stand out.
    func liven() {
        guard item.isProducer, body.action(forKey: "breathe") == nil else { return }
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

    struct Look: Equatable {
        /// Warmth it needs, if it needs any.
        var ring: Int?
        /// What a tap would cost: nothing, one or two.
        var price = 1
    }

    /// `delay` gives warmth that's still flying the time to arrive.
    func refresh(_ piece: Piece, _ look: Look, delay: TimeInterval = 0) {
        self.piece = piece
        if item.isParcel, piece.isOpen, body.action(forKey: "ready") == nil {
            body.run(.repeatForever(.sequence([
                .rotate(toAngle: 0.08, duration: 0.07), .rotate(toAngle: -0.08, duration: 0.12), .rotate(toAngle: 0, duration: 0.07), .wait(forDuration: 1.2),
            ])), withKey: "ready")
        }
        showWarmth(piece.warmth, of: look.ring, always: item.isParcel, delay)
        showBubbleTime()
        showBadge(look.price)
        if item.grown != nil { showPieces(piece.fed, after: delay) }
    }

    /// The three buttons for its next look, on the rim of the mat. A new one lights up when its piece gets there.
    private func showPieces(_ bits: Int, after delay: TimeInterval) {
        guard bits != shownPieces else { return }
        let isNew = shownPieces >= 0
        shownPieces = bits
        let texture = art.texture(.pieces(bits), cell)
        if places == nil {
            let p = SKSpriteNode(texture: texture, size: CGSize(width: cell, height: cell * 0.4))
            p.position.y = -cell * 0.29
            p.zPosition = 0.9
            addChild(p)
            places = p
        }
        guard isNew else { return }
        places?.run(.sequence([.wait(forDuration: max(0.16, delay)), .setTexture(texture), .scale(to: 1.1, duration: 0.1).eased(.easeOut), .scale(to: 1, duration: 0.22).eased()]))
    }

    private func showWarmth(_ warmth: Int, of needed: Int?, always: Bool, _ delay: TimeInterval) {
        guard let needed, always || warmth > 0 else {
            ring?.removeFromParent()
            ring = nil
            return
        }
        if ring == nil {
            let r = WarmRing(cell: cell, art: art)
            r.zPosition = 0.3
            addChild(r)
            ring = r
        }
        ring?.show(warmth, of: needed, after: delay)
    }

    private func showBubbleTime() {
        guard let left = piece.bubble else { return setDial(nil) }
        setDial(max(1, min(24, left * 24 / 40)))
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
        dial?.texture = art.texture(.dial(step), size)
    }

    private func showBadge(_ price: Int) {
        let picture: BoardPicture? = item.isProducer ? (price == 0 ? .freeBadge : price == 1 ? .sunBadge : .doubleBadge) : nil
        guard picture != badgePicture else { return }
        badgePicture = picture
        badge?.removeFromParent()
        badge = nil
        guard let picture else { return }
        let s = cell * 0.28, b = SKSpriteNode(texture: art.texture(picture, s), size: CGSize(width: s, height: s))
        b.position = CGPoint(x: cell * 0.36, y: -cell * 0.36)
        b.zPosition = 1
        addChild(b)
        badge = b
    }

    /// A small green tick on pieces that someone is waiting for.
    func mark(_ wanted: Bool) {
        if wanted, tick == nil, !piece.isBubble {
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

    /// Shows that a merge right here would warm it.
    func expectWarmth(_ on: Bool) { ring?.expect(on) }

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

/// The line around a thing that fills up with warmth.
final class WarmRing: SKNode {
    private let line: SKSpriteNode
    private let art: BoardArt, cell: CGFloat
    private var step = -1

    init(cell: CGFloat, art: BoardArt) {
        self.cell = cell
        self.art = art
        line = SKSpriteNode(texture: nil, size: CGSize(width: cell * 0.98, height: cell * 0.98))
        super.init()
        addChild(line)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ warmth: Int, of needed: Int, after delay: TimeInterval) {
        let new = warmth <= 0 ? 0 : min(24, max(1, warmth * 24 / max(1, needed)))
        guard new != step else { return }
        let grows = new > step && step >= 0
        step = new
        let texture = art.texture(.warmth(new), cell)
        guard grows else { line.texture = texture; return }
        line.run(.sequence([.wait(forDuration: delay), .setTexture(texture), .scale(to: 1.1, duration: 0.07).eased(.easeOut), .scale(to: 1, duration: 0.14).eased()]), withKey: "warm")
    }

    func expect(_ on: Bool) {
        guard on else {
            line.removeAction(forKey: "expect")
            return line.setScale(1)
        }
        guard line.action(forKey: "expect") == nil else { return }
        line.run(.repeatForever(.sequence([.scale(to: 1.09, duration: 0.24).eased(), .scale(to: 1, duration: 0.24).eased()])), withKey: "expect")
    }
}
#endif
