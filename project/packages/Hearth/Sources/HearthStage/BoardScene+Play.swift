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
            case let .earned(kind, amount, from): if let from { host.collected(kind, amount, from: point(from), after: 0) }
            case let .gotBooster(booster, from): if let from { host.gained(booster, from: point(from)) }
            case let .sold(spot, _, coins): sell(spot, coins)
            case .undone: goBack()
            case let .stowed(spot, _): fly(spot, to: .storage, cue: .store)
            case let .wentHome(spot, _): fly(spot, to: .home, cue: .store)
            case let .unstowed(piece, _, spot): arrive(piece, spot, from: host.anchor(.storage))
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

    /// Turns into coins where it lies, once it has landed. A piece that no producer can use does that by itself.
    private func sell(_ spot: Spot, _ coins: Int) {
        guard let host else { return }
        let node = shown.removeValue(forKey: spot), lands = node?.lands ?? 0, wait = lands > clock ? lands - clock + 0.02 : 0
        node?.run(.sequence([.wait(forDuration: wait), .group([.scale(to: 0.1, duration: 0.16), .fadeOut(withDuration: 0.16)]), .removeFromParent()]))
        host.collected(.coins, coins, from: point(spot), after: wait)
        guard wait > 0 else { return host.fire(.sell) }
        run(.sequence([.wait(forDuration: wait), .run { [weak self] in self?.host?.fire(.sell) }]))
    }

    private func vanish(_ spot: Spot) {
        guard let node = shown.removeValue(forKey: spot) else { return }
        node.run(.sequence([.group([.scale(to: 1.4, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()]))
    }

    private func fly(_ spot: Spot, to place: BoardAnchor, after delay: TimeInterval = 0, cue: Cue? = nil) {
        guard let host, shown[spot] != nil else { return }
        if let cue { host.fire(cue) }
        sendOff(spot, to: host.anchor(place), after: delay)
    }

    private func refuse(_ why: Refusal, _ at: Spot?) {
        if why == .noRoom { return full(at) }
        // Without a spot it wasn't the board that said no, and the host answers.
        guard let at else { return }
        if why == .stillClosed, shown[at]?.item.isParcel == true { return closed(at) }
        host?.fire(.refuse)
        guard let node = shown[at] else { return }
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
        if let at { shown[at]?.squash() }
        if fresh { host?.fire(.full) }
        // The twins hop once the quick taps have stopped, because a touch stops a hop.
        guard fresh || action(forKey: "room") != nil else { return }
        run(.sequence([.wait(forDuration: 0.35), .run { [weak self] in self?.showRoom(near: at) }]), withKey: "room")
    }

    /// Twins from the family of what was tapped come first, the smallest first, and never what somebody waits for.
    /// With nothing to merge, what was tapped says what else makes room.
    private func showRoom(near at: Spot?) {
        guard let host else { return }
        let engine = host.engine, wanted = engine.wanted, families = at.flatMap { engine.piece(at: $0) }.map { engine.families(of: $0) } ?? []
        let spare = engine.pairs.filter { engine.item(at: $0.from).map { $0.isGood && !wanted.contains($0.id) && !engine.isForSupper($0) } ?? false }
        func smaller(_ a: (from: Spot, to: Spot), _ b: (from: Spot, to: Spot)) -> Bool { (engine.item(at: a.from)!.tier, a.from) < (engine.item(at: b.from)!.tier, b.from) }
        guard let pair = spare.filter({ families.contains(engine.item(at: $0.from)!.chain) }).min(by: smaller) ?? spare.min(by: smaller) ?? engine.pairs.first else {
            if let at, shown[at] != nil, let line = host.wayOut { puff(line, at: at, .plain, cue: nil) }
            return
        }
        hop(pair, glowing: true)
    }

    /// A parcel that isn't warm yet shows where merges would warm it.
    private func closed(_ at: Spot) {
        shown[at]?.squash()
        guard mayAnswer(.stillClosed), let engine = host?.engine else { return }
        host?.fire(.cold)
        ring(at: point(at), scale: 1.35, tone: amber)
        for (i, n) in engine.neighbours(at).filter({ engine.state.cells[$0].shows }).enumerated() { ring(at: point(n), scale: 1.15, tone: amber, after: 0.08 + 0.05 * Double(i)) }
        puff("Merge beside it", at: at, .plain, cue: nil)
    }

    // MARK: Hints

    func calmHints() {
        idleSince = clock
        stopHints()
    }

    /// Each call shows the next pair, the most useful first.
    public func hintAtPair(glowing: Bool = false) {
        guard let pairs = host?.engine.pairs, !pairs.isEmpty else { return wave() }
        hinted = (hinted + 1) % pairs.count
        hop(pairs[hinted], glowing: glowing)
    }

    /// Nothing to merge: the producers wave, because that's where new things come from.
    private func wave() {
        for (i, entry) in shown.filter({ $0.value.item.isProducer }).sorted(by: { $0.key < $1.key }).enumerated() { entry.value.run(.sequence([.wait(forDuration: Double(i) * 0.09), .run { [weak n = entry.value] in n?.squash() }])) }
    }
}
#endif
