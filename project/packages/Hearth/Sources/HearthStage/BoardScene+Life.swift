#if os(iOS)
import HearthCore
import SpriteKit

// MARK: Warmth and light

extension BoardScene {
    private var amber: UIColor { UIColor(red: 1, green: 0.72, blue: 0.3, alpha: 1) }

    /// A few glowing dots on their way to something that takes warmth.
    func sendWarmth(from: Spot, to: Spot, after delay: TimeInterval) {
        guard liveSparks < 100 else { return }
        let a = point(from), b = point(to)
        for i in 0..<3 {
            let s = cell * (0.2 - CGFloat(i) * 0.035), dot = SKSpriteNode(texture: art.texture(.petal, 24), size: CGSize(width: s, height: s))
            dot.color = amber
            dot.colorBlendFactor = 1
            dot.position = a
            dot.zPosition = 46
            dot.alpha = 0
            liveSparks += 1
            board.addChild(dot)
            dot.run(.sequence([
                .wait(forDuration: delay + 0.04 + Double(i) * 0.025), .fadeIn(withDuration: 0),
                .move(to: CGPoint(x: b.x + .random(in: -4...4), y: b.y + .random(in: -4...4)), duration: 0.15).eased(.easeIn),
                .group([.scale(to: 1.8, duration: 0.1), .fadeOut(withDuration: 0.1)]), .removeFromParent(),
            ])) { [weak self] in self?.liveSparks -= 1 }
        }
    }

    /// Something has had enough warmth and gets going.
    func wake(_ spot: Spot, after delay: TimeInterval, cue: Cue) {
        board.run(.sequence([.wait(forDuration: delay), .run { [weak self] in
            guard let self else { return }
            host?.fire(cue)
            shown[spot]?.squash()
            ring(at: point(spot), scale: 1.9, tone: amber)
            burst(at: point(spot), count: 12, reach: 1.1, tones: [amber, .white])
        }]))
    }

    func strike(_ spot: Spot, after delay: TimeInterval) {
        for i in 0..<3 { ring(at: point(spot), scale: 5 + CGFloat(i) * 2, tone: amber, after: delay + Double(i) * 0.34, duration: 0.7) }
        board.run(.sequence([.wait(forDuration: delay), .run { [weak self] in
            self?.host?.fire(.strike)
            self?.shown[spot]?.body.run(.repeat(.sequence([.rotate(toAngle: 0.07, duration: 0.08), .rotate(toAngle: -0.07, duration: 0.16), .rotate(toAngle: 0, duration: 0.1)]), count: 3))
        }]))
    }

    func flutter(_ from: Spot, _ to: Spot, _ piece: Piece, after delay: TimeInterval) {
        let s = cell * 0.5, b = SKSpriteNode(texture: art.texture(.butterfly(0), s), size: CGSize(width: s, height: s)), flight = 0.95
        b.position = point(from)
        b.zPosition = 85
        b.setScale(0)
        board.addChild(b)
        b.run(.repeatForever(.animate(with: [0, 1, 2, 1].map { art.texture(.butterfly($0), s) }, timePerFrame: 0.06)))
        let path = CGMutablePath(), a = point(from), c = point(to)
        path.move(to: a)
        path.addCurve(to: CGPoint(x: c.x, y: c.y + cell * 0.2), control1: CGPoint(x: a.x - cell, y: a.y + cell * 1.5), control2: CGPoint(x: c.x + cell, y: c.y + cell * 1.4))
        b.run(.sequence([
            .wait(forDuration: delay), .run { [weak self] in self?.host?.fire(.flutter) }, .scale(to: 1, duration: 0.15),
            .follow(path, asOffset: false, orientToPath: false, duration: flight - 0.15).eased(), .wait(forDuration: 0.25),
            .group([.moveBy(x: cell * 2, y: cell * 5, duration: 1).eased(.easeIn), .sequence([.wait(forDuration: 0.6), .fadeOut(withDuration: 0.4)])]), .removeFromParent(),
        ]))
        change(to, to: piece, after: delay + flight, cue: .ready)
    }

    /// The strip of sun by day, a blue hour and bright lamps after dark.
    func updateLight() {
        guard let host, area != .zero else { return }
        let engine = host.engine, now = host.now, column = engine.sunnyColumn(at: now), hasNight = engine.tricks.contains(.sunnyColumn) && column == nil
        let height = cell * CGFloat(rows), middle = origin.y - height / 2
        if column != sunColumn || (column != nil && daylight == nil) {
            sunColumn = column
            daylight?.run(.sequence([.fadeOut(withDuration: 0.8), .removeFromParent()]))
            daylight = nil
            if let column {
                let beam = SKSpriteNode(texture: art.texture(.sunlight(rows: rows), cell), size: CGSize(width: cell * 1.16, height: height + cell * 0.2))
                beam.position = CGPoint(x: origin.x + (CGFloat(column) + 0.5) * cell, y: middle)
                beam.zPosition = -10
                beam.alpha = 0
                beam.run(.sequence([.fadeIn(withDuration: 0.8), .repeatForever(.sequence([.fadeAlpha(to: 0.8, duration: 2.6).eased(), .fadeAlpha(to: 1, duration: 2.6).eased()]))]))
                board.addChild(beam)
                daylight = beam
            }
        }
        if hasNight, night == nil {
            let shade = SKSpriteNode(color: UIColor(red: 0.16, green: 0.2, blue: 0.42, alpha: 1), size: CGSize(width: cell * CGFloat(columns), height: height))
            shade.position = CGPoint(x: area.midX, y: middle)
            shade.zPosition = -15
            shade.alpha = 0.2
            board.addChild(shade)
            night = shade
        } else if !hasNight {
            night?.removeFromParent()
            night = nil
        }
        let lit = Set(shown.keys.filter { engine.isLamp($0) && shown[$0] !== drag?.node })
        for (spot, glow) in lamps where !lit.contains(spot) {
            glow.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
            lamps[spot] = nil
        }
        for spot in lit {
            let reach = cell * (hasNight ? 3.5 : 2.7)
            if let glow = lamps[spot] {
                glow.size = CGSize(width: reach, height: reach)
                continue
            }
            let glow = SKSpriteNode(texture: art.texture(.lamplight, cell), size: CGSize(width: reach, height: reach))
            glow.position = point(spot)
            glow.zPosition = -9
            glow.alpha = 0
            let full: CGFloat = hasNight ? 0.95 : 0.55
            glow.run(.sequence([.fadeAlpha(to: full, duration: 0.3), .repeatForever(.sequence([.fadeAlpha(to: full * 0.8, duration: 1.4).eased(), .fadeAlpha(to: full, duration: 1.4).eased()]))]))
            board.addChild(glow)
            lamps[spot] = glow
        }
    }
}

// MARK: The cat

/// The family's cat on the board: asleep on something soft, or walking about with things to merge.
final class BoardCatNode: SKSpriteNode {
    private let art: BoardArt
    private var act: BoardCat?

    init(art: BoardArt, width: CGFloat) {
        self.art = art
        let t = art.texture(.cat(.sleep, 0), width), ratio = t.size().width > 0 ? t.size().height / t.size().width : 0.92
        super.init(texture: t, color: .clear, size: CGSize(width: width, height: width * ratio))
        zPosition = 60
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func play(_ new: BoardCat) {
        guard new != act else { return }
        act = new
        run(.repeatForever(.animate(with: (0..<new.frames).map { art.texture(.cat(new, $0), size.width) }, timePerFrame: new == .walk ? 0.07 : 0.26)), withKey: "act")
    }

    /// Somebody touched it. It minds a little.
    func stir() { run(.sequence([.scaleX(to: xScale * 1.06, y: 0.94, duration: 0.1), .scaleX(to: xScale, y: 1, duration: 0.2).eased()])) }

    func face(_ p: CGPoint) { xScale = abs(xScale) * (p.x < position.x ? -1 : 1) }
}

extension BoardScene {
    private var bed: CGPoint? {
        guard let nap = host?.engine.state.nap, let spot = host?.engine.state.cells.firstIndex(where: { $0.piece?.id == nap.on }) else { return nil }
        return CGPoint(x: point(spot).x, y: point(spot).y + cell * 0.2)
    }

    /// After a restart or an undo the cat is simply where it should be.
    func resumeCat() {
        guard let host else { return }
        cat?.removeFromParent()
        cat = nil
        if let bed {
            let c = BoardCatNode(art: art, width: cell * 1.15)
            c.position = bed
            c.play(.sleep)
            board.addChild(c)
            cat = c
        } else if host.engine.state.pawsLeft > 0 {
            pawsStart()
        }
    }

    private func cat(from p: CGPoint) -> BoardCatNode {
        if let cat { return cat }
        let c = BoardCatNode(art: art, width: cell * 1.15)
        c.position = p
        board.addChild(c)
        cat = c
        return c
    }

    func catComes() {
        guard let bed else { return }
        let c = cat(from: CGPoint(x: bed.x < size.width / 2 ? -cell : size.width + cell, y: bed.y))
        c.face(bed)
        c.play(.walk)
        c.run(.sequence([.move(to: bed, duration: 1.1), .run { [weak self, weak c] in
            c?.play(.sleep)
            self?.host?.fire(.nap)
        }]))
    }

    func catLeaves() {
        guard let c = cat else { return }
        cat = nil
        let out = CGPoint(x: c.position.x < size.width / 2 ? -cell * 1.5 : size.width + cell * 1.5, y: c.position.y - cell * 0.4)
        c.face(out)
        c.play(.walk)
        c.run(.sequence([.move(to: out, duration: 1.3), .removeFromParent()]))
    }

    // MARK: Helping paws

    func pawsStart() {
        _ = cat(from: CGPoint(x: -cell, y: origin.y - cell * CGFloat(rows)))
        pawsWalk()
    }

    /// The cat walks to a thing, carries it to its twin, and the engine merges them.
    private func pawsWalk() {
        guard let host, let c = cat, host.engine.state.pawsLeft > 0 else { return }
        guard let pair = host.engine.nextPawsMerge else { return host.send(.stopPaws) }
        // Whatever she's holding is hers.
        if drag?.spot == pair.from || drag?.spot == pair.to {
            return c.run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in self?.pawsWalk() }]), withKey: "walk")
        }
        let a = point(pair.from), b = point(pair.to), speed = cell * 13
        func stroll(_ from: CGPoint, _ to: CGPoint) -> TimeInterval { max(0.1, min(0.34, hypot(to.x - from.x, to.y - from.y) / speed)) }
        c.face(a)
        c.play(.walk)
        c.run(.sequence([
            .move(to: CGPoint(x: a.x, y: a.y + cell * 0.2), duration: stroll(c.position, a)).eased(),
            .run { [weak self, weak c] in
                guard let self, let host = self.host, let c else { return }
                // She may have moved things meanwhile.
                guard let now = host.engine.nextPawsMerge, now == pair, drag?.spot != pair.from, drag?.spot != pair.to else { return pawsWalk() }
                c.face(b)
                shown[pair.from]?.zPosition = 55
                shown[pair.from]?.run(.move(to: b, duration: stroll(a, b)).eased())
                c.run(.sequence([.move(to: CGPoint(x: b.x, y: b.y + cell * 0.2), duration: stroll(a, b)).eased(), .run { [weak self] in
                    self?.host?.send(.pawsStep)
                    self?.board.run(.sequence([.wait(forDuration: 0.14), .run { [weak self] in self?.pawsWalk() }]), withKey: "paws")
                }]), withKey: "walk")
            },
        ]), withKey: "walk")
    }

    func pawsStop() {
        board.removeAction(forKey: "paws")
        cat?.removeAction(forKey: "walk")
        if host?.engine.state.nap == nil { catLeaves() } else { resumeCat() }
    }

    // MARK: The toy train

    private var trainTime: TimeInterval { 1.1 }

    func trainReaches(_ spot: Spot, after start: TimeInterval) -> TimeInterval { start + trainTime * (Double(spot % columns) + 1) / Double(columns + 1) }

    func sendTrain(from spot: Spot, along row: Int) {
        guard let node = shown.removeValue(forKey: spot) else { return }
        host?.fire(.train)
        let y = point(row * columns).y, w = cell * CGFloat(columns)
        node.zPosition = 58
        node.calm()
        node.run(.sequence([
            .group([.scale(to: 1.2, duration: 0.1), .move(to: CGPoint(x: origin.x - cell * 0.5, y: y), duration: 0.2).eased(.easeIn)]),
            .move(to: CGPoint(x: origin.x + w + cell * 0.5, y: y), duration: trainTime), .fadeOut(withDuration: 0.1), .removeFromParent(),
        ]))
        for i in 0..<9 {
            let puff = SKSpriteNode(texture: art.texture(.petal, 24), size: CGSize(width: cell * 0.3, height: cell * 0.3))
            puff.color = .white
            puff.colorBlendFactor = 1
            puff.position = CGPoint(x: origin.x + w * CGFloat(i) / 8, y: y + cell * 0.4)
            puff.zPosition = 57
            puff.alpha = 0
            board.addChild(puff)
            puff.run(.sequence([.wait(forDuration: 0.2 + trainTime * Double(i) / 8), .fadeAlpha(to: 0.9, duration: 0), .group([.moveBy(x: 0, y: cell * 0.6, duration: 0.7), .scale(to: 2, duration: 0.7), .fadeOut(withDuration: 0.7)]), .removeFromParent()]))
        }
    }

    // MARK: The ladybug and her free taps

    func ladybugArrives() {
        guard bug == nil, let host else { return }
        let target = point(host.engine.state.cells.indices.filter { host.engine.state.cells[$0].cover == .open }.randomElement() ?? 31)
        let end = CGPoint(x: target.x + cell * 0.25, y: target.y + cell * 0.25), s = cell * 0.78
        let node = SKSpriteNode(texture: art.texture(.ladybug(open: 10, frame: 0), s), size: CGSize(width: s, height: s))
        node.position = CGPoint(x: -cell, y: size.height * 0.8)
        node.zPosition = 90
        bug = node
        board.addChild(node)
        let path = CGMutablePath()
        path.move(to: node.position)
        path.addCurve(to: end, control1: CGPoint(x: size.width * 0.95, y: size.height * 0.95), control2: CGPoint(x: size.width, y: end.y - cell * 2))
        node.run(.repeatForever(.animate(with: (0..<8).map { art.texture(.ladybug(open: 10, frame: $0), s) }, timePerFrame: 0.05)), withKey: "wings")
        node.run(.sequence([
            .follow(path, asOffset: false, orientToPath: false, duration: 1.7).eased(.easeOut),
            .run { [weak self, weak node] in
                guard let self, let node else { return }
                host.fire(.ladybug)
                node.removeAction(forKey: "wings")
                node.run(.repeatForever(.animate(with: (0..<8).map { self.art.texture(.ladybug(open: 0, frame: $0), s) }, timePerFrame: 0.1)), withKey: "wings")
                say("Catch me!", at: CGPoint(x: min(max(node.position.x, cell * 1.4), size.width - cell * 1.4), y: node.position.y + cell * 0.6), size: 17, .hot)
            },
            .repeatForever(.sequence([.scale(to: 1.16, duration: 0.28).eased(), .scale(to: 1, duration: 0.28).eased(), .rotate(byAngle: 0.3, duration: 0.14), .rotate(byAngle: -0.3, duration: 0.14), .wait(forDuration: 0.5)])),
        ]))
    }

    func freeTapsStart() {
        let p = bug?.position ?? CGPoint(x: area.midX, y: size.height - area.midY)
        bug?.removeFromParent()
        bug = nil
        host?.fire(.freeTaps)
        burst(at: p, count: 40, reach: 3, tones: [UIColor(red: 0.96, green: 0.42, blue: 0.31, alpha: 1), UIColor(red: 1, green: 0.89, blue: 0.48, alpha: 1), .white])
        ring(at: p, scale: 7, tone: UIColor(red: 0.97, green: 0.78, blue: 0.4, alpha: 1))
        shake(4)
        for node in shown.values where node.item.isProducer { node.run(.wiggle) }
        updateGlow()
    }

    /// A golden edge for as long as taps are free.
    func updateGlow() {
        guard let host else { return }
        let free = host.engine.state.freeTaps > 0
        if free, glow == nil {
            let inset = Self.trayInset(cell) * 2
            let s = CGSize(width: cell * CGFloat(columns) + inset, height: cell * CGFloat(rows) + inset)
            let image = UIGraphicsImageRenderer(size: s).image { _ in
                for k in 0..<9 {
                    let path = UIBezierPath(roundedRect: CGRect(origin: .zero, size: s).insetBy(dx: CGFloat(k) * 3 + 2, dy: CGFloat(k) * 3 + 2), cornerRadius: 15)
                    path.lineWidth = 3.4
                    UIColor(red: 1, green: 0.76, blue: 0.26, alpha: 1 - CGFloat(k) * 0.11).setStroke()
                    path.stroke()
                }
            }
            let node = SKSpriteNode(texture: SKTexture(image: image), size: s)
            node.position = CGPoint(x: area.midX, y: size.height - area.midY)
            node.zPosition = 48
            node.run(.repeatForever(.sequence([.fadeAlpha(to: 0.5, duration: 0.5).eased(), .fadeAlpha(to: 1, duration: 0.5).eased()])))
            board.addChild(node)
            glow = node
        } else if !free, let node = glow {
            glow = nil
            node.removeAllActions()
            node.run(.sequence([.fadeOut(withDuration: 0.4), .removeFromParent()]))
        }
    }
}
#endif
