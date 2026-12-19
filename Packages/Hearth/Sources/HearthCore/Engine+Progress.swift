import Foundation

extension Engine {
    // MARK: Time

    /// Brings the world up to `now`: energy, timers, bubbles, the lucky minute, the market, a new day.
    mutating func pass(_ now: Date) {
        if state.energy >= rules.energyCap {
            state.energyDate = now
        } else {
            let gained = Int(now.timeIntervalSince(state.energyDate) / rules.energyEvery)
            if gained > 0 {
                state.energy = min(rules.energyCap, state.energy + gained)
                state.energyDate = state.energyDate.addingTimeInterval(Double(gained) * rules.energyEvery)
            }
        }
        for spot in state.cells.indices {
            guard state.cells[spot].cover == .open, let piece = state.cells[spot].piece else { continue }
            if let until = piece.bubbleUntil, until <= now { burst(spot, piece) }
            if let ready = piece.readyAt, ready <= now, ready != .distantPast { wake(spot) }
        }
        for slot in state.storage.indices {
            guard let piece = state.storage[slot], let ready = piece.readyAt, ready <= now, book[piece.item].isProducer else { continue }
            state.storage[slot]!.readyAt = nil
            state.storage[slot]!.charges = maxCharges(piece.item)
        }
        if let until = state.luckyUntil, until <= now {
            state.luckyUntil = nil
            log.append(.luckyEnded)
        }
        newDayIfNeeded(now)
        if now.timeIntervalSince(state.marketDate) >= rules.marketEvery { refreshMarket(now) }
    }

    private mutating func burst(_ spot: Spot, _ piece: Piece) {
        guard let coin = book.coinItems.last(where: { book[$0].tier <= max(1, book[piece.item].tier - 3) }) ?? book.coinItems.first else { return }
        let new = make(coin)
        state.cells[spot].piece = new
        log.append(.bubbleBurst(spot, into: new))
    }

    mutating func newDayIfNeeded(_ now: Date) {
        guard now >= state.dayEnds else { return }
        let calendar = Calendar.current
        state.dayEnds = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        state.boughtToday = [:]
        state.refillsToday = 0
        state.dailyClaimedToday = false
    }

    // MARK: Lucky minute

    mutating func countTowardsLadybug(_ now: Date) {
        guard !isLucky(at: now), !state.ladybugWaiting else { return }
        state.mergesToLadybug -= 1
        if state.mergesToLadybug <= 0 {
            state.ladybugWaiting = true
            log.append(.ladybugArrived)
        }
    }

    mutating func startLucky(_ now: Date) {
        guard !isLucky(at: now) else { return refuse(.notPossible) }
        state.ladybugWaiting = false
        state.mergesToLadybug = rules.luckyEveryMerges
        state.luckyUntil = now.addingTimeInterval(rules.luckySeconds)
        state.stats.luckyMinutes += 1
        log.append(.luckyStarted)
    }

    mutating func pauseLucky(_ now: Date) {
        guard let until = state.luckyUntil else { return }
        state.luckyPaused = until.timeIntervalSince(now)
        state.luckyUntil = nil
    }

    mutating func resumeLucky(_ now: Date) {
        guard let left = state.luckyPaused else { return }
        state.luckyPaused = nil
        state.luckyUntil = now.addingTimeInterval(left)
    }

    // MARK: Money

    mutating func pay(_ price: Offer.Price) -> Bool {
        switch price {
        case let .coins(n):
            guard state.coins >= n else { return false }
            state.coins -= n
        case let .gems(n):
            guard state.gems >= n else { return false }
            state.gems -= n
        case let .promise(what):
            state.promises[what, default: 0] += 1
        }
        return true
    }

    mutating func earn(_ kind: Currency, _ amount: Int, from spot: Spot? = nil) {
        guard amount > 0 else { return }
        switch kind {
        case .coins: state.coins += amount
        case .gems: state.gems += amount
        case .energy: state.energy += amount
        case .xp: state.xp += amount
        }
        log.append(.collected(kind, amount, from: spot))
        if kind == .xp { levelUpIfReady() }
    }

    mutating func grant(_ reward: Reward) {
        earn(.coins, reward.coins)
        earn(.gems, reward.gems)
        earn(.energy, reward.energy)
        deliverToDoorstep(reward.items)
        earn(.xp, reward.xp)
    }

    mutating func deliverToDoorstep(_ items: [ItemID]) {
        guard !items.isEmpty else { return }
        for id in items { state.doorstep.append(make(id)) }
        log.append(.doorstepGrew(items.count))
    }

    private mutating func levelUpIfReady() {
        while let need = xpForNextLevel, state.xp >= need {
            state.xp -= need
            state.level += 1
            let i = state.level - 2
            let reward = rules.levelRewards.indices.contains(i) ? rules.levelRewards[i] : Reward()
            log.append(.leveledUp(state.level, reward))
            grant(reward)
        }
    }

    mutating func buySlot() {
        guard let price = nextSlotPrice else { return refuse(.soldOut) }
        guard pay(price) else { return refuse(.cantAfford) }
        state.storage.append(nil)
        log.append(.slotBought)
    }

    mutating func buyEnergy() {
        guard pay(.gems(energyPrice)) else { return refuse(.cantAfford) }
        state.refillsToday += 1
        earn(.energy, rules.energyCap)
    }

    mutating func buyOffer(_ id: String) {
        guard let offer = book.offers.first(where: { $0.id == id }) else { return refuse(.notPossible) }
        guard state.boughtToday[id, default: 0] < offer.perDay else { return refuse(.soldOut) }
        guard pay(offer.price) else { return refuse(.cantAfford) }
        state.boughtToday[id, default: 0] += 1
        log.append(.bought(id))
        grant(offer.reward)
    }

    mutating func claimDaily() {
        guard !state.dailyClaimedToday, !book.dailyGifts.isEmpty else { return refuse(.soldOut) }
        let reward = book.dailyGifts[state.dailyClaims % book.dailyGifts.count]
        state.dailyClaimedToday = true
        state.dailyClaims += 1
        log.append(.bought("daily"))
        grant(reward)
    }

    public func discoveryReward(_ id: ItemID) -> Reward {
        let tier = book[id].tier
        return tier >= 5 ? Reward(gems: tier - 4) : Reward(coins: tier * 4)
    }

    mutating func claimDiscovery(_ id: ItemID) {
        guard state.seen.contains(id), !state.claimed.contains(id), !book.chains[book[id].chain]!.isSpecial else { return refuse(.notPossible) }
        state.claimed.insert(id)
        grant(discoveryReward(id))
    }

    // MARK: Market

    mutating func refreshMarket(_ now: Date) {
        state.marketDate = now
        let chains = book.ordered(openChains)
        guard !chains.isEmpty else { return }
        state.market = (0..<rules.marketSlots).map { i in
            let chain = book.chains[chains[Int(state.random.next() % UInt64(chains.count))]]!
            let highest = min(chain.top - 1, 2 + state.level / 4 + i / 2)
            let tier = max(1, highest - Int(state.random.next() % 2))
            let item = book[chain.item(tier)]
            return MarketDeal(item: item.id, coins: max(4, Int((item.cost * 1.6).rounded())), left: tier <= 2 ? 3 : 1)
        }
        log.append(.marketChanged)
    }

    mutating func buyDeal(_ i: Int) {
        guard state.market.indices.contains(i), state.market[i].left > 0 else { return refuse(.soldOut) }
        guard pay(.coins(state.market[i].coins)) else { return refuse(.cantAfford) }
        state.market[i].left -= 1
        log.append(.bought("deal.\(i)"))
        deliverToDoorstep([state.market[i].item])
    }

    // MARK: Wishes

    var wishBudget: Double { min(rules.wishMax, rules.wishBase * pow(rules.wishGrowth, Double(state.level - 1))) }

    mutating func fillWishes() {
        for size in rules.wishSizes.indices where !state.wishes.contains(where: { $0.size == size }) {
            guard let wish = newWish(size) else { continue }
            state.wishes.insert(wish, at: min(size, state.wishes.count))
            log.append(.wishArrived(wish))
        }
    }

    private mutating func newWish(_ size: Int) -> Wish? {
        let open = openChains
        let asking = Set(state.wishes.map(\.person))
        let tastes = book.tastes.filter { $0.from <= state.chapter && !$0.chains.allSatisfy { !open.contains($0) } }
        let fresh = tastes.filter { !asking.contains($0.person) }
        guard let taste = pick(fresh.isEmpty ? tastes : fresh) else { return nil }

        let budget = max(3, wishBudget * rules.wishSizes[size] * (0.8 + state.random.unit() * 0.45))
        let roll = state.random.unit()
        let count = budget < 9 ? 1 : budget < 30 ? (roll < 0.55 ? 1 : 2) : (roll < 0.2 ? 1 : roll < 0.7 ? 2 : 3)

        var needs: [ItemID] = []
        var liked = taste.chains.filter(open.contains)
        let busy = Set(state.wishes.flatMap(\.needs).map { book[$0].chain })
        for k in 0..<count {
            if liked.isEmpty { liked = taste.chains.filter(open.contains) }
            let quiet = liked.filter { !busy.contains($0) }
            guard let chainID = pick(quiet.isEmpty ? liked : quiet) else { break }
            liked.removeAll { $0 == chainID }
            let chain = book.chains[chainID]!
            // The first need takes the larger share, so wishes have one clear goal.
            let share = budget * (count == 1 ? 1 : k == 0 ? 0.6 : 0.4 / Double(count - 1))
            let unit = book[chain.item(1)].cost
            let tier = Int((log2(max(2, share / unit)) + 1).rounded())
            let best = chain.items.prefix(min(max(2, tier), chain.top)).last { book[$0].isPlain } ?? chain.item(2)
            // Two wishes never compete for the same item.
            let taken = needs + state.wishes.flatMap(\.needs)
            let free = chain.items.filter { book[$0].isPlain && !taken.contains($0) && book[$0].tier >= 2 && book[$0].tier <= book[best].tier + 1 }
            if let choice = free.min(by: { abs(book[$0].tier - book[best].tier) < abs(book[$1].tier - book[best].tier) }) { needs.append(choice) }
        }
        guard !needs.isEmpty else { return nil }

        let cost = needs.reduce(0) { $0 + book[$1].cost }
        defer { state.nextID += 1 }
        return Wish(
            id: state.nextID, person: taste.person, line: Int(state.random.next() % UInt64(max(1, taste.lines.count))), size: size, needs: needs,
            reward: Reward(
                coins: Int((cost * 0.3 + 3).rounded()), gems: cost > 40 && state.random.chance(0.22) ? 1 + Int(cost / 120) : 0,
                xp: Int((cost * 0.35 + 1).rounded())
            )
        )
    }

    private mutating func pick<T>(_ list: [T]) -> T? { list.isEmpty ? nil : list[Int(state.random.next() % UInt64(list.count))] }

    mutating func giveWish(_ id: Int) {
        guard let i = state.wishes.firstIndex(where: { $0.id == id }) else { return refuse(.notPossible) }
        let wish = state.wishes[i]
        guard let spots = spots(for: wish.needs) else { return refuse(.notPossible) }
        for s in spots { state.cells[s].piece = nil }
        state.wishes.remove(at: i)
        state.stats.wishes += 1
        log.append(.wishGranted(wish, from: spots))
        grant(wish.reward)
        replaceWish(wish.size, at: i)
    }

    mutating func swapWish(_ id: Int) {
        guard let i = state.wishes.firstIndex(where: { $0.id == id }) else { return refuse(.notPossible) }
        guard pay(.coins(swapPrice(state.wishes[i]))) else { return refuse(.cantAfford) }
        let old = state.wishes.remove(at: i)
        replaceWish(old.size, at: i)
    }

    private mutating func replaceWish(_ size: Int, at i: Int) {
        guard let wish = newWish(size) else { return }
        state.wishes.insert(wish, at: min(i, state.wishes.count))
        log.append(.wishArrived(wish))
    }

    // MARK: Projects and chapters

    mutating func giveProject(_ id: ProjectID) {
        guard let project = openProjects.first(where: { $0.id == id }), let spots = spots(for: project.needs) else { return refuse(.notPossible) }
        for s in spots { state.cells[s].piece = nil }
        state.placed[id] = 0
        log.append(.projectDone(project, from: spots))
        grant(project.reward)
        let chapter = book.chapters[state.chapter]
        if chapter.projects.allSatisfy({ state.placed[$0.id] != nil }), state.chaptersFinished == state.chapter {
            state.chaptersFinished += 1
            log.append(.chapterFinished(state.chapter))
            grant(chapter.reward)
        }
    }

    mutating func setStyle(_ id: ProjectID, _ style: Int) {
        guard state.placed[id] != nil, let project = book.projects[id], (0..<project.styles).contains(style) else { return refuse(.notPossible) }
        state.placed[id] = style
        log.append(.styled(id, style))
    }

    mutating func useDecor(_ id: String) {
        guard let decor = book.decor.first(where: { $0.id == id }), decor.from <= state.chapter else { return refuse(.notPossible) }
        if decor.coins > 0, !state.ownedDecor.contains(id) {
            guard pay(.coins(decor.coins)) else { return refuse(.cantAfford) }
            state.ownedDecor.insert(id)
            log.append(.bought(id))
        }
        state.shownDecor[decor.slot] = id
        log.append(.decorated(slot: decor.slot, id: id))
    }

    mutating func startNextChapter() {
        guard chapterDone, book.chapters.indices.contains(state.chapter + 1) else { return refuse(.notPossible) }
        state.chapter += 1
        log.append(.chapterStarted(state.chapter))
        deliverToDoorstep(book.chapters[state.chapter].arrives)
        fillWishes()
    }
}
