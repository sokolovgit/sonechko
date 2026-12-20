import Foundation

/// The rules. Deterministic: the same state, action and time always give the same result.
public struct Engine: Sendable {
    public let book: Rulebook
    public internal(set) var state: GameState
    var log: [Happening] = []
    /// Games to go back to, the latest last. Not saved.
    private var past: [GameState] = []

    var rules: Balance { book.balance }

    public init(book: Rulebook, state: GameState) {
        self.book = book
        self.state = state
    }

    public init(book: Rulebook, seed: UInt64, now: Date) {
        self.book = book
        let b = book.balance
        var state = GameState(
            random: SeededRandom(seed: seed), cells: [], storage: Array(repeating: nil, count: b.freeSlots),
            energy: b.energyCap, energyDate: now, coins: b.startCoins, gems: b.startGems, mergesToLadybug: b.luckyEveryMerges
        )
        state.cells = book.start.map { _ in CellState(cover: .open, piece: nil) }
        self.state = state
        for (spot, cell) in book.start.enumerated() {
            switch cell {
            case .empty: break
            case let .item(id):
                self.state.cells[spot].piece = make(id)
                self.state.seen.insert(id)
            case let .wrapped(id): self.state.cells[spot] = CellState(cover: .wrapped, piece: make(id))
            case let .covered(id): self.state.cells[spot] = CellState(cover: .covered, piece: id.map { make($0) })
            }
        }
        newDayIfNeeded(now)
        fillWishes()
        refreshMarket(now)
        log = []
    }

    /// The one way to change a game.
    @discardableResult
    public mutating func perform(_ action: Action, at now: Date) -> [Happening] {
        log = []
        defer { log = [] }
        if action == .undo {
            undo(now)
            return log
        }
        let before = state
        pass(now)
        switch action {
        case let .tap(spot): tap(spot, now)
        case let .merge(from, to): merge(from, to, now)
        case let .move(from, to): move(from, to)
        case let .use(from, on): use(from, on, now)
        case let .sell(spot): sell(spot)
        case let .stow(spot, slot): stow(spot, slot)
        case let .unstow(slot, to): unstow(slot, to)
        case .buySlot: buySlot()
        case .takeFromDoorstep: takeFromDoorstep()
        case let .keepBubble(spot): keepBubble(spot)
        case let .popBubble(spot): popBubble(spot)
        case let .skipWait(spot): skipWait(spot, now)
        case let .giveWish(id): giveWish(id)
        case let .swapWish(id): swapWish(id)
        case let .giveProject(id): giveProject(id)
        case let .setStyle(id, style): setStyle(id, style)
        case let .useDecor(id): useDecor(id)
        case .startNextChapter: startNextChapter()
        case let .claimDiscovery(id): claimDiscovery(id)
        case .claimDaily: claimDaily()
        case .buyEnergy: buyEnergy()
        case let .buyOffer(id): buyOffer(id)
        case let .buyDeal(i): buyDeal(i)
        case .catchLadybug: startLucky(now)
        case .pauseLucky: pauseLucky(now)
        case .resumeLucky: resumeLucky(now)
        case .tick, .undo: break
        }
        remember(before, action)
        return log
    }

    // MARK: Undo

    public var undoSteps: Int { past.count }
    public var canUndo: Bool { !past.isEmpty }

    /// Nothing from before this moment can be undone any more.
    public mutating func forget() { past = [] }

    /// Steps on the board can be taken back. Whatever is given, bought or claimed in between is final.
    private mutating func remember(_ before: GameState, _ action: Action) {
        guard action != .tick, !log.contains(where: { if case .refused = $0 { true } else { false } }) else { return }
        switch action {
        case .tap, .merge, .move, .use, .sell, .stow, .unstow, .takeFromDoorstep, .popBubble, .keepBubble: past = (past + [before]).suffix(rules.undoSteps)
        case .pauseLucky, .resumeLucky: if state.luckyUntil != before.luckyUntil || state.luckyPaused != before.luckyPaused { past = [] }
        default: past = []
        }
    }

    /// The random numbers go back too, so the same tap gives the same thing again.
    private mutating func undo(_ now: Date) {
        guard let before = past.popLast() else { return refuse(.notPossible) }
        state = before
        pass(now)
        log.append(.undone)
    }

    // MARK: Looking at the board

    public func piece(at spot: Spot) -> Piece? {
        guard state.cells.indices.contains(spot), state.cells[spot].cover == .open else { return nil }
        return state.cells[spot].piece
    }

    public func item(at spot: Spot) -> Item? { piece(at: spot).map { book[$0.item] } }

    public func isFree(_ spot: Spot) -> Bool { state.cells[spot].cover == .open && state.cells[spot].piece == nil }

    public var freeSpots: [Spot] { state.cells.indices.filter(isFree) }

    public func neighbours(_ spot: Spot) -> [Spot] {
        let r = spot / rules.columns, c = spot % rules.columns
        return [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]
            .filter { (0..<rules.rows).contains($0.0) && (0..<rules.columns).contains($0.1) }
            .map { $0.0 * rules.columns + $0.1 }
    }

    public func canMerge(_ from: Spot, _ to: Spot) -> Bool {
        guard from != to, let a = piece(at: from), !a.isBubble, let b = state.cells[to].piece, !b.isBubble,
              state.cells[to].cover != .covered, a.item == b.item, book[a.item].next != nil else { return false }
        return book[a.item].isProducer || (a.readyAt == nil && b.readyAt == nil)
    }

    /// Merges that are possible right now, each piece counted once. The first is an open piece, the second may be wrapped.
    /// What someone is waiting for comes first, then the highest level, then whatever frees a wrapped thing, then the closest together.
    public var pairs: [(from: Spot, to: Spot)] {
        var groups: [ItemID: (open: [Spot], wrapped: [Spot])] = [:]
        for spot in state.cells.indices where state.cells[spot].cover != .covered {
            guard let piece = state.cells[spot].piece, !piece.isBubble else { continue }
            if state.cells[spot].cover == .open { groups[piece.item, default: ([], [])].open.append(spot) } else { groups[piece.item, default: ([], [])].wrapped.append(spot) }
        }
        var found: [(from: Spot, to: Spot)] = []
        for (_, group) in groups.sorted(by: { book[$0.key].rank < book[$1.key].rank }) {
            var open = group.open
            for target in group.wrapped { if let i = open.firstIndex(where: { canMerge($0, target) }) { found.append((open.remove(at: i), target)) } }
            while open.count > 1 {
                let a = open.removeFirst()
                if let i = open.firstIndex(where: { canMerge(a, $0) }) { found.append((a, open.remove(at: i))) }
            }
        }
        let wantedChains = Set(wanted.map { book[$0].chain })
        func order(_ p: (from: Spot, to: Spot)) -> (Int, Int, Int, Int) {
            let item = book[state.cells[p.from].piece!.item], c = rules.columns
            return (wantedChains.contains(item.chain) ? 0 : 1, -item.tier, state.cells[p.to].cover == .wrapped ? 0 : 1, abs(p.from / c - p.to / c) + abs(p.from % c - p.to % c))
        }
        return found.sorted { order($0) < order($1) }
    }

    /// Whether dropping the piece at `from` onto `on` does something special.
    public func canUse(_ from: Spot, on: Spot) -> Bool {
        guard from != on, let tool = item(at: from), piece(at: from)?.isBubble == false, let target = piece(at: on), !target.isBubble else { return false }
        let item = book[target.item]
        if canFeed(tool, target) { return true }
        switch tool.role {
        case .booster(.joker): return item.isPlain && item.next != nil
        case .booster(.scissors): return item.isPlain && item.tier > 1
        default: return false
        }
    }

    /// Smaller members of a producer's own family can be fed to it.
    func canFeed(_ food: Item, _ target: Piece) -> Bool {
        let item = book[target.item]
        return item.isProducer && item.next != nil && food.chain == item.chain && food.tier < item.tier
    }

    public func foodNeeded(_ id: ItemID) -> Int? {
        let item = book[id]
        return item.isProducer && item.next != nil ? rules.feeding[item.tier] ?? 1 << (item.tier - 1) : nil
    }

    public func spots(holding id: ItemID) -> [Spot] {
        state.cells.indices.filter { piece(at: $0).map { $0.item == id && !$0.isBubble } ?? false }
    }

    /// Board cells that would fulfil these needs, or nil if something is missing.
    public func spots(for needs: [ItemID]) -> [Spot]? {
        var used: Set<Spot> = []
        for need in needs {
            guard let spot = spots(holding: need).first(where: { !used.contains($0) }) else { return nil }
            used.insert(spot)
        }
        return needs.isEmpty ? nil : used.sorted()
    }

    /// How many of each need are already on the board, in order.
    public func readiness(_ needs: [ItemID]) -> [Bool] {
        var left: [ItemID: Int] = [:]
        return needs.map { need in
            left[need, default: spots(holding: need).count] -= 1
            return left[need]! >= 0
        }
    }

    public var openProjects: [Project] {
        guard book.chapters.indices.contains(state.chapter) else { return [] }
        return book.chapters[state.chapter].projects.filter { p in
            state.placed[p.id] == nil && p.after.allSatisfy { state.placed[$0] != nil }
        }
    }

    public var chapterDone: Bool { state.chaptersFinished > state.chapter }

    /// Items some open wish or project needs right now.
    public var wanted: Set<ItemID> { Set(state.wishes.flatMap(\.needs) + openProjects.flatMap(\.needs)) }

    public var xpForNextLevel: Int? { rules.levels.indices.contains(state.level - 1) ? rules.levels[state.level - 1] : nil }

    public func isLucky(at now: Date) -> Bool { state.luckyUntil.map { $0 > now } ?? (state.luckyPaused != nil) }

    /// Chains that can be made with the producers the player owns.
    public var openChains: Set<ChainID> {
        var items = Set((state.cells.compactMap { $0.cover == .open ? $0.piece : nil } + state.storage.compactMap { $0 } + state.doorstep).map(\.item))
        items = items.filter { book[$0].isProducer }
        var chains: Set<ChainID> = []
        for id in items {
            guard case let .producer(drops, _, _, _) = book[id].role else { continue }
            chains.formUnion(drops.entries.map { book[$0.item].chain }.filter { !isProducerChain($0) })
        }
        for _ in 0..<2 {
            for (chain, makers) in book.producerOf where makers.contains(where: { !book[$0].isProducer && chains.contains(book[$0].chain) }) { chains.insert(chain) }
        }
        return chains.subtracting(book.specialChains)
    }

    public func energyWait(at now: Date) -> TimeInterval? {
        guard state.energy < rules.energyCap else { return nil }
        return max(0, rules.energyEvery - now.timeIntervalSince(state.energyDate))
    }

    public func skipPrice(_ spot: Spot, at now: Date) -> Int? {
        guard let ready = state.cells[spot].piece?.readyAt, ready > now else { return nil }
        return max(1, Int((ready.timeIntervalSince(now) / rules.skipSecondsPerGem).rounded(.up)))
    }

    /// Coins for keeping what's in a bubble, and what popping it pays.
    public func bubblePrice(_ id: ItemID) -> Int { max(8, Int((book[id].cost * 0.9).rounded(.up))) }
    public func popWorth(_ id: ItemID) -> Int { max(1, Int((2.4 * pow(2.45, Double(book[id].tier - 4))).rounded())) }

    public func sellPrice(_ id: ItemID) -> Int? {
        let item = book[id]
        switch item.role {
        case .producer: return nil
        case .plain, .bundle: return max(1, Int((pow(2, Double(item.tier - 1)) * 0.22).rounded()))
        default: return 1
        }
    }

    public var energyPrice: Int { rules.energyGems[min(state.refillsToday, rules.energyGems.count - 1)] }
    public var nextSlotPrice: Offer.Price? {
        let bought = state.storage.count - rules.freeSlots
        return rules.slotPrices.indices.contains(bought) ? rules.slotPrices[bought] : nil
    }
    public func swapPrice(_ wish: Wish) -> Int { max(5, wish.reward.coins / 2) }

    // MARK: Making things

    mutating func make(_ wanted: ItemID) -> Piece {
        let id = resolve(wanted)
        defer { state.nextID += 1 }
        return Piece(id: state.nextID, item: id, charges: maxCharges(id))
    }

    /// Turns a wildcard into a real item that's useful right now.
    /// `?plain.3` is a tier-3 item from a chain the player can make, `?part.2` a producer part they can use.
    mutating func resolve(_ id: ItemID) -> ItemID {
        if book.items[id] != nil { return id }
        let parts = id.rawValue.dropFirst().split(separator: ".")
        let tier = parts.count > 1 ? Int(parts[1]) ?? 1 : 1
        let pool = book.ordered(parts.first == "part" ? ownedProducerChains : openChains)
        guard !pool.isEmpty else { return book.coinItems[0] }
        let chain = book.chains[pool[Int(state.random.next() % UInt64(pool.count))]]!
        return chain.item(min(tier, chain.top))
    }

    var ownedProducerChains: Set<ChainID> {
        Set((state.cells.compactMap(\.piece) + state.storage.compactMap { $0 } + state.doorstep).map(\.item).filter { book[$0].isProducer }.map { book[$0].chain })
    }

    public func maxCharges(_ id: ItemID) -> Int {
        switch book[id].role {
        case let .producer(_, capacity, _, _): capacity
        case let .bundle(_, count, _), let .parcel(_, count, _): count
        default: 0
        }
    }

    public func isProducerChain(_ id: ChainID) -> Bool { book.families.contains(id) }

    mutating func place(_ piece: Piece, at spot: Spot) {
        state.cells[spot].piece = piece
        discover(piece.item)
    }

    mutating func discover(_ id: ItemID) {
        guard state.seen.insert(id).inserted, !book.chains[book[id].chain]!.isSpecial else { return }
        log.append(.discovered(id))
    }

    mutating func refuse(_ why: Refusal, _ spot: Spot? = nil) { log.append(.refused(why, at: spot)) }

    /// The free cell closest to `spot`; ties are broken by the game's own random numbers.
    mutating func nearestFree(to spot: Spot) -> Spot? {
        let r = spot / rules.columns, c = spot % rules.columns
        let free = freeSpots.map { s -> (Spot, Int) in
            let dr = s / rules.columns - r, dc = s % rules.columns - c
            return (s, dr * dr + dc * dc)
        }
        guard let best = free.map(\.1).min() else { return nil }
        let ties = free.filter { $0.1 == best }.map(\.0)
        return ties[Int(state.random.next() % UInt64(ties.count))]
    }
}
