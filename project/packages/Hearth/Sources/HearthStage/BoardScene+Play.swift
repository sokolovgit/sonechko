#if os(iOS)
import HearthCore
import SpriteKit

// MARK: Playing what happened

extension BoardScene {
    public func play(_ happenings: [Happening]) {
        guard let host, area != .zero else { return }
        idleSince = clock
        var boxes = 0
        var landing = 0.0 // things caused by a merge wait for it to land
        var warmed = 0.0 // things woken by warmth wait for it to arrive
        var train: (row: Int, start: TimeInterval)?
        var giver: BoardAnchor = .home
        for h in happenings {
            switch h {
            case let .refused(why, at): refuse(why, at)
            case let .spawned(piece, from, to): spawn(piece, from, to)
            case let .merged(piece, from, to, run, twin):
                let delay = train.map { trainReaches(to, after: $0.start) } ?? 0
                merge(piece, from, to, run: run, twin: twin, after: delay)
                landing = delay + 0.06
            case let .warmed(spot, _, _, from):
                warming.insert(spot)
                sendWarmth(from: from, to: spot, after: landing)
                warmed = landing + 0.2
            case let .uncovered(spot):
                let delay = max(landing, warmed) + 0.09 + 0.07 * Double(boxes)
                boxes += 1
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
            case let .raised(spot, piece):
                change(spot, to: piece, after: 0, cue: .ready)
            case let .fed(spot, from): feed(spot, from)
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
            case let .parcelOpened(spot): wake(spot, after: warmed, cue: .unwrap)
            case let .warmedUp(spot):
                wake(spot, after: warmed, cue: .ready)
                puff("Free taps!", at: spot, .good, cue: nil)
            case let .clockStruck(spot): strike(spot, after: warmed)
            case .napStarted: run(.sequence([.wait(forDuration: warmed), .run { [weak self] in self?.catComes() }]))
            case let .napEnded(spot):
                if let spot, let box = shown.removeValue(forKey: spot) { box.run(.sequence([.group([.scaleX(to: 1.2, y: 0.1, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent()])) }
                catLeaves()
            case let .trainLeft(spot, row):
                train = (row, 0.2)
                sendTrain(from: spot, along: row)
            case .pawsStarted: pawsStart()
            case .pawsStopped: pawsStop()
            case let .vanished(spot, _): vanish(spot)
            case let .earned(kind, amount, from): if let from { host.collected(kind, amount, from: point(from)) }
            case let .gotBooster(booster, from): if let from { host.gained(booster, from: point(from)) }
            case let .sold(spot, _, coins):
                if let node = shown.removeValue(forKey: spot) { node.run(.sequence([.group([.scale(to: 0.1, duration: 0.16), .fadeOut(withDuration: 0.16)]), .removeFromParent()])) }
                host.fire(.sell)
                host.collected(.coins, coins, from: point(spot))
            case .undone: goBack()
            case let .stowed(spot, _): fly(spot, to: .storage, cue: .store)
            case let .wentHome(spot, _): fly(spot, to: .home, cue: .store)
            case let .unstowed(_, spot):
                if let piece = host.engine.state.cells[spot].piece { arrive(piece, spot, from: host.anchor(.storage)) }
            case let .tookFromDoorstep(piece, spot): arrive(piece, spot, from: host.anchor(.doorstep))
            case let .wishGranted(wish, spots):
                giver = .wish(wish.id)
                for (i, s) in spots.enumerated() { fly(s, to: giver, after: Double(i) * 0.07) }
            case let .thanked(piece, _, spot): arrive(piece, spot, from: host.anchor(giver), after: 0.42)
            case let .handedIn(project, _, spots): for (i, s) in spots.enumerated() { fly(s, to: .project(project.id), after: Double(i) * 0.09) }
            case let .projectDone(project, spots): for (i, s) in spots.enumerated() { fly(s, to: .project(project.id), after: Double(i) * 0.09) }
            case let .served(_, _, spots): for (i, s) in spots.enumerated() { fly(s, to: .table, after: Double(i) * 0.07) }
            case let .discovered(id):
                guard let spot = host.engine.state.cells.firstIndex(where: { $0.cover == .open && $0.piece?.item == id }) else { break }
                run(.sequence([.wait(forDuration: landing + 0.28), .run { [weak self] in self?.announce(at: spot) }]))
            case .ladybugArrived: run(.sequence([.wait(forDuration: 0.5), .run { [weak self] in self?.ladybugArrives() }]))
            case .freeTapsStarted: freeTapsStart()
            case .freeTapsEnded: host.fire(.freeTapsEnd)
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
            guard state.shows else {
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
        resumeCat()
    }

    private func spawn(_ piece: Piece, _ from: Spot, _ to: Spot) {
        shown[from]?.squash()
        let node = add(piece, at: to)
        node.lands = clock + 0.2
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

    private func merge(_ piece: Piece, _ from: Spot, _ to: Spot, run: Int, twin: Spot?, after delay: TimeInterval) {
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
                host?.fire(.unwrap)
            }
        }
        let node = add(piece, at: to)
        node.isHidden = true
        let tier = node.item.tier, tones = art.sparkTones(for: piece.item)
        let step = CGFloat(min(run, 7)), grand = CGFloat(min(6, max(0, tier - 4)))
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
            if run >= 4 { shake(CGFloat(min(run, 8)) * 0.8) } else if tier >= 6 { shake(grand) }
        }]))
        if let twin { nudge(shown[twin], after: close + 0.45) }
    }

    /// Something never made before: a little fanfare on the piece itself.
    private func announce(at spot: Spot) {
        let p = point(spot)
        host?.fire(.discover)
        ring(at: p, scale: 2.1, tone: gold)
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
        node.lands = clock + delay + 0.34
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

    /// A thing turns into a better one where it stands.
    func change(_ spot: Spot, to piece: Piece, after delay: TimeInterval, cue: Cue) {
        shown.removeValue(forKey: spot).map { old in old.run(.sequence([.wait(forDuration: delay), .removeFromParent()])) }
        let node = add(piece, at: spot), p = point(spot)
        node.isHidden = true
        board.run(.sequence([.wait(forDuration: delay), .run { [weak self, weak node] in
            guard let self, let node else { return }
            host?.fire(cue)
            node.isHidden = false
            node.body.setScale(0.5)
            node.body.run(.pop(1.35))
            ring(at: p, scale: 2, tone: gold)
            burst(at: p, count: 14, reach: 1.2, tones: art.sparkTones(for: piece.item))
        }]))
    }

    private func feed(_ spot: Spot, _ from: Spot) {
        let arrives = swallow(from, into: spot), producer = shown[spot]
        feeding[spot] = arrives
        board.run(.sequence([.wait(forDuration: arrives), .run { [weak self, weak producer] in
            guard let self else { return }
            host?.fire(.feed)
            producer?.squash()
            burst(at: CGPoint(x: point(spot).x, y: point(spot).y - cell * 0.36), count: 10, reach: 0.9, tones: [gold, .white])
        }]))
    }

    /// The new look shows when the last piece gets there.
    private func grow(_ spot: Spot, _ from: Spot, _ piece: Piece) {
        let arrives = from != spot ? swallow(from, into: spot) : 0
        shown.removeValue(forKey: spot).map { old in old.run(.sequence([.wait(forDuration: arrives), .removeFromParent()])) }
        let node = add(piece, at: spot), p = point(spot)
        node.isHidden = arrives > 0
        node.zPosition = 30
        node.calm()
        node.body.setScale(0.4)
        board.run(.sequence([.wait(forDuration: arrives), .run { [weak self, weak node] in
            guard let self, let node else { return }
            node.isHidden = false
            node.body.run(.sequence([.pop(1.45), .run { [weak node] in
                node?.zPosition = 5
                node?.liven()
            }]))
            host?.fire(.grow)
            ring(at: p, scale: 3, tone: gold)
            burst(at: p, count: 30, reach: 2, tones: art.sparkTones(for: piece.item))
            shake(4)
        }]))
    }

    /// The piece hops into its producer, once it has landed if it's still flying in. Says how long until it gets there.
    @discardableResult
    private func swallow(_ from: Spot, into spot: Spot) -> TimeInterval {
        guard let node = shown.removeValue(forKey: from) else { return 0 }
        let wait = node.lands > clock ? node.lands - clock + 0.02 : 0
        node.run(.sequence([
            .wait(forDuration: wait), .run { [weak node] in node?.zPosition = 50 },
            .group([.move(to: point(spot), duration: 0.12).eased(.easeIn), .scale(to: 0.3, duration: 0.12)]), .removeFromParent(),
        ]))
        return wait + 0.12
    }

    private func vanish(_ spot: Spot) {
        guard let node = shown.removeValue(forKey: spot) else { return }
        node.run(.sequence([.group([.scale(to: 1.4, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()]))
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

    private func arrive(_ piece: Piece, _ spot: Spot, from start: CGPoint, after delay: TimeInterval = 0) {
        let node = add(piece, at: spot)
        node.lands = clock + delay + 0.28
        node.position = start
        node.zPosition = 60
        node.setScale(delay > 0 ? 0 : 0.5)
        if delay == 0 { host?.fire(.spawn) }
        node.run(.sequence([
            .wait(forDuration: delay),
            .run { [weak self, weak node] in
                guard delay > 0 else { return }
                node?.setScale(0.5)
                self?.host?.fire(.spawn)
            },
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
        if why == .noRoom { return full(at) }
        if why == .stillClosed, let at, shown[at]?.item.isParcel == true { return closed(at) }
        host?.fire(.refuse)
        guard let at, let node = shown[at] else { return }
        node.position = point(at)
        node.run(.wiggle)
        let text: String? = switch why {
        case .noEnergy: "Out of sunshine"
        case .stillClosed: "Not in season"
        case .cantAfford: "Not enough yet"
        case .storageFull: "The cupboard is full"
        default: nil
        }
        if let text { puff(text, at: at, .warning, cue: nil) }
    }

    /// Only now and then, because late taps come a few a second.
    private func mayAnswer(_ why: Refusal) -> Bool {
        guard clock - answered[why, default: -.infinity] >= 1.5 else { return false }
        answered[why] = clock
        return true
    }

    /// A full board answers softly: whatever was tapped bumps, and two twins show where room can be made.
    private func full(_ at: Spot?) {
        let fresh = mayAnswer(.noRoom)
        if fresh {
            host?.fire(.full)
            if let at { shown[at]?.squash() }
        }
        // The twins hop once the quick taps have stopped, because a touch stops a hop.
        guard fresh || action(forKey: "room") != nil else { return }
        run(.sequence([.wait(forDuration: 0.35), .run { [weak self] in self?.showRoom(near: at) }]), withKey: "room")
    }

    /// Twins from the family of what was tapped come first, the smallest first, and never what somebody waits for.
    private func showRoom(near at: Spot?) {
        guard let engine = host?.engine else { return }
        let wanted = engine.wanted, families = at.flatMap { engine.piece(at: $0) }.map { engine.families(of: $0) } ?? []
        let spare = engine.pairs.filter { engine.item(at: $0.from).map { $0.isGood && !wanted.contains($0.id) && !engine.isForSupper($0) } ?? false }
        func smaller(_ a: (from: Spot, to: Spot), _ b: (from: Spot, to: Spot)) -> Bool { (engine.item(at: a.from)!.tier, a.from) < (engine.item(at: b.from)!.tier, b.from) }
        guard let pair = spare.filter({ families.contains(engine.item(at: $0.from)!.chain) }).min(by: smaller) ?? spare.min(by: smaller) ?? engine.pairs.first else { return }
        hop(pair, glowing: true)
    }

    /// A parcel that isn't warm yet shows where merges would warm it.
    private func closed(_ at: Spot) {
        guard mayAnswer(.stillClosed), let engine = host?.engine else { return }
        ring(at: point(at), scale: 1.35, tone: amber)
        for (i, n) in engine.neighbours(at).filter({ engine.state.cells[$0].shows }).enumerated() { ring(at: point(n), scale: 1.15, tone: amber, after: 0.08 + 0.05 * Double(i)) }
        puff("Merge beside it", at: at, .plain, cue: nil)
    }

    func puff(_ text: String, at spot: Spot, _ tone: BoardTone, cue: Cue?) {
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

    func calmHints() {
        idleSince = clock
        for (spot, node) in shown where node.action(forKey: "hint") != nil {
            node.removeAction(forKey: "hint")
            node.zRotation = 0
            // A hop that's cut short would leave it beside its cell.
            node.position = point(spot)
        }
    }

    /// Two quick hops towards each other. Each call shows the next pair, the most useful first.
    public func hintAtPair(glowing: Bool = false) {
        guard let pairs = host?.engine.pairs, !pairs.isEmpty else { return wave() }
        hinted = (hinted + 1) % pairs.count
        hop(pairs[hinted], glowing: glowing)
    }

    private func hop(_ pair: (from: Spot, to: Spot), glowing: Bool) {
        guard let first = shown[pair.from], let second = shown[pair.to] else { return }
        // A hop starts from the cell, even if the last one is still going on.
        for (spot, node) in [(pair.from, first), (pair.to, second)] where node.action(forKey: "hint") != nil {
            node.removeAction(forKey: "hint")
            node.position = point(spot)
        }
        for (node, other) in [(first, second), (second, first)] {
            let dx = other.position.x - node.position.x, dy = other.position.y - node.position.y, d = max(1, hypot(dx, dy))
            let lean = CGVector(dx: dx / d * cell * 0.13, dy: dy / d * cell * 0.13 + cell * 0.1)
            let jump = SKAction.sequence([.move(by: lean, duration: 0.1).eased(.easeOut), .move(by: CGVector(dx: -lean.dx, dy: -lean.dy), duration: 0.14).eased(.easeIn)])
            node.run(.sequence([jump, jump]), withKey: "hint")
            guard glowing else { continue }
            node.stand(out: true)
            run(.sequence([.wait(forDuration: 1.5), .run { [weak self, weak node] in if self?.drag == nil { node?.stand(out: nil) } }]))
        }
    }

    /// Nothing to merge: the producers wave, because that's where new things come from.
    private func wave() {
        for (i, entry) in shown.filter({ $0.value.item.isProducer }).sorted(by: { $0.key < $1.key }).enumerated() { entry.value.run(.sequence([.wait(forDuration: Double(i) * 0.09), .run { [weak n = entry.value] in n?.squash() }])) }
    }
}
#endif
