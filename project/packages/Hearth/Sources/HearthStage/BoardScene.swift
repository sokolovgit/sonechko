#if os(iOS)
import HearthCore
import SpriteKit

/// The merge board. It sends actions to the host and animates whatever the engine says happened.
/// It fills the screen, so pieces can fly to and from the controls around the board.
public final class BoardScene: SKScene {
    private struct Drag {
        let spot: Spot
        let node: PieceNode
        let start: CGPoint
        var finger: CGPoint
        var moved = false
        var match: Spot?
    }

    public weak var host: BoardHost?
    let art: BoardArt
    let board = SKNode()
    private let tray = SKNode()
    private var shown: [Spot: PieceNode] = [:]
    private var covers: [Spot: SKSpriteNode] = [:]
    private var bug: SKSpriteNode?
    private var glow: SKSpriteNode?
    private let selection = SKSpriteNode()
    private var drag: Drag?
    private(set) var cell: CGFloat = 50
    private var area = CGRect.zero
    private var origin = CGPoint.zero
    private var lastFrame: TimeInterval = 0
    private var lastSecond = 0
    private var idleSince: TimeInterval = 0
    private var clock: TimeInterval = 0
    private var nextHop: TimeInterval = 0
    /// Which pair was shown last, so the next hint shows another one.
    private var hinted = -1
    private var hasPairs = false
    var liveSparks = 0

    /// How far above the finger a held piece floats.
    private let lift: CGFloat = 26
    private let magnet: CGFloat = 0.78

    private var columns: Int { host?.engine.book.balance.columns ?? 7 }
    private var rows: Int { host?.engine.book.balance.rows ?? 9 }

    public init(art: BoardArt) {
        self.art = art
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(tray)
        addChild(board)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Layout

    /// `rect` is where the tray goes, in view points with the origin at the top left.
    public func layout(in rect: CGRect) {
        guard rect != area, rect.width > 10 else { return }
        area = rect
        rebuild()
    }

    override public func didChangeSize(_ oldSize: CGSize) { if size != oldSize, area != .zero { rebuild() } }

    public static func trayInset(_ cell: CGFloat) -> CGFloat { cell * 0.16 }

    public func point(_ spot: Spot) -> CGPoint {
        CGPoint(x: origin.x + (CGFloat(spot % columns) + 0.5) * cell, y: origin.y - (CGFloat(spot / columns) + 0.5) * cell)
    }

    private func spot(at p: CGPoint) -> Spot? {
        let c = Int(floor((p.x - origin.x) / cell)), r = Int(floor((origin.y - p.y) / cell))
        return (0..<columns).contains(c) && (0..<rows).contains(r) ? r * columns + c : nil
    }

    /// Throws everything away and shows the engine's state as it is.
    public func rebuild() {
        guard let host, area != .zero, size.width > 10 else { return }
        drag = nil
        bug = nil
        glow = nil
        board.removeAllActions()
        board.removeAllChildren()
        tray.removeAllChildren()
        board.position = .zero
        shown = [:]
        covers = [:]
        liveSparks = 0

        cell = min(area.width / (CGFloat(columns) + 0.32), area.height / (CGFloat(rows) + 0.32))
        let w = cell * CGFloat(columns), h = cell * CGFloat(rows)
        origin = CGPoint(x: area.midX - w / 2, y: size.height - area.midY + h / 2)
        let inset = Self.trayInset(cell) * 2
        let base = SKSpriteNode(texture: art.texture(.tray(columns: columns, rows: rows), w + inset), size: CGSize(width: w + inset, height: h + inset))
        base.position = CGPoint(x: area.midX, y: size.height - area.midY)
        base.zPosition = -20
        tray.addChild(base)

        selection.texture = art.texture(.selection, cell)
        selection.size = CGSize(width: cell, height: cell)
        selection.zPosition = 1
        selection.isHidden = true
        selection.removeAllActions()
        selection.run(.repeatForever(.sequence([.scale(to: 1.04, duration: 0.5).eased(), .scale(to: 0.97, duration: 0.5).eased()])))
        board.addChild(selection)

        for (spot, state) in host.engine.state.cells.enumerated() {
            switch state.cover {
            case .covered: addCover(spot)
            case .wrapped:
                if let piece = state.piece { add(piece, at: spot).wrap() }
            case .open:
                if let piece = state.piece { add(piece, at: spot) }
            }
        }
        if host.engine.state.ladybugWaiting { ladybugArrives() }
        markWanted()
    }

    private func addCover(_ spot: Spot) {
        let cover = SKSpriteNode(texture: art.texture(.cover((spot * 13 + spot / columns * 7) % 20), cell), size: CGSize(width: cell, height: cell))
        cover.position = point(spot)
        cover.zPosition = 3 + CGFloat(spot) * 0.01
        covers[spot] = cover
        board.addChild(cover)
    }

    @discardableResult
    private func add(_ piece: Piece, at spot: Spot) -> PieceNode {
        shown[spot]?.removeFromParent()
        let node = PieceNode(piece, host!.engine.book[piece.item], cell: cell, art: art, now: host!.now)
        node.position = point(spot)
        node.zPosition = 5
        shown[spot] = node
        board.addChild(node)
        return node
    }

    /// Fixes anything on screen that doesn't match the engine. Cheap, so it runs after every action.
    private func reconcile() {
        guard let host else { return }
        for (spot, state) in host.engine.state.cells.enumerated() {
            if state.cover == .covered {
                if covers[spot] == nil { addCover(spot) }
                continue
            }
            if let cover = covers.removeValue(forKey: spot) { cover.removeFromParent() }
            guard let piece = state.piece else {
                if let node = shown.removeValue(forKey: spot), node !== drag?.node { node.removeFromParent() }
                continue
            }
            if let node = shown[spot], node.piece.id == piece.id, node.piece.item == piece.item {
                node.refresh(piece, now: host.now)
            } else {
                add(piece, at: spot)
            }
            if state.cover == .wrapped { shown[spot]?.wrap() }
        }
        markWanted()
        hinted = -1
    }

    private func markWanted() {
        guard let host else { return }
        let wanted = host.engine.wanted
        for (spot, node) in shown { node.mark(wanted.contains(node.piece.item) && host.engine.state.cells[spot].cover == .open && node !== drag?.node) }
    }

    // MARK: Touch

    override public func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { if let p = touches.first?.location(in: board) { press(at: p) } }
    override public func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { if let p = touches.first?.location(in: board) { drag(to: p) } }

    /// A finger comes down. Also used by the debug remote to play finger paths.
    public func press(at p: CGPoint) {
        guard drag == nil, let host else { return }
        calmHints()
        if let bug, hypot(bug.position.x - p.x, bug.position.y - p.y) < cell * 0.85 { return host.send(.catchLadybug) }
        guard let spot = spot(at: p) else { return }
        if let cover = covers[spot] {
            cover.run(.wiggle)
            host.selected = spot
            return host.fire(.hover)
        }
        guard let node = shown[spot] else {
            host.selected = nil
            return
        }
        if host.engine.state.cells[spot].cover == .wrapped {
            node.run(.wiggle)
            host.selected = spot
            return host.fire(.hover)
        }
        node.removeAllActions()
        node.zRotation = 0
        node.setScale(1)
        node.alpha = 1
        node.zPosition = 50
        node.position = point(spot)
        node.calm()
        node.body.run(.scale(to: 1.16, duration: 0.08).eased(.easeOut))
        drag = Drag(spot: spot, node: node, start: p, finger: p)
        host.fire(.pickUp)
        showTwins(of: spot)
    }

    /// Twins light up the moment something is touched. With nothing to show, nothing changes.
    private func showTwins(of spot: Spot) {
        guard let engine = host?.engine else { return }
        let twins = Set(shown.keys.filter { engine.canMerge(spot, $0) || engine.canUse(spot, on: $0) })
        guard !twins.isEmpty else { return }
        for (s, node) in shown where s != spot { node.stand(out: twins.contains(s)) }
    }

    public func drag(to p: CGPoint) {
        guard var d = drag, let host else { return }
        d.finger = p
        if !d.moved, hypot(d.finger.x - d.start.x, d.finger.y - d.start.y) > 8 {
            d.moved = true
            host.selected = nil
            d.node.mark(false)
        }
        if d.moved {
            let match = bestMatch(for: d.spot, at: CGPoint(x: d.finger.x, y: d.finger.y + lift))
            if match != d.match {
                if let old = d.match { highlight(old, false) }
                if let match {
                    highlight(match, true)
                    host.fire(.hover)
                }
                d.match = match
            }
        }
        drag = d
    }

    private func bestMatch(for from: Spot, at p: CGPoint) -> Spot? {
        guard let engine = host?.engine else { return nil }
        var best: (Spot, CGFloat)?
        for spot in engine.state.cells.indices {
            let merges = engine.canMerge(from, spot)
            guard merges || engine.canUse(from, on: spot) else { continue }
            let c = point(spot), d = hypot(c.x - p.x, c.y - p.y)
            // Merging wins over feeding when both are close.
            guard d < cell * (merges ? magnet : magnet * 0.8), d < best?.1 ?? .infinity else { continue }
            best = (spot, d)
        }
        return best?.0
    }

    private func highlight(_ spot: Spot, _ on: Bool) {
        guard let node = shown[spot] else { return }
        node.body.run(.scale(to: on ? 1.15 : node.isWrapped ? 0.8 : 1, duration: 0.08).eased(.easeOut), withKey: "highlight")
        if on { ring(at: point(spot), scale: 1.15, tone: UIColor(red: 0.91, green: 0.65, blue: 0.23, alpha: 1)) }
    }

    override public func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { release() }
    override public func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { release() }

    public func release() {
        guard let d = drag, let host else { return }
        drag = nil
        for node in shown.values { node.stand(out: nil) }
        d.node.zRotation = 0
        d.node.zPosition = 5
        guard d.moved else {
            d.node.position = point(d.spot)
            d.node.body.run(.sequence([.scale(to: 1, duration: 0.1), .run { [weak n = d.node] in n?.liven() }]))
            let again = host.selected == d.spot
            host.selected = d.spot
            // Coins and boosters wait for a second tap, so nothing precious is spent by accident.
            let item = d.node.item
            let careful: Bool = switch item.role { case .booster: true; default: false }
            if d.node.piece.isBubble {
                if again { host.send(.popBubble(d.spot)) }
            } else if !item.isPlain, !careful || again {
                host.send(.tap(d.spot))
            }
            return
        }
        if let match = d.match { return host.send(host.engine.canMerge(d.spot, match) ? .merge(from: d.spot, to: match) : .use(from: d.spot, on: match)) }
        d.node.body.run(.sequence([.scale(to: 1, duration: 0.1), .run { [weak n = d.node] in n?.liven() }]))
        let target = spot(at: d.node.position)
        if target == nil, host.dropped(d.spot, at: d.finger) { return }
        if let target, target != d.spot, host.engine.state.cells[target].cover == .open {
            host.send(.move(from: d.spot, to: target))
        } else {
            settle(d.node, to: point(d.spot), 0.2)
            host.fire(.drop)
            markWanted()
        }
    }

    private func settle(_ node: PieceNode, to p: CGPoint, _ duration: TimeInterval) {
        node.zPosition = 20
        node.run(.sequence([.move(to: p, duration: duration).eased(.easeOut), .run { [weak node] in node?.zPosition = 5 }]), withKey: "move")
    }

    // MARK: Playing what happened

    public func play(_ happenings: [Happening]) {
        guard let host, area != .zero else { return }
        idleSince = clock
        var uncovered = 0
        var landing = 0.0 // things caused by a merge wait for it to land
        for h in happenings {
            switch h {
            case let .refused(why, at): refuse(why, at)
            case let .spawned(piece, from, to): spawn(piece, from, to)
            case let .merged(piece, from, to, run, twin):
                merge(piece, from, to, run: run, twin: twin)
                landing = 0.06
            case let .uncovered(spot):
                let delay = landing + 0.09 + 0.07 * Double(uncovered)
                uncovered += 1
                uncover(spot, after: delay)
            case let .moved(from, to):
                if let node = shown.removeValue(forKey: from) {
                    shown[to] = node
                    settle(node, to: point(to), 0.1)
                }
                host.fire(.drop)
            case let .swapped(a, b):
                let first = shown[a], second = shown[b]
                shown[a] = second
                shown[b] = first
                if let first { settle(first, to: point(b), 0.1) }
                if let second { settle(second, to: point(a), 0.2) }
                host.fire(.swap)
            case let .split(spot, into): split(spot, into)
            case let .fed(spot, from, progress, needed): feed(spot, from, progress, needed)
            case let .grew(spot, from, piece): grow(spot, from, piece)
            case let .appeared(piece, spot): appear(piece, spot, after: landing + 0.12)
            case let .bubbled(piece, spot): appear(piece, spot, after: landing + 0.2, cue: .bubble)
            case let .bubbleKept(spot):
                shown[spot]?.popBubble()
                host.fire(.pop)
                burst(at: point(spot), count: 12, reach: 1, tones: foam)
            case let .bubblePopped(spot):
                shown.removeValue(forKey: spot)?.removeFromParent()
                host.fire(.pop)
                burst(at: point(spot), count: 16, reach: 1.2, tones: foam)
            case .unwrapping(let spot, _):
                shown[spot]?.squash()
                host.fire(.unwrap)
            case let .parcelReady(spot):
                shown[spot]?.squash()
                host.fire(.ready)
            case let .producerDrained(spot): puff("Resting", at: spot, .plain, cue: .drain)
            case let .producerReady(spot):
                shown[spot]?.squash()
                ring(at: point(spot), scale: 1.5, tone: UIColor(red: 0.98, green: 0.82, blue: 0.4, alpha: 1))
                host.fire(.ready)
            case let .vanished(spot, _): vanish(spot)
            case let .collected(kind, amount, from):
                if let from {
                    let p = point(from)
                    if let node = shown.removeValue(forKey: from) { pickUpAnimation(node) }
                    host.collected(kind, amount, from: p)
                }
            case let .sold(spot, _, coins):
                if let node = shown.removeValue(forKey: spot) { node.run(.sequence([.group([.scale(to: 0.1, duration: 0.16), .fadeOut(withDuration: 0.16)]), .removeFromParent()])) }
                host.fire(.sell)
                host.collected(.coins, coins, from: point(spot))
            case .undone: goBack()
            case let .stowed(spot, _): fly(spot, to: .storage, cue: .store)
            case let .unstowed(_, spot):
                if let piece = host.engine.state.cells[spot].piece { arrive(piece, spot, from: host.anchor(.storage)) }
            case let .tookFromDoorstep(piece, spot): arrive(piece, spot, from: host.anchor(.doorstep))
            case let .wishGranted(wish, spots): for (i, s) in spots.enumerated() { fly(s, to: .wish(wish.id), after: Double(i) * 0.07) }
            case let .projectDone(project, spots): for (i, s) in spots.enumerated() { fly(s, to: .project(project.id), after: Double(i) * 0.09) }
            case let .discovered(id):
                guard let spot = host.engine.state.cells.firstIndex(where: { $0.cover == .open && $0.piece?.item == id }) else { break }
                run(.sequence([.wait(forDuration: landing + 0.28), .run { [weak self] in self?.announce(at: spot) }]))
            case .ladybugArrived: run(.sequence([.wait(forDuration: 0.5), .run { [weak self] in self?.ladybugArrives() }]))
            case .luckyStarted: luckyStarts()
            case .luckyEnded: host.fire(.luckyEnd)
            default: break
            }
        }
        reconcile()
    }

    private var foam: [UIColor] { [UIColor(red: 0.65, green: 0.83, blue: 0.9, alpha: 1), .white] }

    /// Everything glides back to where it was one step ago.
    private func goBack() {
        guard let host else { return }
        host.fire(.undo)
        var nodes: [Int: PieceNode] = [:]
        for node in shown.values where node !== drag?.node { nodes[node.piece.id] = node }
        shown = [:]
        for (spot, state) in host.engine.state.cells.enumerated() {
            if state.cover == .covered {
                if covers[spot] == nil {
                    addCover(spot)
                    covers[spot]?.setScale(0.7)
                    covers[spot]?.run(.scale(to: 1, duration: 0.16).eased(.easeOut))
                }
                continue
            }
            guard let piece = state.piece else { continue }
            if let node = nodes[piece.id], node.piece.item == piece.item, node.isWrapped == (state.cover == .wrapped) {
                nodes[piece.id] = nil
                shown[spot] = node
                if node.position != point(spot) { settle(node, to: point(spot), 0.16) }
            } else {
                let node = add(piece, at: spot)
                node.setScale(0.5)
                node.run(.scale(to: 1, duration: 0.16).eased(.easeOut))
            }
        }
        for node in nodes.values { node.run(.sequence([.group([.scale(to: 0.3, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()])) }
    }

    private func spawn(_ piece: Piece, _ from: Spot, _ to: Spot) {
        shown[from]?.squash()
        let node = add(piece, at: to)
        host?.fire(.spawn)
        guard from != to else { return node.body.run(.pop(1.2)) }
        let a = point(from), b = point(to)
        node.position = a
        node.zPosition = 45
        node.setScale(0.3)
        node.run(.sequence([
            .group([.arc(from: a, to: b, lift: cell * 0.9, duration: 0.2), .scale(to: 1, duration: 0.16).eased(.easeOut)]),
            .run { [weak self, weak node] in
                guard let self, let node, drag?.node !== node else { return }
                node.zPosition = 5
                node.squash()
            },
        ]), withKey: "spawn")
    }

    private func merge(_ piece: Piece, _ from: Spot, _ to: Spot, run: Int, twin: Spot?) {
        let held = shown.removeValue(forKey: from), target = shown.removeValue(forKey: to)
        let p = point(to), close = 0.05
        held?.zPosition = 50
        held?.run(.sequence([.move(to: p, duration: close).eased(.easeIn), .removeFromParent()]))
        held?.body.run(.scale(to: 0.75, duration: close))
        if let target {
            let wrapped = target.isWrapped
            target.calm()
            target.body.run(.scaleX(to: 1.2, y: 0.8, duration: close))
            target.run(.sequence([.wait(forDuration: close), .removeFromParent()]))
            if wrapped {
                board.run(.sequence([.wait(forDuration: close), .run { [weak self] in self?.throwTissue(at: p) }]))
                host?.fire(.unwrap)
            }
        }
        let node = add(piece, at: to)
        node.isHidden = true
        let tier = node.item.tier, tones = art.sparkTones(for: piece.item)
        let step = CGFloat(min(run, 7)), grand = CGFloat(max(0, tier - 4))
        board.run(.sequence([.wait(forDuration: close), .run { [weak self, weak node] in
            guard let self, let node else { return }
            host?.fire(.merge(run: run, tier: tier))
            node.isHidden = false
            node.calm()
            node.body.setScale(0.35)
            node.body.run(.sequence([.pop(1.22 + 0.05 * step), .run { [weak node] in node?.liven() }]))
            if drag?.node !== node {
                node.zPosition = 30
                node.run(.sequence([.wait(forDuration: 0.35), .run { [weak node] in node?.zPosition = 5 }]), withKey: "drop")
            }
            ring(at: p, scale: 1.5 + 0.22 * step + 0.25 * grand, tone: tones[0])
            burst(at: p, count: 6 + run * 4 + Int(grand) * 4, reach: 0.95 + 0.14 * step + 0.18 * grand, tones: tones)
            if run >= 2 { say("×\(run)", at: CGPoint(x: p.x, y: p.y + cell * 0.55), size: 15 + CGFloat(min(run, 8)) * 2.5, run >= 5 ? .hot : .plain) }
            if run >= 4 { shake(CGFloat(min(run, 8)) * 0.8) } else if tier >= 6 { shake(CGFloat(tier - 4)) }
        }]))
        if let twin { nudge(shown[twin], after: 0.5) }
    }

    /// Something never made before: a little fanfare on the piece itself.
    private func announce(at spot: Spot) {
        let p = point(spot)
        host?.fire(.discover)
        ring(at: p, scale: 2.1, tone: UIColor(red: 1, green: 0.84, blue: 0.43, alpha: 1))
        burst(at: p, count: 9, reach: 1.25, tones: [UIColor(red: 1, green: 0.86, blue: 0.45, alpha: 1), .white])
        say("New!", at: CGPoint(x: min(max(p.x, cell), size.width - cell), y: p.y + cell * 0.72), size: 19, .hot)
    }

    private func throwTissue(at p: CGPoint) {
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

    private func uncover(_ spot: Spot, after delay: TimeInterval) {
        guard let cover = covers.removeValue(forKey: spot), let host else { return }
        let state = host.engine.state.cells[spot]
        if let piece = state.piece {
            let node = add(piece, at: spot)
            if state.cover == .wrapped { node.wrap() }
            node.setScale(0.6)
            node.run(.sequence([.wait(forDuration: delay), .pop(1.1)]))
        }
        cover.zPosition = 40
        cover.run(.sequence([
            .wait(forDuration: delay), .run { [weak self] in self?.host?.fire(.uncover) },
            .group([
                .moveBy(x: .random(in: -16...16), y: cell * 0.85, duration: 0.34).eased(.easeOut), .rotate(byAngle: .random(in: -0.6...0.6), duration: 0.34),
                .scaleX(to: 1.15, y: 0.65, duration: 0.34).eased(), .sequence([.wait(forDuration: 0.14), .fadeOut(withDuration: 0.2)]),
            ]),
            .removeFromParent(),
        ]))
    }

    private func appear(_ piece: Piece, _ spot: Spot, after delay: TimeInterval, cue: Cue = .star) {
        let node = add(piece, at: spot)
        node.setScale(0.01)
        node.run(.sequence([.wait(forDuration: delay), .run { [weak self] in
            guard let self else { return }
            host?.fire(cue)
            burst(at: point(spot), count: 7, reach: 0.8, tones: art.sparkTones(for: piece.item))
        }, .pop(1.25)]), withKey: "spawn")
    }

    private func split(_ spot: Spot, _ into: Spot) {
        guard let host else { return }
        shown.removeValue(forKey: spot)?.removeFromParent()
        shown.removeValue(forKey: into)?.removeFromParent()
        host.fire(.snip)
        for (s, side) in [(spot, CGFloat(-1)), (into, 1)] {
            guard let piece = host.engine.state.cells[s].piece else { continue }
            let node = add(piece, at: s)
            node.position = CGPoint(x: point(spot).x + side * 4, y: point(spot).y)
            settle(node, to: point(s), 0.18)
            node.body.run(.pop(1.2))
        }
        burst(at: point(spot), count: 14, reach: 1.1, tones: [.white, UIColor(red: 0.86, green: 0.52, blue: 0.4, alpha: 1)])
    }

    private func feed(_ spot: Spot, _ from: Spot, _ progress: Int, _ needed: Int) {
        swallow(from, into: spot)
        host?.fire(.feed)
        shown[spot]?.squash()
        say("\(progress)/\(needed)", at: CGPoint(x: point(spot).x, y: point(spot).y + cell * 0.55), size: 16, .good)
    }

    private func grow(_ spot: Spot, _ from: Spot, _ piece: Piece) {
        swallow(from, into: spot)
        shown.removeValue(forKey: spot)?.removeFromParent()
        let node = add(piece, at: spot), p = point(spot)
        node.zPosition = 30
        node.calm()
        node.body.setScale(0.4)
        node.body.run(.sequence([.pop(1.45), .run { [weak node] in
            node?.zPosition = 5
            node?.liven()
        }]))
        host?.fire(.grow)
        ring(at: p, scale: 3, tone: UIColor(red: 1, green: 0.84, blue: 0.43, alpha: 1))
        burst(at: p, count: 30, reach: 2, tones: art.sparkTones(for: piece.item))
        shake(4)
    }

    private func swallow(_ from: Spot, into spot: Spot) {
        guard let node = shown.removeValue(forKey: from) else { return }
        node.zPosition = 50
        node.run(.sequence([.group([.move(to: point(spot), duration: 0.12).eased(.easeIn), .scale(to: 0.3, duration: 0.12)]), .removeFromParent()]))
    }

    private func vanish(_ spot: Spot) {
        guard let node = shown.removeValue(forKey: spot) else { return }
        node.run(.sequence([.group([.scale(to: 1.4, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()]))
    }

    private func pickUpAnimation(_ node: PieceNode) {
        node.zPosition = 60
        node.run(.sequence([.group([.scale(to: 1.5, duration: 0.12).eased(.easeOut), .moveBy(x: 0, y: cell * 0.3, duration: 0.12)]), .group([.scale(to: 0.2, duration: 0.1), .fadeOut(withDuration: 0.1)]), .removeFromParent()]))
    }

    private func fly(_ spot: Spot, to place: BoardAnchor, after delay: TimeInterval = 0, cue: Cue? = nil) {
        guard let host, let node = shown.removeValue(forKey: spot) else { return }
        if let cue { host.fire(cue) }
        node.removeAllActions()
        node.mark(false)
        node.calm()
        node.zPosition = 80
        node.run(.sequence([
            .wait(forDuration: delay),
            .group([.arc(from: node.position, to: host.anchor(place), lift: cell * 1.1, duration: 0.36), .sequence([.scale(to: 1.3, duration: 0.14).eased(.easeOut), .scale(to: 0.7, duration: 0.22)])]),
            .removeFromParent(),
        ]))
    }

    private func arrive(_ piece: Piece, _ spot: Spot, from start: CGPoint) {
        let node = add(piece, at: spot)
        node.position = start
        node.zPosition = 60
        node.setScale(0.5)
        host?.fire(.spawn)
        node.run(.sequence([
            .group([.arc(from: start, to: point(spot), lift: cell * 0.7, duration: 0.28), .scale(to: 1, duration: 0.24)]),
            .run { [weak self, weak node] in
                guard let self, let node, drag?.node !== node else { return }
                node.zPosition = 5
                node.squash()
                host?.fire(.drop)
            },
        ]), withKey: "spawn")
    }

    private func refuse(_ why: Refusal, _ at: Spot?) {
        host?.fire(.refuse)
        guard let at, let node = shown[at] else { return }
        node.position = point(at)
        node.run(.wiggle)
        let text: String? = switch why {
        case .noRoom: "No room"
        case .noEnergy: "Out of sunshine"
        case .resting: "Still resting"
        case .cantAfford: "Not enough yet"
        case .storageFull: "The cupboard is full"
        default: nil
        }
        if let text { puff(text, at: at, .warning, cue: nil) }
    }

    private func puff(_ text: String, at spot: Spot, _ tone: BoardTone, cue: Cue?) {
        if let cue { host?.fire(cue) }
        let p = point(spot), margin = cell * 1.3
        say(text, at: CGPoint(x: min(max(p.x, margin), size.width - margin), y: p.y + cell * 0.55), size: 16, tone)
    }

    // MARK: Hints

    private func nudge(_ node: PieceNode?, after delay: TimeInterval) {
        guard let node else { return }
        node.run(.sequence([
            .wait(forDuration: delay),
            .repeat(.sequence([.rotate(toAngle: 0.11, duration: 0.06), .rotate(toAngle: -0.11, duration: 0.12), .rotate(toAngle: 0, duration: 0.06), .wait(forDuration: 0.75)]), count: 4),
        ]), withKey: "hint")
    }

    private func calmHints() {
        idleSince = clock
        for node in shown.values where node.action(forKey: "hint") != nil {
            node.removeAction(forKey: "hint")
            node.zRotation = 0
        }
    }

    /// Two quick hops towards each other. Each call shows the next pair, the most useful first.
    public func hintAtPair(glowing: Bool = false) {
        guard let pairs = host?.engine.pairs, !pairs.isEmpty else { return wave() }
        hinted = (hinted + 1) % pairs.count
        guard let first = shown[pairs[hinted].from], let second = shown[pairs[hinted].to] else { return }
        for (node, other) in [(first, second), (second, first)] {
            let dx = other.position.x - node.position.x, dy = other.position.y - node.position.y, d = max(1, hypot(dx, dy))
            let lean = CGVector(dx: dx / d * cell * 0.13, dy: dy / d * cell * 0.13 + cell * 0.1)
            let hop = SKAction.sequence([.move(by: lean, duration: 0.1).eased(.easeOut), .move(by: CGVector(dx: -lean.dx, dy: -lean.dy), duration: 0.14).eased(.easeIn)])
            node.run(.sequence([hop, hop]), withKey: "hint")
            guard glowing else { continue }
            node.stand(out: true)
            run(.sequence([.wait(forDuration: 1.5), .run { [weak self, weak node] in if self?.drag == nil { node?.stand(out: nil) } }]))
        }
    }

    /// Nothing to merge: the producers wave, because that's where new things come from.
    private func wave() {
        let awake = shown.filter { $0.value.item.isProducer && host?.engine.piece(at: $0.key)?.readyAt == nil }.sorted { $0.key < $1.key }
        for (i, entry) in awake.enumerated() { entry.value.run(.sequence([.wait(forDuration: Double(i) * 0.09), .run { [weak n = entry.value] in n?.squash() }])) }
    }

    // MARK: The lucky minute

    private func ladybugArrives() {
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

    private func luckyStarts() {
        let p = bug?.position ?? CGPoint(x: area.midX, y: size.height - area.midY)
        bug?.removeFromParent()
        bug = nil
        host?.fire(.luckyStart)
        burst(at: p, count: 40, reach: 3, tones: [UIColor(red: 0.96, green: 0.42, blue: 0.31, alpha: 1), UIColor(red: 1, green: 0.89, blue: 0.48, alpha: 1), .white])
        ring(at: p, scale: 7, tone: UIColor(red: 0.97, green: 0.78, blue: 0.4, alpha: 1))
        shake(4)
        for node in shown.values where node.item.isProducer { node.run(.wiggle) }
    }

    private func updateGlow() {
        guard let host else { return }
        let lucky = host.engine.isLucky(at: host.now)
        if lucky, glow == nil {
            let inset = Self.trayInset(cell) * 2
            let s = CGSize(width: cell * CGFloat(columns) + inset, height: cell * CGFloat(rows) + inset)
            let image = UIGraphicsImageRenderer(size: s).image { r in
                for k in 0..<9 {
                    let path = UIBezierPath(roundedRect: CGRect(origin: .zero, size: s).insetBy(dx: CGFloat(k) * 3 + 2, dy: CGFloat(k) * 3 + 2), cornerRadius: 15)
                    path.lineWidth = 3.4
                    UIColor(red: 1, green: 0.76, blue: 0.26, alpha: 1 - CGFloat(k) * 0.11).setStroke()
                    path.stroke()
                }
                _ = r
            }
            let node = SKSpriteNode(texture: SKTexture(image: image), size: s)
            node.position = CGPoint(x: area.midX, y: size.height - area.midY)
            node.zPosition = 48
            node.run(.repeatForever(.sequence([.fadeAlpha(to: 0.5, duration: 0.5).eased(), .fadeAlpha(to: 1, duration: 0.5).eased()])))
            board.addChild(node)
            glow = node
        } else if !lucky, let node = glow {
            glow = nil
            node.removeAllActions()
            node.run(.sequence([.fadeOut(withDuration: 0.4), .removeFromParent()]))
        }
    }

    // MARK: Frame

    override public func update(_ now: TimeInterval) {
        let dt = lastFrame == 0 ? 1 / 120 : min(now - lastFrame, 1 / 20)
        lastFrame = now
        clock = now
        if idleSince == 0 { idleSince = now }
        guard let host else { return }

        if let d = drag, d.moved {
            let held = CGPoint(x: d.finger.x, y: d.finger.y + lift)
            let goal = d.match.map { m in CGPoint(x: held.x * 0.55 + point(m).x * 0.45, y: held.y * 0.55 + point(m).y * 0.45) } ?? held
            let k = 1 - exp(-dt * 42), dx = (goal.x - d.node.position.x) * k
            d.node.position = CGPoint(x: d.node.position.x + dx, y: d.node.position.y + (goal.y - d.node.position.y) * k)
            let tilt = max(-0.22, min(0.22, -dx * 0.03))
            d.node.zRotation += (tilt - d.node.zRotation) * (1 - exp(-dt * 16))
        }
        if Int(now * 4) != lastSecond {
            lastSecond = Int(now * 4)
            let time = host.now
            for node in shown.values { node.updateDial(now: time) }
            updateGlow()
        }
        // One small sign of life at a time, and none while there's a pair to notice.
        if now > nextHop {
            nextHop = now + .random(in: 4...6)
            hasPairs = !host.engine.pairs.isEmpty
            if !hasPairs, drag == nil, let node = shown.values.filter({ !$0.item.isProducer && !$0.isWrapped && !$0.hasActions() && !$0.body.hasActions() }).randomElement() { node.body.run(.fidget) }
        }
        if drag == nil, now - idleSince > 4 {
            idleSince = now + 1
            if !UIAccessibility.isReduceMotionEnabled, !host.engine.pairs.isEmpty { hintAtPair() }
        }
        if let spot = host.selected, host.engine.state.cells.indices.contains(spot), host.engine.state.cells[spot].piece != nil || covers[spot] != nil, drag?.moved != true {
            selection.isHidden = false
            selection.position = point(spot)
        } else {
            selection.isHidden = true
        }
    }
}

// MARK: Effects

extension BoardScene {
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

    func ring(at p: CGPoint, scale: CGFloat, tone: UIColor) {
        let ring = SKSpriteNode(texture: art.texture(.ring, cell), size: CGSize(width: cell, height: cell))
        ring.color = tone
        ring.colorBlendFactor = 1
        ring.position = p
        ring.zPosition = 4
        ring.setScale(0.5)
        board.addChild(ring)
        ring.run(.sequence([.group([.scale(to: scale, duration: 0.34).eased(.easeOut), .fadeOut(withDuration: 0.34)]), .removeFromParent()]))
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
        let label = SKLabelNode(attributedText: art.label(text, size: size, tone: tone))
        label.verticalAlignmentMode = .center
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
