import Foundation

extension Engine {
    // MARK: Time

    /// Brings the world up to `now`: sunshine and a new day. Nothing else waits for a clock.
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
        newDayIfNeeded(now)
    }

    mutating func newDayIfNeeded(_ now: Date) {
        guard now >= state.dayEnds else { return }
        let calendar = Calendar.current
        state.dayEnds = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        state.boughtToday = [:]
    }

    // MARK: Coins, stars and levels

    mutating func pay(_ coins: Int) -> Bool {
        guard state.coins >= coins else {
            refuse(.cantAfford)
            return false
        }
        state.coins -= coins
        return true
    }

    mutating func earn(_ kind: Currency, _ amount: Int, from spot: Spot? = nil) {
        guard amount > 0 else { return }
        switch kind {
        case .coins: state.coins += amount
        case .energy: state.energy += amount
        case .xp: state.xp += amount
        }
        log.append(.earned(kind, amount, from: spot))
        if kind == .xp { levelUpIfReady() }
    }

    mutating func grant(_ reward: Reward) {
        earn(.coins, reward.coins)
        earn(.energy, reward.energy)
        deliver(reward.items.map { make($0) })
        for booster in reward.boosters { gain(booster) }
        earn(.xp, reward.xp)
    }

    /// What reaching this level brings. The road has no end: past the last stone, they begin again from its second half.
    public func reward(forLevel level: Int) -> Reward {
        let list = rules.levelRewards
        guard level > 1, !list.isEmpty else { return Reward() }
        let half = max(1, list.count / 2), i = level - 2
        return i < list.count ? list[i] : list[list.count - half + (i - list.count) % half]
    }

    private mutating func levelUpIfReady() {
        while let need = xpForNextLevel, need > 0, state.xp >= need {
            state.xp -= need
            state.level += 1
            let reward = reward(forLevel: state.level)
            log.append(.leveledUp(state.level, reward))
            grant(reward)
        }
    }

    mutating func buySlot() {
        guard let price = nextSlotPrice else { return refuse(.soldOut) }
        guard pay(price) else { return }
        state.storage.append(nil)
        log.append(.slotBought)
    }

    mutating func buyOffer(_ id: String) {
        guard let offer = book.offers.first(where: { $0.id == id }) else { return refuse(.notPossible) }
        guard state.boughtToday[id, default: 0] < offer.perDay else { return refuse(.soldOut) }
        state.promises[offer.promise, default: 0] += 1
        state.boughtToday[id, default: 0] += 1
        log.append(.bought(id))
        grant(offer.reward)
    }

    /// Somebody in town heard about the new furniture.
    mutating func openPost() {
        guard !state.post.isEmpty, !book.post.isEmpty else { return refuse(.notPossible) }
        log.append(.postOpened(state.post.removeFirst()))
        grant(book.post[state.postOpened % book.post.count])
        state.postOpened += 1
    }

    // MARK: Market

    mutating func refreshMarket() {
        state.wishesToMarket = rules.marketEvery
        let families = book.ordered(cast.filter { book.makerOf[$0] != nil })
        guard !families.isEmpty else { return }
        state.market = (0..<rules.marketSlots).map { i in
            let chain = book.chains[families[(i + Int(state.random.next() % 2)) % families.count]]!
            let item = book[chain.item(min(chain.top - 2, 2 + state.level / 6 + i / 2))]
            return MarketDeal(item: item.id, coins: max(4, Int((item.cost * 1.4).rounded())), left: item.tier <= 3 ? 3 : 1)
        }
        log.append(.marketChanged)
    }

    mutating func buyDeal(_ i: Int) {
        guard state.market.indices.contains(i), state.market[i].left > 0 else { return refuse(.soldOut) }
        guard pay(state.market[i].coins) else { return }
        state.market[i].left -= 1
        log.append(.bought("deal.\(i)"))
        deliver([make(state.market[i].item)])
    }

    // MARK: Wishes

    mutating func fillWishes() {
        let most = state.chapter == 0 && rules.wishesAtFirst.indices.contains(state.part) ? rules.wishesAtFirst[state.part] : rules.wishTaps.count
        for size in rules.wishTaps.indices.prefix(most) where !state.wishes.contains(where: { $0.size == size }) {
            guard let wish = newWish(size) else { continue }
            state.wishes.insert(wish, at: min(size, state.wishes.count))
            log.append(.wishArrived(wish))
        }
    }

    /// When a new project opens, nobody insists on what it's made of. Whatever could be given right now stays.
    private mutating func makeWayForProjects() {
        guard rules.wishGap > 0 else { return }
        let scarce = scarce
        func isInTheWay(_ id: ItemID) -> Bool { scarce.contains(book[id].chain) && (isProjectWork(id) || source(of: book[id].chain) != nil && !openNeeds.contains { book[$0].chain == book[id].chain }) }
        let stay = state.wishes.filter { spots(for: $0.needs) != nil || !$0.needs.contains(where: isInTheWay) }
        state.wishes = stay
        fillWishes()
    }

    /// Leaves alone what projects are short of, unless there's nothing else to ask for.
    /// A wish asks for something about its size, and not for what was just given or given back, while anything else will do.
    private mutating func newWish(_ size: Int) -> Wish? {
        let budget = rules.wishTaps[size] * (0.8 + state.random.unit() * 0.4)
        // Not everybody talks about the same family either.
        let asked = Dictionary(grouping: state.wishes.flatMap(\.needs).map { book[$0].chain }, by: \.self).filter { $0.value.count > 1 }.keys
        let free = rules.wishGap > 0 ? cast.subtracting(scarce) : cast
        // How much of what was lately given each try remembers: all of it, only the last wish, then nothing.
        let tries: [(Set<ChainID>, clear: Bool, memory: Int, sized: Bool)] = [
            (free.subtracting(asked), true, 6, true), (cast.subtracting(asked), true, 6, true), (cast, true, 6, true), (cast, true, 2, true),
            (cast, true, 6, false), (cast, true, 2, false), (cast, false, 2, false), (cast, false, 0, false),
        ]
        for (families, clear, memory, sized) in tries {
            let clear = clear && rules.wishGap > 0, taken = wanted.union(state.lately.suffix(memory)).union(memory > 0 ? state.thanked : [])
            let able = families.filter { best(of: $0, for: budget, not: taken, clear: clear, sized: sized) != nil }
            if let wish = newWish(size, budget, from: able, clear: clear, memory: memory, sized: sized) { return wish }
        }
        return nil
    }

    private mutating func newWish(_ size: Int, _ budget: Double, from cast: Set<ChainID>, clear: Bool, memory: Int, sized: Bool) -> Wish? {
        let asking = Set(state.wishes.map(\.person))
        let able = book.tastes.filter { $0.chapters.contains(state.chapter) && $0.chains.contains(where: cast.contains) }, fresh = able.filter { !asking.contains($0.person) }
        guard var taste = state.random.pick(fresh.isEmpty ? able : fresh) else { return nil }
        // Two wishes never compete for the same thing.
        var taken = wanted.union(state.lately.suffix(memory)).union(memory > 0 ? state.thanked : [])

        var needs: [ItemID] = []
        if size < 2, state.random.chance(0.6), let found = somethingLyingAround(upTo: budget, not: taken, from: cast, clear: clear) {
            needs = [found]
            let chain = book[found].chain
            if !taste.chains.contains(chain), let fan = state.random.pick(able.filter { $0.chains.contains(chain) }) { taste = fan }
        } else {
            let liked = taste.chains.filter(cast.contains), busy = Set(state.wishes.flatMap(\.needs).map { book[$0].chain }), quiet = liked.filter { !busy.contains($0) }
            guard let first = state.random.pick(quiet.isEmpty ? liked : quiet) else { return nil }
            let second = size > 0 && state.random.chance(size == rules.wishTaps.count - 1 ? 0.6 : 0.4) ? state.random.pick(liked.filter { $0 != first }) : nil
            // The first need takes the larger share, so a wish has one clear goal.
            for (family, share) in [(first, second == nil ? 1 : 0.68), (second, 0.32)] {
                guard let family, let need = best(of: family, for: budget * share, not: taken, clear: clear, sized: sized && family == first) else { continue }
                needs.append(need)
                taken.insert(need)
            }
        }
        guard !needs.isEmpty else { return nil }

        let effort = needs.reduce(0) { $0 + taps(for: $1) }
        defer { state.nextID += 1 }
        var wish = Wish(
            id: state.nextID, person: taste.person, line: Int(state.random.next() % UInt64(max(1, taste.lines.count))), size: size, needs: needs,
            reward: Reward(coins: Int((effort * rules.wishCoins + 3).rounded()), energy: min(rules.wishSunshine[size], Int((effort * rules.wishSunshineShare).rounded())), xp: Int((effort * 0.6 + 2).rounded())), ribbon: nil
        )
        if size == rules.wishTaps.count - 1, !rules.ribbons.isEmpty {
            let prize = rules.ribbons[state.ribbons % rules.ribbons.count]
            wish.ribbon = if case let .thing(id) = prize { .thing(resolve(id)) } else { prize }
        }
        return wish
    }

    /// The highest level this many taps can pay for. Something that nobody has been given yet comes first, if it isn't much smaller.
    /// When it has to be about the size of the wish, nothing much smaller will do, though up to twice as big will.
    private func best(of family: ChainID, for budget: Double, not taken: Set<ItemID>, clear: Bool, sized: Bool = false) -> ItemID? {
        let options = book.chains[family]!.items.filter { book[$0].isGood && (2...rules.wishTop).contains(book[$0].tier) && !book.isHeirloom($0) && !taken.contains($0) && !(clear && isProjectWork($0)) }
        let payable = options.filter { taps(for: $0) <= budget * 1.3 }, big = payable.filter { taps(for: $0) >= budget * 0.4 }
        let bigger = options.first { taps(for: $0) >= budget * 0.4 && taps(for: $0) <= budget * 2 }
        return big.last { !state.given.contains($0) } ?? big.last ?? (sized ? bigger : payable.last ?? options.first)
    }

    /// Small wishes like to ask for what's already there, or one merge away. So lonely things find somebody.
    private mutating func somethingLyingAround(upTo budget: Double, not taken: Set<ItemID>, from cast: Set<ChainID>, clear: Bool) -> ItemID? {
        var found: [ItemID] = []
        for spot in state.cells.indices where isLoose(spot) {
            let item = item(at: spot)!
            guard item.isGood, item.tier >= 3, cast.contains(item.chain) else { continue }
            let choice = item.next.flatMap { state.random.chance(0.5) ? $0 : nil } ?? item.id
            if !taken.contains(choice), book[choice].tier <= rules.wishTop, !book.isHeirloom(choice), !(clear && isProjectWork(choice)), taps(for: choice) <= budget * 1.6 { found.append(choice) }
        }
        let new = found.filter { !state.given.contains($0) }
        return state.random.pick(new.isEmpty ? found : new)
    }

    /// What open projects need that isn't on the board yet.
    private var stillMissing: [ItemID] {
        openProjects.flatMap { p in
            let needs = needs(of: p)
            return zip(needs, readiness(needs)).filter { !$0.1 }.map(\.0)
        }
    }

    /// Families an open project is still short of, with whatever they're made from, and whatever would use them up.
    var scarce: Set<ChainID> {
        let missing = stillMissing, short = Set(bigNeeds.filter(missing.contains).map { book[$0].chain }), sources = short.union(short.compactMap { source(of: $0) })
        return sources.union(cast.filter { family in source(of: family).map(sources.contains) ?? false })
    }

    /// Berries grow on a bush, and the bush is a green thing.
    private func source(of family: ChainID) -> ChainID? { book.bundleOf[family].map { book[$0].chain } }

    /// What open projects need, without what's made in no time.
    private var bigNeeds: [ItemID] { openNeeds.filter { taps(for: $0) > rules.wishTaps[0] } }

    /// A big step towards something a project waits for.
    private func isProjectWork(_ id: ItemID) -> Bool {
        let item = book[id]
        return bigNeeds.contains { book[$0].chain == item.chain && item.tier > book[$0].tier - rules.wishGap }
    }

    /// What somebody gives back for a wish: a piece of whatever a project still needs most. It's smaller than what was given, so wishes can never feed each other, and never the finished thing.
    public func thanks(for wish: Wish) -> ItemID? {
        let given = Set(wish.needs.map { book[$0].chain }), level = wish.needs.map { book[$0].tier }.max()! - rules.thanksBelow
        guard rules.thanksBelow > 0, level > 0 else { return nil }
        let missing = stillMissing.filter { book[$0].tier > 1 }
        let others = missing.filter { !given.contains(book[$0].chain) }
        guard let need = (others.isEmpty ? missing : others).max(by: { taps(for: $0) < taps(for: $1) }) else { return nil }
        return book.chains[book[need].chain]!.item(min(level, book[need].tier - 1))
    }

    mutating func giveWish(_ id: Int, first: Spot? = nil) {
        guard let i = state.wishes.firstIndex(where: { $0.id == id }), let spots = spots(for: state.wishes[i].needs, first: first) else { return refuse(.notPossible) }
        let wish = state.wishes.remove(at: i), thanks = thanks(for: wish)
        for s in spots { state.cells[s].piece = nil }
        state.given.formUnion(wish.needs)
        state.lately = Array((state.lately + wish.needs).suffix(6))
        if let thanks { state.thanked = Array((state.thanked + [thanks]).suffix(2)) }
        state.stats.wishes += 1
        log.append(.wishGranted(wish, from: spots))
        if let thanks {
            let piece = make(thanks)
            place(piece, at: spots[0])
            log.append(.thanked(piece, by: wish.person, at: spots[0]))
        }
        grant(wish.reward)
        if let ribbon = wish.ribbon {
            state.ribbons += 1
            switch ribbon {
            case let .thing(id): deliver([make(id)])
            case let .booster(booster): gain(booster)
            case let .give(kind, amount): earn(kind, amount)
            }
        }
        state.wishesToMarket -= 1
        if state.wishesToMarket <= 0 { refreshMarket() }
        replaceWish(wish.size, at: i)
    }

    mutating func swapWish(_ id: Int) {
        guard let i = state.wishes.firstIndex(where: { $0.id == id }) else { return refuse(.notPossible) }
        guard pay(swapPrice(state.wishes[i])) else { return }
        let old = state.wishes.remove(at: i)
        state.lately = Array((state.lately + old.needs).suffix(6))
        replaceWish(old.size, at: i)
    }

    private mutating func replaceWish(_ size: Int, at i: Int) {
        guard let wish = newWish(size) else { return }
        state.wishes.insert(wish, at: min(i, state.wishes.count))
        log.append(.wishArrived(wish))
    }

    // MARK: Projects, parts and chapters

    /// Takes whatever is there for it. With the last part it's finished.
    mutating func giveProject(_ id: ProjectID, first: Spot? = nil) {
        guard let project = openProjects.first(where: { $0.id == id }) else { return refuse(.notPossible) }
        let spots = ready(for: project, first: first), isLast = canFinish(project)
        guard !spots.isEmpty else { return refuse(.notPossible) }
        let parts = spots.compactMap { piece(at: $0)?.item }
        for s in spots { state.cells[s].piece = nil }
        guard isLast else {
            state.handed[id, default: []] += parts
            return log.append(.handedIn(project, parts, from: spots))
        }
        state.handed[id] = nil
        state.placed.append(id)
        log.append(.projectDone(project, from: spots))
        if let trick = project.teaches {
            tricks.append(trick)
            log.append(.learned(trick))
        }
        grant(project.reward)
        if !book.post.isEmpty {
            state.post.append(id)
            log.append(.postArrived)
        }
        defer { makeWayForProjects() }
        let chapter = book.chapters[state.chapter]
        guard let part, part.projects.allSatisfy({ isPlaced($0.id) }) else { return }
        if state.part + 1 < chapter.parts.count {
            state.part += 1
            beginPart()
        } else if state.chaptersFinished == state.chapter {
            state.chaptersFinished += 1
            log.append(.chapterFinished(state.chapter))
            grant(chapter.reward)
            if storyDone { unpack(rowsOpen) }
        }
    }

    mutating func startNextChapter() {
        guard chapterDone, book.chapters.indices.contains(state.chapter + 1) else { return refuse(.notPossible) }
        state.chapter += 1
        state.part = 0
        log.append(.chapterStarted(state.chapter))
        unpack(rowsOpen)
        beginPart()
        makeWayForProjects()
    }

    private var rowsOpen: Int { rules.rowsByChapter[min(storyDone ? book.chapters.count : state.chapter, rules.rowsByChapter.count - 1)] }

    private mutating func unpack(_ rows: Int) {
        for spot in state.cells.indices where state.cells[spot].cover == .shut && spot / rules.columns >= rules.rows - min(rows, rules.rows) { state.cells[spot].cover = .covered }
    }

    private mutating func beginPart() {
        log.append(.partStarted(chapter: state.chapter, part: state.part))
        for id in part?.arrives ?? [] { welcome(id) }
        recast()
        bringBoxes()
        deliver((part?.brings ?? []).map { make($0) })
        refreshMarket()
    }

    /// The van brings boxes. They land on the outermost free cells, and enough room stays to play.
    public mutating func bringBoxes() {
        guard state.chapter > 0, !book.boxes.isEmpty else { return }
        let there = state.cells.count { $0.cover == .covered }, most = rules.boxesByPart[min(state.part, rules.boxesByPart.count - 1)]
        let count = min(most - there, freeSpots.count - rules.roomKept)
        guard count > 0 else { return }
        let middle = (Double(rules.rows - 1) / 2, Double(rules.columns - 1) / 2)
        func fromTheMiddle(_ s: Spot) -> Double { max(abs(Double(s / rules.columns) - middle.0) / middle.0, abs(Double(s % rules.columns) - middle.1) / middle.1) }
        let order = freeSpots.shuffled(using: &state.random).sorted { fromTheMiddle($0) > fromTheMiddle($1) }
        for spot in order.prefix(count) {
            let inside: Piece? = if case let .thing(id) = book.boxes.pick(&state.random) { make(id) } else { nil }
            state.cells[spot] = CellState(cover: .covered, piece: inside)
        }
    }

    /// A producer comes to the house. If it's here already, it grows at least as far.
    private mutating func welcome(_ id: ItemID) {
        guard let mine = look(of: book[id].chain) else {
            let producer = make(id)
            guard let spot = nearestFree(to: front) else { return deliver([producer]) }
            place(producer, at: spot)
            return log.append(.appeared(producer, at: spot))
        }
        guard mine.tier < book[id].tier else { return }
        let grown = book[id]
        func grow(_ piece: Piece) -> Piece {
            guard piece.item == mine.id else { return piece }
            var p = piece
            (p.item, p.fed) = (grown.id, 0)
            return p
        }
        for spot in state.cells.indices {
            guard let piece = state.cells[spot].piece, piece.item == mine.id else { continue }
            state.cells[spot].piece = grow(piece)
            log.append(.grew(spot, from: spot, grow(piece)))
        }
        state.storage = state.storage.map { $0.map(grow) }
        state.shelf = state.shelf.map(grow)
        state.doorstep = state.doorstep.map(grow)
    }

    /// Brings a game that was saved with other content in line with this one. A game that already is stays as it was.
    public mutating func catchUp() {
        defer { log = [] }
        state.placed = state.placed.filter { book.projects[$0] != nil }
        state.chapter = min(state.chapter, book.chapters.count - 1)
        let parts = book.chapters[state.chapter].parts
        state.part = parts.firstIndex { !$0.projects.allSatisfy { isPlaced($0.id) } } ?? parts.count - 1
        tricks = state.placed.compactMap { book.projects[$0]?.teaches }
        for (c, chapter) in book.chapters.enumerated() {
            for (n, part) in chapter.parts.enumerated() where (c, n) <= (state.chapter, state.part) { part.arrives.forEach { welcome($0) } }
        }
        unpack(rowsOpen)
        recast(keepingSupper: true)
        if state.market.isEmpty || state.market.contains(where: { !cast.contains(book[$0.item].chain) }) { refreshMarket() }
    }

    /// One family of her choice may always stay out. After the story she picks them all.
    public var mostFavourites: Int { storyDone ? 6 : 1 }

    mutating func setFavourites(_ families: [ChainID]) {
        guard families.count <= mostFavourites, families.allSatisfy({ book.makerOf[$0].map { look(of: $0) != nil } ?? (book.bundleOf[$0] != nil) }) else { return refuse(.notPossible) }
        state.favourites = families
        recast()
    }

    /// A moving evening: whatever the new part doesn't need goes to rest, and what it does need comes back with everything that went with it.
    /// When the game is only opened again, a supper that has started stays as it is.
    public mutating func recast(keepingSupper: Bool = false) {
        let cast = cast, keeps = keepingSupper && state.hasShopped
        func needed(_ producer: ChainID) -> Bool { book.firstLook(of: producer)?.workshop?.makes.contains(where: cast.contains) ?? true }
        /// Which basket it belongs in, or nil if it stays.
        func basket(_ piece: Piece) -> ChainID? {
            let item = book[piece.item]
            if item.isPart { return needed(item.chain) ? nil : item.chain }
            return item.isGood && !cast.contains(item.chain) && !book.guests.contains(item.chain) ? item.chain : nil
        }

        var resting: [ChainID] = [], back: [ChainID] = []
        for spot in state.cells.indices {
            guard let piece = state.cells[spot].piece else { continue }
            let item = book[piece.item]
            switch state.cells[spot].cover {
            case .open:
                if isForSupper(item) {
                    if keeps { continue }
                    state.hasShopped = false
                }
                if item.isProducer, !needed(item.chain) {
                    state.shelf.append(piece)
                    state.cells[spot].piece = nil
                    resting.append(item.chain)
                } else if let basket = basket(piece), piece.id != state.nap?.on {
                    state.baskets[basket, default: []].append(piece)
                    state.cells[spot].piece = nil
                }
            case .wrapped: if item.isGood, !cast.contains(item.chain) { state.cells[spot].piece = make(ItemID("?good.\(item.tier)")) }
            case .covered, .shut: break
            }
        }
        let waiting = state.doorstep
        func stays(_ piece: Piece) -> Bool { basket(piece) == nil || keeps && isForSupper(book[piece.item]) }
        for piece in waiting where !stays(piece) { state.baskets[basket(piece)!, default: []].append(piece) }
        state.doorstep = waiting.filter(stays)

        func comeBack(_ piece: Piece, _ e: inout Engine) {
            if let spot = e.nearestFree(to: e.front), e.freeSpots.count > 8 || e.book[piece.item].isProducer { e.state.cells[spot].piece = piece } else { e.state.doorstep.append(piece) }
        }
        let shelf = state.shelf
        state.shelf = shelf.filter { !needed(book[$0.item].chain) }
        for piece in shelf where needed(book[piece.item].chain) {
            comeBack(piece, &self)
            back.append(book[piece.item].chain)
        }
        for family in book.ordered(Set(state.baskets.keys)) where cast.contains(family) || (book.producers.contains(family) && needed(family)) {
            for piece in state.baskets.removeValue(forKey: family) ?? [] { comeBack(piece, &self) }
        }
        if !resting.isEmpty || !back.isEmpty { log.append(.recast(resting: resting, back: back)) }
        state.wishes = state.wishes.filter { wish in wish.needs.allSatisfy { cast.contains(book[$0].chain) } }
        fillWishes()
    }
}
