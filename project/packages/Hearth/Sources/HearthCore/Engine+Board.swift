import Foundation

extension Engine {
    // MARK: Tap

    mutating func tap(_ spot: Spot, _ now: Date) {
        guard let piece = piece(at: spot), !piece.isBubble else { return }
        switch book[piece.item].role {
        case .plain: break
        case let .producer(drops, _, rest, energy): tapProducer(spot, piece, drops, rest, energy, now)
        case let .bundle(drops, _, leaves): tapBundle(spot, piece, drops, leaves)
        case let .parcel(drops, _, wait): tapParcel(spot, piece, drops, wait, now)
        case let .currency(kind, amount):
            state.cells[spot].piece = nil
            earn(kind, amount, from: spot)
        case .booster(.hourglass):
            state.cells[spot].piece = nil
            log.append(.vanished(spot, piece))
            for s in state.cells.indices where state.cells[s].cover == .open { wake(s) }
        case .booster(.luckyJar):
            guard !isLucky(at: now) else { return refuse(.notPossible, spot) }
            state.cells[spot].piece = nil
            log.append(.vanished(spot, piece))
            startLucky(now)
        case .booster: break
        }
    }

    private mutating func tapProducer(_ spot: Spot, _ piece: Piece, _ drops: DropTable, _ rest: TimeInterval, _ energy: Int, _ now: Date) {
        let lucky = isLucky(at: now)
        guard !piece.isWaiting(at: now) || lucky else { return refuse(.resting, spot) }
        guard lucky || state.energy >= energy else { return refuse(.noEnergy, spot) }
        guard let target = nearestFree(to: spot) else { return refuse(.noRoom, spot) }

        var id = drops.pick(&state.random)
        if lucky {
            if !isProducerChain(book[id].chain) { id = book[id].next ?? id }
        } else {
            if state.energy >= rules.energyCap { state.energyDate = now }
            state.energy -= energy
            state.stats.energySpent += energy
            state.cells[spot].piece!.charges -= 1
        }
        state.stats.taps += 1
        let new = make(id)
        log.append(.spawned(new, from: spot, to: target))
        place(new, at: target)
        if state.cells[spot].piece!.charges <= 0, state.cells[spot].piece!.readyAt == nil {
            state.cells[spot].piece!.readyAt = now.addingTimeInterval(rest)
            log.append(.producerDrained(spot))
        }
    }

    private mutating func tapBundle(_ spot: Spot, _ piece: Piece, _ drops: DropTable, _ leaves: ItemID?) {
        // The last item may take the bundle's own place.
        let last = piece.charges <= 1 && leaves == nil
        guard let target = last ? spot : nearestFree(to: spot) else { return refuse(.noRoom, spot) }
        let new = make(drops.pick(&state.random))
        state.cells[spot].piece!.charges -= 1
        if last {
            state.cells[spot].piece = nil
            log.append(.vanished(spot, piece))
        }
        log.append(.spawned(new, from: spot, to: target))
        place(new, at: target)
        if !last, state.cells[spot].piece!.charges <= 0, let leaves {
            log.append(.vanished(spot, piece))
            let rest = make(leaves)
            place(rest, at: spot)
            log.append(.appeared(rest, at: spot))
        }
    }

    private mutating func tapParcel(_ spot: Spot, _ piece: Piece, _ drops: DropTable, _ wait: TimeInterval, _ now: Date) {
        if piece.readyAt == nil {
            state.cells[spot].piece!.readyAt = now.addingTimeInterval(wait)
            log.append(.unwrapping(spot, until: now.addingTimeInterval(wait)))
            return
        }
        guard !piece.isWaiting(at: now) else { return refuse(.resting, spot) }
        if piece.charges == maxCharges(piece.item) { state.stats.parcels += 1 }
        tapBundle(spot, piece, drops, nil)
    }

    /// Ends a producer's rest or a parcel's unwrapping.
    mutating func wake(_ spot: Spot) {
        guard let piece = state.cells[spot].piece, piece.readyAt != nil else { return }
        switch book[piece.item].role {
        case .producer:
            state.cells[spot].piece!.readyAt = nil
            state.cells[spot].piece!.charges = maxCharges(piece.item)
            log.append(.producerReady(spot))
        case .parcel:
            state.cells[spot].piece!.readyAt = .distantPast
            log.append(.parcelReady(spot))
        default: break
        }
    }

    // MARK: Merge and move

    mutating func merge(_ from: Spot, _ to: Spot, _ now: Date) {
        guard canMerge(from, to), let next = book[state.cells[to].piece!.item].next else { return refuse(.notPossible, from) }
        let wasWrapped = state.cells[to].cover == .wrapped
        let fed = (state.cells[from].piece?.fed ?? 0) + (state.cells[to].piece?.fed ?? 0)
        state.cells[from].piece = nil
        state.cells[to].cover = .open
        fuse(into: next, from: from, at: to, fedBefore: book[next].next == nil ? 0 : fed, now)
        if wasWrapped { log.append(.unwrapped(to)) }
    }

    private mutating func fuse(into id: ItemID, from: Spot, at spot: Spot, fedBefore: Int = 0, _ now: Date) {
        let inRun = now.timeIntervalSince(state.lastMerge) <= rules.runWindow
        state.run = inRun ? state.run + 1 : 1
        state.lastMerge = now
        state.stats.merges += 1
        state.stats.bestRun = max(state.stats.bestRun, state.run)

        var piece = make(id)
        piece.fed = fedBefore
        state.cells[spot].piece = piece
        let twin = state.cells.indices.first { canMerge(spot, $0) }
        log.append(.merged(piece, from: from, to: spot, run: state.run, twin: twin))
        discover(id)

        for n in neighbours(spot) where state.cells[n].cover == .covered {
            state.cells[n].cover = state.cells[n].piece == nil ? .open : .wrapped
            log.append(.uncovered(n))
        }
        throwStar(for: piece, near: spot)
        leaveRunGift(near: spot)
        blowBubble(of: piece, near: spot, now)
        countTowardsLadybug(now)
    }

    private mutating func throwStar(for piece: Piece, near spot: Spot) {
        let item = book[piece.item]
        guard item.tier >= rules.starMinTier, !book.chains[item.chain]!.isSpecial, !book.starItems.isEmpty, let free = nearestFree(to: spot) else { return }
        let star = make(book.starItems[min((item.tier - rules.starMinTier) / 2, book.starItems.count - 1)])
        place(star, at: free)
        log.append(.appeared(star, at: free))
    }

    private mutating func leaveRunGift(near spot: Spot) {
        guard state.run >= rules.runGiftAt, (state.run - rules.runGiftAt).isMultiple(of: rules.runGiftStep), let free = nearestFree(to: spot) else { return }
        let gift = make(book.runGifts.pick(&state.random))
        place(gift, at: free)
        log.append(.appeared(gift, at: free))
    }

    private mutating func blowBubble(of piece: Piece, near spot: Spot, _ now: Date) {
        let item = book[piece.item]
        guard item.isPlain, item.tier >= rules.bubbleMinTier, !state.cells.contains(where: { $0.piece?.isBubble == true }),
              state.random.chance(rules.bubbleChance), let free = nearestFree(to: spot) else { return }
        var copy = make(piece.item)
        copy.bubbleUntil = now.addingTimeInterval(rules.bubbleLife)
        state.cells[free].piece = copy
        log.append(.bubbled(copy, at: free))
    }

    mutating func move(_ from: Spot, _ to: Spot) {
        guard from != to, piece(at: from) != nil, state.cells.indices.contains(to), state.cells[to].cover == .open else { return refuse(.notPossible, from) }
        let other = state.cells[to].piece
        state.cells[to].piece = state.cells[from].piece
        state.cells[from].piece = other
        log.append(other == nil ? .moved(from: from, to: to) : .swapped(from, to))
    }

    mutating func use(_ from: Spot, _ on: Spot, _ now: Date) {
        guard canUse(from, on: on), let tool = item(at: from), let target = piece(at: on) else { return refuse(.notPossible, from) }
        if canFeed(tool, target) { return feed(from, on, tool, target) }
        switch tool.role {
        case .booster(.joker):
            state.cells[from].piece = nil
            fuse(into: book[target.item].next!, from: from, at: on, now)
        case .booster(.scissors):
            let item = book[target.item]
            let half = book.chains[item.chain]!.item(item.tier - 1)
            state.cells[on].piece = make(half)
            state.cells[from].piece = make(half)
            log.append(.split(on, into: from))
        default: break
        }
    }

    private mutating func feed(_ from: Spot, _ on: Spot, _ food: Item, _ target: Piece) {
        var total = target.fed + (1 << (food.tier - 1)) + state.cells[from].piece!.fed
        state.cells[from].piece = nil
        var id = target.item
        while let needed = foodNeeded(id), let next = book[id].next, total >= needed {
            total -= needed
            id = next
        }
        if id == target.item {
            state.cells[on].piece!.fed = total
            log.append(.fed(on, from: from, progress: total, needed: foodNeeded(id)!))
        } else {
            var better = make(id)
            better.fed = foodNeeded(id) == nil ? 0 : total
            place(better, at: on)
            log.append(.grew(on, from: from, better))
        }
    }

    // MARK: Selling and storage

    mutating func sell(_ spot: Spot) {
        guard let piece = piece(at: spot), !piece.isBubble, let coins = sellPrice(piece.item) else { return refuse(.notPossible, spot) }
        state.cells[spot].piece = nil
        state.coins += coins
        state.lastSold = .init(piece: piece, spot: spot, coins: coins)
        log.append(.sold(spot, piece, coins: coins))
    }

    mutating func undoSell() {
        guard let sold = state.lastSold, state.coins >= sold.coins else { return refuse(.notPossible) }
        guard let spot = isFree(sold.spot) ? sold.spot : nearestFree(to: sold.spot) else { return refuse(.noRoom) }
        state.coins -= sold.coins
        state.cells[spot].piece = sold.piece
        state.lastSold = nil
        log.append(.unsold(spot))
    }

    mutating func stow(_ spot: Spot, _ slot: Int?) {
        guard let piece = piece(at: spot), !piece.isBubble else { return refuse(.notPossible, spot) }
        guard let slot = slot ?? state.storage.firstIndex(where: { $0 == nil }), state.storage.indices.contains(slot), state.storage[slot] == nil else {
            return refuse(.storageFull, spot)
        }
        state.storage[slot] = piece
        state.cells[spot].piece = nil
        log.append(.stowed(spot, slot: slot))
    }

    mutating func unstow(_ slot: Int, _ to: Spot?) {
        guard state.storage.indices.contains(slot), let piece = state.storage[slot] else { return refuse(.notPossible) }
        let middle = (rules.rows / 2) * rules.columns + rules.columns / 2
        guard let spot = to.flatMap({ isFree($0) ? $0 : nil }) ?? nearestFree(to: to ?? middle) else { return refuse(.noRoom) }
        state.storage[slot] = nil
        state.cells[spot].piece = piece
        log.append(.unstowed(slot: slot, to: spot))
    }

    mutating func takeFromDoorstep() {
        guard let piece = state.doorstep.first else { return }
        let front = (rules.rows - 1) * rules.columns + rules.columns / 2
        guard let spot = nearestFree(to: front) else { return refuse(.noRoom) }
        state.doorstep.removeFirst()
        place(piece, at: spot)
        log.append(.tookFromDoorstep(piece, to: spot))
    }

    // MARK: Bubbles and waiting

    mutating func popBubble(_ spot: Spot) {
        guard let piece = piece(at: spot), piece.isBubble else { return refuse(.notPossible, spot) }
        guard pay(.coins(bubblePrice(piece.item))) else { return refuse(.cantAfford, spot) }
        state.cells[spot].piece!.bubbleUntil = nil
        log.append(.bubblePopped(spot))
    }

    mutating func skipWait(_ spot: Spot, _ now: Date) {
        guard piece(at: spot) != nil, let price = skipPrice(spot, at: now) else { return refuse(.notPossible, spot) }
        guard pay(.gems(price)) else { return refuse(.cantAfford, spot) }
        wake(spot)
    }
}
