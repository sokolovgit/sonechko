import Foundation

/// Every merge warms the cells beside it, and warmth wakes things up.
extension Engine {
    // MARK: Light

    private func hour(_ now: Date) -> Double {
        let c = Calendar.current.dateComponents([.hour, .minute], from: now)
        return Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60
    }

    /// The column that lies in the sun, or nil after dark. It moves on about every hundred minutes.
    public func sunnyColumn(at now: Date) -> Int? {
        let hour = hour(now), day = Double(Warmth.day.lowerBound)..<Double(Warmth.day.upperBound)
        guard tricks.contains(.sunnyColumn), day.contains(hour) else { return nil }
        return Int((hour - day.lowerBound) / (day.upperBound - day.lowerBound) * Double(rules.columns))
    }

    /// A thing that hands warmth on to its neighbours.
    public func isLamp(_ spot: Spot) -> Bool {
        guard let item = item(at: spot), !(piece(at: spot)!.isBubble) else { return false }
        return tricks.contains { if case let .passesOn(chain, from) = $0 { chain == item.chain && item.tier >= from } else { false } }
    }

    /// The cells a lamp reaches: four by day, all eight after dark.
    public func reach(of lamp: Spot, at now: Date) -> [Spot] { neighbours(lamp, diagonal: tricks.contains(.sunnyColumn) && sunnyColumn(at: now) == nil) }

    public func isLit(_ spot: Spot, at now: Date) -> Bool {
        spot % rules.columns == sunnyColumn(at: now) || neighbours(spot, diagonal: true).contains { isLamp($0) && reach(of: $0, at: now).contains(spot) }
    }

    // MARK: Rings

    /// The chapter that unpacks this cell. One more than there are for what waits until the story is over.
    public func chapterOpening(_ spot: Spot) -> Int { rules.rowsByChapter.firstIndex { spot / rules.columns >= rules.rows - $0 } ?? rules.rowsByChapter.count }

    /// Warmth a box takes before it opens.
    func boxRing(_ spot: Spot) -> Int { rules.boxRings[min(chapterOpening(spot), rules.boxRings.count - 1)] }

    public func warmth(at spot: Spot) -> Int { state.cells[spot].cover == .covered ? state.cells[spot].warmth : state.cells[spot].piece?.warmth ?? 0 }

    /// How much warmth the thing at `spot` takes until something happens, or nil if nothing would.
    public func ring(at spot: Spot, _ now: Date) -> Int? {
        switch state.cells[spot].cover {
        case .covered: return boxRing(spot) > 0 ? boxRing(spot) : nil
        case .wrapped, .shut: return nil
        case .open: break
        }
        guard let piece = state.cells[spot].piece, !piece.isBubble else { return nil }
        let item = book[piece.item]
        switch item.role {
        case let .parcel(_, _, ring, _): return piece.isOpen ? nil : ring
        case .producer: return piece.free < rules.mostFreeTaps ? rules.producerRing : nil
        case .part: return nil
        case .plain, .bundle: break
        }
        for trick in tricks {
            switch trick {
            case .strikes(item.id): return Warmth.clock
            case .butterflies(item.chain, let from) where item.tier >= from: return Warmth.flowers
            case .rises(item.chain, let producer) where item.tier < Warmth.highest && neighbours(spot).contains { self.item(at: $0)?.chain == producer && self.item(at: $0)?.isProducer == true }: return Warmth.perLevel * item.tier
            case .growsInLight(item.chain) where item.tier < Warmth.highest && isLit(spot, at: now): return Warmth.perLevel * item.tier
            case .catNap(item.chain, let from) where item.tier >= from && state.nap == nil && state.mergesToNap == 0 && neighbours(spot).contains(where: isFree): return Warmth.nap
            default: continue
            }
        }
        return nil
    }

    /// A merge in the sun counts double.
    mutating func warm(around spot: Spot, by amount: Int, _ now: Date) {
        let given = spot % rules.columns == sunnyColumn(at: now) ? amount * 2 : amount
        for n in neighbours(spot) { give(given, to: n, from: spot, now) }
    }

    mutating func give(_ amount: Int, to spot: Spot, from source: Spot, throughLamp: Bool = false, _ now: Date) {
        if !throughLamp, isLamp(spot) { for n in reach(of: spot, at: now) where n != source { give(amount, to: n, from: spot, throughLamp: true, now) } }
        guard let ring = ring(at: spot, now) else { return }
        let total = min(ring, warmth(at: spot) + amount)
        if state.cells[spot].cover == .covered { state.cells[spot].warmth = total } else { state.cells[spot].piece!.warmth = total }
        log.append(.warmed(spot, total: total, ring: ring, from: source))
    }

    /// Rings fill by themselves too, slowly. Boxes don't: opening them is the fun.
    mutating func passWarmth(_ now: Date) {
        let steps = Int(now.timeIntervalSince(state.warmDate) / rules.warmsEvery)
        guard steps > 0 else { return }
        state.warmDate = state.warmDate.addingTimeInterval(Double(steps) * rules.warmsEvery)
        for spot in state.cells.indices where state.cells[spot].cover == .open {
            guard let ring = ring(at: spot, now) else { continue }
            state.cells[spot].piece!.warmth = min(ring, state.cells[spot].piece!.warmth + steps)
        }
    }

    // MARK: Waking up

    /// Whatever is warm enough does its thing, and that warms its neighbours a little, so things that stand together set each other off.
    mutating func wakeAll(_ now: Date) {
        var woken: Set<Spot> = []
        while let spot = state.cells.indices.first(where: { s in !woken.contains(s) && ring(at: s, now).map { warmth(at: s) >= $0 } ?? false }) {
            woken.insert(spot)
            guard wake(spot, now) else { continue }
            for n in neighbours(spot) { give(Warmth.waking, to: n, from: spot, now) }
        }
    }

    /// False if it has to wait, for example for a free cell.
    private mutating func wake(_ spot: Spot, _ now: Date) -> Bool {
        if state.cells[spot].cover == .covered {
            openBox(spot)
            return true
        }
        let piece = state.cells[spot].piece!, item = book[piece.item]
        func cool(_ e: inout Engine) { e.state.cells[spot].piece!.warmth = 0 }
        switch item.role {
        case .parcel:
            cool(&self)
            state.cells[spot].piece!.isOpen = true
            log.append(.parcelOpened(spot))
            return true
        case .producer:
            cool(&self)
            state.cells[spot].piece!.free = min(rules.mostFreeTaps, piece.free + rules.tapsWhenWarm)
            log.append(.warmedUp(spot))
            return true
        default: break
        }
        for trick in tricks {
            switch trick {
            case .strikes(item.id):
                cool(&self)
                log.append(.clockStruck(spot))
                for s in state.cells.indices where s != spot && state.cells[s].cover == .open { give(Warmth.strike, to: s, from: spot, throughLamp: true, now) }
                return true
            case .butterflies(item.chain, let from) where item.tier >= from:
                let near = neighbours(spot).filter { isLoose($0) && self.item(at: $0)!.isGood && self.item(at: $0)!.next != nil && self.item(at: $0)!.tier < Warmth.highest }
                guard let target = near.max(by: { (self.item(at: $0)!.tier, $1) < (self.item(at: $1)!.tier, $0) }) else { return false }
                cool(&self)
                let better = make(self.item(at: target)!.next!)
                place(better, at: target)
                log.append(.butterfly(from: spot, to: target, better))
                return true
            case .rises(item.chain, _), .growsInLight(item.chain):
                guard let next = item.next else { return false }
                let better = make(next)
                place(better, at: spot)
                log.append(.rose(spot, better))
                return true
            case .catNap(item.chain, let from) where item.tier >= from:
                cool(&self)
                state.nap = Nap(on: piece.id, mergesLeft: Warmth.napMerges)
                log.append(.napStarted(spot))
                return true
            default: continue
            }
        }
        return false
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

    /// The cat gets up and leaves a twin for the best lonely thing, or now and then a piece for a producer.
    mutating func endNap() {
        let bed = state.cells.firstIndex { $0.piece?.id == state.nap?.on }
        state.nap = nil
        state.mergesToNap = Warmth.napPause
        log.append(.napEnded(bed))
        guard let free = nearestFree(to: bed ?? front) else { return }
        let lonely = state.cells.indices.filter { s in isLoose(s) && item(at: s)!.isGood && item(at: s)!.next != nil && item(at: s)!.tier <= Warmth.highest && spots(holding: item(at: s)!.id).count == 1 }
        let best = lonely.max { item(at: $0)!.tier < item(at: $1)!.tier }
        let present = make(best == nil || state.random.chance(0.2) ? "?part.1" : item(at: best!)!.id)
        place(present, at: free)
        log.append(.appeared(present, at: free))
    }

    /// Every pair of twins in the row merges and comes out one level higher than usual. Then the train is only a toy again.
    mutating func driveTrain(from spot: Spot, becomes: ItemID, _ now: Date) {
        let row = spot / rules.columns, cells = (0..<rules.columns).map { row * rules.columns + $0 }
        var pairs: [(Spot, Spot)] = [], waiting: [ItemID: Spot] = [:]
        for s in cells where s != spot && isLoose(s) {
            guard let item = item(at: s), item.isGood, item.next != nil else { continue }
            if let twin = waiting.removeValue(forKey: item.id) { pairs.append((twin, s)) } else { waiting[item.id] = s }
        }
        guard !pairs.isEmpty else { return refuse(.notPossible, spot) }
        log.append(.trainLeft(spot, row: row))
        state.cells[spot].piece = make(becomes)
        for (a, b) in pairs {
            let item = item(at: a)!, tier = max(item.tier + 1, min(item.tier + 2, Warmth.trainHighest))
            state.cells[a].piece = nil
            fuse(make(book.chains[item.chain]!.item(tier)), from: a, at: b, now)
        }
    }
}
