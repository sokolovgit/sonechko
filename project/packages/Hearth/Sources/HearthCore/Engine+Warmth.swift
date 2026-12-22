import Foundation

/// Every merge warms the cells beside it, and warmth opens presents. Merges are the only clock.
extension Engine {
    /// A thing that hands warmth on to its neighbours.
    public func isLamp(_ spot: Spot) -> Bool {
        guard let item = item(at: spot), !(piece(at: spot)!.isBubble) else { return false }
        return tricks.contains { if case let .passesOn(chain, from) = $0 { chain == item.chain && item.tier >= from } else { false } }
    }

    // MARK: Rings

    /// The chapter that unpacks this cell.
    public func chapterOpening(_ spot: Spot) -> Int { rules.rowsByChapter.firstIndex { spot / rules.columns >= rules.rows - $0 } ?? rules.rowsByChapter.count }

    /// Warmth a box takes before it opens.
    var boxRing: Int { rules.boxRings[min(state.chapter, rules.boxRings.count - 1)] }

    public func warmth(at spot: Spot) -> Int { state.cells[spot].cover == .covered ? state.cells[spot].warmth : state.cells[spot].piece?.warmth ?? 0 }

    /// How much warmth the thing at `spot` takes until something happens, or nil if nothing would.
    public func ring(at spot: Spot) -> Int? {
        switch state.cells[spot].cover {
        case .covered: return boxRing > 0 ? boxRing : nil
        case .wrapped, .shut: return nil
        case .open: break
        }
        guard let piece = state.cells[spot].piece, !piece.isBubble else { return nil }
        let item = book[piece.item]
        switch item.role {
        case let .parcel(_, _, ring): return piece.isOpen ? nil : ring
        case .producer: return piece.free < rules.mostFreeTaps ? rules.producerRing : nil
        case .part, .keepsake: return nil
        case .plain, .bundle: break
        }
        if tricks.contains(.strikes(item.id)) { return Warmth.clock }
        if tricks.contains(.train(item.id)) { return Warmth.train }
        if tricks.contains(.catBox(item.id)), state.nap == nil, neighbours(spot).contains(where: isFree) { return Warmth.catBox }
        return nil
    }

    mutating func warm(around spot: Spot, by amount: Int) {
        for n in neighbours(spot) { give(amount, to: n, from: spot) }
    }

    mutating func give(_ amount: Int, to spot: Spot, from source: Spot, throughLamp: Bool = false) {
        if !throughLamp, isLamp(spot) { for n in neighbours(spot) where n != source { give(amount, to: n, from: spot, throughLamp: true) } }
        guard let ring = ring(at: spot), warmth(at: spot) < ring else { return }
        let total = min(ring, warmth(at: spot) + amount)
        if state.cells[spot].cover == .covered { state.cells[spot].warmth = total } else { state.cells[spot].piece!.warmth = total }
        log.append(.warmed(spot, total: total, ring: ring, from: source))
    }

    // MARK: Waking up

    /// Whatever is warm enough does its thing, and that warms its neighbours a little, so things that stand together set each other off.
    mutating func wakeAll() {
        var woken: Set<Spot> = []
        while let spot = state.cells.indices.first(where: { s in !woken.contains(s) && ring(at: s).map { warmth(at: s) >= $0 } ?? false }) {
            woken.insert(spot)
            guard wake(spot) else { continue }
            for n in neighbours(spot) { give(Warmth.waking, to: n, from: spot) }
        }
    }

    /// False if it waits for a tap.
    private mutating func wake(_ spot: Spot) -> Bool {
        if state.cells[spot].cover == .covered {
            openBox(spot)
            return true
        }
        let piece = state.cells[spot].piece!, item = book[piece.item]
        guard !isTrain(item) else { return false }
        state.cells[spot].piece!.warmth = 0
        switch item.role {
        case .parcel:
            state.cells[spot].piece!.isOpen = true
            log.append(.parcelOpened(spot))
        case .producer:
            state.cells[spot].piece!.free = min(rules.mostFreeTaps, piece.free + rules.tapsWhenWarm)
            log.append(.warmedUp(spot))
        default:
            if tricks.contains(.strikes(item.id)) {
                log.append(.clockStruck(spot))
                for s in state.cells.indices where s != spot { give(Warmth.strike, to: s, from: spot, throughLamp: true) }
            } else {
                state.nap = Nap(on: piece.id, mergesLeft: Warmth.napMerges)
                log.append(.napStarted(spot))
            }
        }
        return true
    }

    mutating func openBox(_ spot: Spot) {
        var cell = state.cells[spot]
        // What's inside always belongs to a family that's in play.
        if let hidden = cell.piece, book[hidden.item].isGood, !cast.contains(book[hidden.item].chain) { cell.piece = make(ItemID("?good.\(book[hidden.item].tier)")) }
        // Parcels and pieces are presents: nobody has to find their twin first.
        cell.cover = cell.piece.map { book[$0.item].isGood } ?? false ? .wrapped : .open
        cell.warmth = 0
        state.cells[spot] = cell
        log.append(.uncovered(spot))
    }

    /// The cat gets up, the box is folded away, and in its place lies a twin for the best lonely thing.
    mutating func endNap() {
        let bed = state.cells.firstIndex { $0.piece?.id == state.nap?.on }
        state.nap = nil
        log.append(.napEnded(bed))
        guard let bed else { return }
        state.cells[bed].piece = nil
        let lonely = state.cells.indices.filter { s in isLoose(s) && item(at: s)!.isGood && item(at: s)!.next != nil && item(at: s)!.tier <= Warmth.highestTwin && !isForSupper(item(at: s)!) && spots(holding: item(at: s)!.id).count == 1 }
        let best = lonely.max { item(at: $0)!.tier < item(at: $1)!.tier }
        let present = make(best.map { item(at: $0)!.id } ?? "?part")
        place(present, at: bed)
        log.append(.appeared(present, at: bed))
    }

    /// Every pair of twins in the row merges and comes out one level higher than usual. Then the train cools down and waits for the next time.
    mutating func driveTrain(from spot: Spot, _ now: Date) {
        guard warmth(at: spot) >= Warmth.train else { return refuse(.stillClosed, spot) }
        let row = spot / rules.columns, cells = (0..<rules.columns).map { row * rules.columns + $0 }
        var pairs: [(Spot, Spot)] = [], waiting: [ItemID: Spot] = [:]
        for s in cells where s != spot && isLoose(s) {
            guard let item = item(at: s), item.isGood, item.next != nil, !isTrain(item) else { continue }
            if let twin = waiting.removeValue(forKey: item.id) { pairs.append((twin, s)) } else { waiting[item.id] = s }
        }
        guard !pairs.isEmpty else { return refuse(.notPossible, spot) }
        state.cells[spot].piece!.warmth = 0
        log.append(.trainLeft(spot, row: row))
        for (a, b) in pairs {
            let item = item(at: a)!, tier = max(item.tier + 1, min(item.tier + 2, Warmth.highestByTrain))
            state.cells[a].piece = nil
            fuse(make(book.chains[item.chain]!.item(tier)), from: a, at: b, now)
        }
    }
}
