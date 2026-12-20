import Foundation

extension Engine {
    // MARK: Tap

    /// Whether a tap makes something happen here, now or after some warmth.
    public func reactsToTap(_ spot: Spot) -> Bool {
        guard let piece = piece(at: spot), !piece.isBubble else { return false }
        let item = book[piece.item]
        return switch item.role {
        case .producer, .parcel: true
        case .bundle: bears(item)
        case .part: false
        case .plain: isTrain(item)
        }
    }

    public func isTrain(_ item: Item) -> Bool { tricks.contains { if case .train(item.id, _) = $0 { true } else { false } } }

    mutating func tap(_ spot: Spot, _ now: Date) {
        guard let piece = piece(at: spot), !piece.isBubble else { return }
        switch book[piece.item].role {
        case let .producer(shop): tapProducer(spot, piece, shop)
        case let .bundle(drops, _, leaves): tapBundle(spot, drops, leaves)
        case let .parcel(loot, _, _, leaves): tapParcel(spot, piece, loot, leaves)
        case .plain: if let becomes = tricks.firstResult({ if case .train(piece.item, let after) = $0 { after } else { nil } }) { driveTrain(from: spot, becomes: becomes, now) }
        case .part: break
        }
    }

    private mutating func tapProducer(_ spot: Spot, _ piece: Piece, _ shop: Workshop) {
        let gift = state.freeTaps > 0, free = gift || piece.free > 0, price = state.isDouble && !gift ? 2 : 1
        guard free || state.energy >= price else { return refuse(.noEnergy, spot) }
        guard let target = nearestFree(to: spot) else { return refuse(.noRoom, spot) }

        // It gives what somebody is waiting for. With nothing to choose between, the first family comes a little more often.
        let families = families(of: piece), missing = missing, lacking = families.filter(missing.contains), choice = lacking.isEmpty ? families : lacking
        let chain = book.chains[choice[state.random.index(choice.indices.map { $0 == 0 ? 0.58 : 0.42 })]]!
        let tier = state.random.index(shop.odds) + 1 + (gift || (state.isDouble && !free) ? 1 : 0)
        if gift {
            state.freeTaps -= 1
        } else if piece.free > 0 {
            state.cells[spot].piece!.free -= 1
        } else {
            state.energy -= price
            state.stats.energySpent += price
        }
        state.stats.taps += 1
        let new = make(chain.item(tier))
        log.append(.spawned(new, from: spot, to: target))
        place(new, at: target)
        if gift, state.freeTaps == 0 { log.append(.freeTapsEnded) }
        if state.isDouble, state.energy < 2 { state.isDouble = false }
    }

    /// A berry bush bears nothing while berries rest.
    public func bears(_ item: Item) -> Bool { if case let .bundle(drops, _, _) = item.role { cast.contains(book[drops[0]].chain) } else { false } }

    private mutating func tapBundle(_ spot: Spot, _ drops: [ItemID], _ leaves: ItemID) {
        guard let piece = piece(at: spot), bears(book[piece.item]) else { return refuse(.stillClosed, spot) }
        guard let target = nearestFree(to: spot) else { return refuse(.noRoom, spot) }
        let new = make(state.random.pick(drops)!)
        state.cells[spot].piece!.charges -= 1
        log.append(.spawned(new, from: spot, to: target))
        place(new, at: target)
        guard state.cells[spot].piece!.charges <= 0 else { return }
        log.append(.vanished(spot, state.cells[spot].piece!))
        let rest = make(leaves)
        place(rest, at: spot)
        log.append(.appeared(rest, at: spot))
    }

    private mutating func tapParcel(_ spot: Spot, _ piece: Piece, _ loot: LootTable, _ leaves: ItemID?) {
        guard piece.isOpen else { return refuse(.stillClosed, spot) }
        let taken = maxCharges(piece.item) - piece.charges, gift = loot.pick(&state.random, after: taken), last = piece.charges <= 1
        // The last thing may take the parcel's own place, if the parcel leaves nothing behind.
        if case .thing = gift, !last || leaves != nil, freeSpots.isEmpty { return refuse(.noRoom, spot) }
        if taken == 0 { state.stats.parcels += 1 }
        state.cells[spot].piece!.charges -= 1
        if last {
            state.cells[spot].piece = nil
            log.append(.vanished(spot, piece))
            if let leaves {
                let rest = make(leaves)
                place(rest, at: spot)
                log.append(.appeared(rest, at: spot))
            }
        }
        receive(gift, from: spot)
    }

    /// Things go to the nearest free cell, everything else to its counter or the belt.
    mutating func receive(_ loot: Loot, from spot: Spot) {
        switch loot {
        case let .give(kind, amount): earn(kind, amount, from: spot)
        case let .booster(booster): gain(booster, from: spot)
        case let .thing(id):
            let new = make(id)
            if let target = nearestFree(to: spot) {
                log.append(.spawned(new, from: spot, to: target))
                place(new, at: target)
            } else {
                deliver([new])
            }
        }
    }

    // MARK: Merge and move

    mutating func merge(_ from: Spot, _ to: Spot, _ now: Date) {
        guard canMerge(from, to), let next = book[state.cells[to].piece!.item].next else { return refuse(.notPossible, from) }
        let wasWrapped = state.cells[to].cover == .wrapped
        state.cells[from].piece = nil
        state.cells[to] = CellState(cover: .open)
        fuse(make(next), from: from, at: to, now)
        if wasWrapped { log.append(.unwrapped(to)) }
    }

    /// A new thing lands on the board. Everything that a merge sets off starts here.
    mutating func fuse(_ piece: Piece, from: Spot, at spot: Spot, _ now: Date) {
        state.run = now.timeIntervalSince(state.lastMerge) <= rules.runWindow ? state.run + 1 : 1
        state.lastMerge = now
        state.stats.merges += 1
        state.stats.bestRun = max(state.stats.bestRun, state.run)
        state.cells[spot].piece = piece
        log.append(.merged(piece, from: from, to: spot, run: state.run, twin: state.cells.indices.first { canMerge(spot, $0) }))
        discover(piece.item)

        let item = book[piece.item]
        for n in neighbours(spot) where state.cells[n].cover == .covered && boxRing(n) == 0 { openBox(n) }
        warm(around: spot, by: item.tier, now)
        if item.isGood, item.tier >= rules.starMinTier, !rules.stars.isEmpty { earn(.xp, rules.stars[min((item.tier - rules.starMinTier) / 2, rules.stars.count - 1)], from: spot) }
        if state.run >= rules.runGiftAt, (state.run - rules.runGiftAt).isMultiple(of: rules.runGiftStep) { receive(book.runGifts.pick(&state.random), from: spot) }
        blowBubble(of: piece, near: spot)
        countMerge()
    }

    /// Merges are the clock of the board: bubbles, the sleeping cat and the ladybug all wait for them.
    private mutating func countMerge() {
        for spot in state.cells.indices {
            guard let left = state.cells[spot].piece?.bubble else { continue }
            state.cells[spot].piece!.bubble = left - 1
            if left <= 1 { popBubble(spot) }
        }
        if state.nap != nil {
            state.nap!.mergesLeft -= 1
            if state.nap!.mergesLeft <= 0 { endNap() }
        } else if state.mergesToNap > 0 {
            state.mergesToNap -= 1
        }
        if state.mergesToSupper > 0 {
            state.mergesToSupper -= 1
            if state.mergesToSupper == 0 { log.append(.supperReady) }
        }
        guard !state.ladybugWaiting, state.freeTaps == 0 else { return }
        state.mergesToLadybug -= 1
        if state.mergesToLadybug <= 0 {
            state.ladybugWaiting = true
            log.append(.ladybugArrived)
        }
    }

    private mutating func blowBubble(of piece: Piece, near spot: Spot) {
        let item = book[piece.item]
        guard item.isGood, item.tier >= rules.bubbleMinTier, !state.cells.contains(where: { $0.piece?.isBubble == true }),
              state.random.chance(rules.bubbleChance), let free = nearestFree(to: spot) else { return }
        var copy = make(piece.item)
        // The merge that makes it counts already.
        copy.bubble = rules.bubbleLife + 1
        state.cells[free].piece = copy
        log.append(.bubbled(copy, at: free))
    }

    mutating func move(_ from: Spot, _ to: Spot) {
        guard from != to, state.cells.indices.contains(to), state.cells[to].cover == .open, let piece = piece(at: from), piece.id != state.nap?.on,
              state.cells[to].piece?.id != state.nap?.on || state.nap == nil else { return refuse(.notPossible, from) }
        let other = state.cells[to].piece
        state.cells[to].piece = piece
        state.cells[from].piece = other
        log.append(other == nil ? .moved(from: from, to: to) : .swapped(from, to))
    }

    mutating func use(_ from: Spot, _ on: Spot, _ now: Date) {
        guard canUse(from, on: on, at: now), let tool = piece(at: from) else { return refuse(.notPossible, from) }
        let item = book[tool.item]
        state.cells[from].piece = nil
        if case let .part(worth) = item.role, let target = piece(at: on) {
            feed(on, target, worth, from: from)
        } else {
            log.append(.vanished(from, tool))
            give(item.tier * Warmth.perLevel, to: on, from: from, now)
        }
    }

    private mutating func feed(_ spot: Spot, _ target: Piece, _ worth: Int, from: Spot) {
        var fed = target.fed + worth, look = book[target.item], piece = target
        while let next = look.grown, let needed = look.workshop?.growsAt, fed >= needed {
            fed -= needed
            look = book[next]
        }
        guard look.id != target.item else {
            state.cells[spot].piece!.fed = fed
            return log.append(.fed(spot, from: from, progress: fed, needed: look.workshop!.growsAt))
        }
        piece.item = look.id
        piece.fed = look.grown == nil ? 0 : fed
        piece.free = rules.tapsAfterGrowing
        piece.warmth = 0
        state.cells[spot].piece = piece
        state.seen.insert(look.id)
        log.append(.grew(spot, from: from, piece))
    }

    /// Whether this producer has a switch: two families to make right now, and grown enough.
    public func canChoose(_ spot: Spot) -> Bool {
        guard let item = item(at: spot), let shop = item.workshop else { return false }
        return book.lookNumber(item) >= rules.switchFrom && shop.makes.count(where: cast.contains) > 1
    }

    mutating func choose(_ spot: Spot, _ family: ChainID?) {
        guard canChoose(spot), family.map(book[state.cells[spot].piece!.item].workshop!.makes.contains) ?? true else { return refuse(.notPossible, spot) }
        state.cells[spot].piece!.only = family
    }

    mutating func setDouble(_ on: Bool) {
        guard !on || (state.level >= rules.doubleFrom && state.energy >= 2) else { return refuse(.notPossible) }
        state.isDouble = on
    }

    // MARK: The belt

    mutating func gain(_ booster: Booster, from spot: Spot? = nil) {
        state.belt[booster, default: 0] += 1
        log.append(.gotBooster(booster, from: spot))
    }

    mutating func useBooster(_ booster: Booster, _ spot: Spot?, _ now: Date) {
        guard canUse(booster, on: spot) else { return refuse(.notPossible, spot) }
        switch booster {
        case .joker:
            guard let spot, let next = item(at: spot)?.next else { return refuse(.notPossible, spot) }
            let better = make(next)
            place(better, at: spot)
            log.append(.raised(spot, better))
            warm(around: spot, by: book[next].tier, now)
        case .scissors:
            guard let spot, let item = item(at: spot) else { return refuse(.notPossible, spot) }
            guard let free = nearestFree(to: spot) else { return refuse(.noRoom, spot) }
            let half = book.chains[item.chain]!.item(item.tier - 1)
            state.cells[spot].piece = make(half)
            state.cells[free].piece = make(half)
            log.append(.split(spot, into: free))
        case .paws:
            state.pawsLeft = rules.pawsMerges
            log.append(.pawsStarted)
        case .jar: startFreeTaps()
        }
        state.belt[booster]! -= 1
        if state.belt[booster] == 0 { state.belt[booster] = nil }
        log.append(.usedBooster(booster))
    }

    mutating func startFreeTaps() {
        state.freeTaps += rules.freeTaps
        log.append(.freeTapsStarted(state.freeTaps))
    }

    mutating func catchLadybug() {
        guard state.ladybugWaiting else { return refuse(.notPossible) }
        state.ladybugWaiting = false
        state.mergesToLadybug = rules.ladybugEvery
        state.stats.ladybugs += 1
        startFreeTaps()
    }

    /// Small things first. What someone is waiting for stays, unless there are two to spare.
    public var nextPawsMerge: (from: Spot, to: Spot)? {
        var needed: [ItemID: Int] = [:]
        for id in state.wishes.flatMap(\.needs) + openProjects.flatMap(\.needs) { needed[id, default: 0] += 1 }
        return pairs.filter { pair in
            let item = item(at: pair.from)!, loose = spots(holding: item.id).count, taken = state.cells[pair.to].cover == .wrapped ? 1 : 2
            return item.isGood && item.tier < 9 && loose - taken >= needed[item.id, default: 0]
        }.min { (item(at: $0.from)!.tier, $0.from) < (item(at: $1.from)!.tier, $1.from) }
    }

    mutating func pawsStep(_ now: Date) {
        guard state.pawsLeft > 0 else { return refuse(.notPossible) }
        guard let pair = nextPawsMerge else { return stopPaws() }
        state.pawsLeft -= 1
        merge(pair.from, pair.to, now)
        if state.pawsLeft == 0 { log.append(.pawsStopped) }
    }

    mutating func stopPaws() {
        guard state.pawsLeft > 0 else { return }
        state.pawsLeft = 0
        log.append(.pawsStopped)
    }

    // MARK: Supper

    /// The dish these two would make: first the vessel, then what goes into it.
    public func dish(_ vessel: ItemID, _ taste: ItemID) -> Int? {
        guard let kitchen = book.kitchen, let v = kitchen.vessels.firstIndex(where: { $0.contains(vessel) }), let t = kitchen.tastes.firstIndex(where: { $0.contains(taste) }) else { return nil }
        return v * kitchen.tastes.count + t
    }
    public var hasKitchen: Bool { book.kitchen.map { isPlaced($0.table) } ?? false }
    public var canServe: Bool { hasKitchen && state.mergesToSupper == 0 }
    public func supperSunshine(_ vessel: ItemID, _ taste: ItemID) -> Int { (book[vessel].tier + book[taste].tier) * 2 }

    mutating func serve(_ vessel: Spot, _ taste: Spot) {
        guard canServe, isLoose(vessel), isLoose(taste), let a = piece(at: vessel), let b = piece(at: taste), let dish = dish(a.item, b.item) else { return refuse(.notPossible, taste) }
        state.cells[vessel].piece = nil
        state.cells[taste].piece = nil
        state.mergesToSupper = book.kitchen!.pause
        let isNew = !state.dishes.contains(dish), sunshine = supperSunshine(a.item, b.item)
        state.dishes.append(dish)
        log.append(.served(dish: dish, isNew: isNew, from: [vessel, taste]))
        earn(.energy, sunshine, from: vessel)
    }

    // MARK: Leaving the board

    mutating func sell(_ spot: Spot) {
        guard isLoose(spot), let piece = piece(at: spot), let coins = sellPrice(piece.item) else { return refuse(.notPossible, spot) }
        state.cells[spot].piece = nil
        state.coins += coins
        log.append(.sold(spot, piece, coins: coins))
    }

    mutating func takeHome(_ spot: Spot) {
        guard isLoose(spot), let piece = piece(at: spot), book[piece.item].isGood else { return refuse(.notPossible, spot) }
        state.cells[spot].piece = nil
        log.append(.wentHome(spot, piece))
    }

    mutating func stow(_ spot: Spot, _ slot: Int?) {
        guard isLoose(spot), let piece = piece(at: spot) else { return refuse(.notPossible, spot) }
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

    mutating func deliver(_ pieces: [Piece]) {
        guard !pieces.isEmpty else { return }
        state.doorstep += pieces
        log.append(.doorstepGrew(pieces.count))
    }

    mutating func takeFromDoorstep() {
        guard let piece = state.doorstep.first else { return }
        guard let spot = nearestFree(to: front) else { return refuse(.noRoom) }
        state.doorstep.removeFirst()
        place(piece, at: spot)
        log.append(.tookFromDoorstep(piece, to: spot))
    }

    // MARK: Bubbles

    mutating func keepBubble(_ spot: Spot) {
        guard let piece = piece(at: spot), piece.isBubble else { return refuse(.notPossible, spot) }
        guard pay(bubblePrice(piece.item)) else { return }
        state.cells[spot].piece!.bubble = nil
        log.append(.bubbleKept(spot))
    }

    mutating func popBubble(_ spot: Spot) {
        guard let piece = piece(at: spot), piece.isBubble else { return refuse(.notPossible, spot) }
        state.cells[spot].piece = nil
        log.append(.bubblePopped(spot))
        earn(.coins, popWorth(piece.item), from: spot)
    }
}

extension Array {
    func firstResult<T>(_ find: (Element) -> T?) -> T? { lazy.compactMap(find).first }
}
