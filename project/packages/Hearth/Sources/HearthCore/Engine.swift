import Foundation

/// The rules. Deterministic: the same state, action and time always give the same result.
public struct Engine: Sendable {
    public let book: Rulebook
    public internal(set) var state: GameState
    var log: [Happening] = []
    /// What the board has learned from the furniture at home.
    public internal(set) var tricks: [Trick] = []
    /// Games to go back to, the latest last. Not saved.
    private var past: [GameState] = []

    var rules: Balance { book.balance }

    public init(book: Rulebook, state: GameState) {
        self.book = book
        self.state = state
        tricks = state.placed.compactMap { book.projects[$0]?.teaches }
    }

    public init(book: Rulebook, seed: UInt64, now: Date) {
        let b = book.balance
        var state = GameState(
            random: SeededRandom(seed: seed), cells: [], storage: Array(repeating: nil, count: b.freeSlots),
            energy: b.energyCap, energyDate: now, coins: b.startCoins, mergesToLadybug: b.ladybugEvery
        )
        state.cells = book.start.map { _ in CellState(cover: .open) }
        self.init(book: book, state: state)
        for (spot, cell) in book.start.enumerated() {
            switch cell {
            case .empty: break
            case let .item(id):
                self.state.cells[spot].piece = make(id)
                self.state.seen.insert(id)
            case let .wrapped(id): self.state.cells[spot] = CellState(cover: .wrapped, piece: make(id))
            case let .covered(id): self.state.cells[spot] = CellState(cover: spot / b.columns >= b.rows - b.rowsByChapter[0] ? .covered : .shut, piece: id.map { make($0) })
            }
        }
        newDayIfNeeded(now)
        fillWishes()
        refreshMarket()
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
        case let .use(from, on): use(from, on)
        case let .useBooster(booster, spot): useBooster(booster, spot, now)
        case .pawsStep: pawsStep(now)
        case .stopPaws: stopPaws()
        case let .sell(spot): sell(spot)
        case let .takeHome(spot): takeHome(spot)
        case let .serve(vessel, taste): serve(vessel, taste)
        case let .stow(spot, slot): stow(spot, slot)
        case let .unstow(slot, to): unstow(slot, to)
        case .buySlot: buySlot()
        case .takeFromDoorstep: takeFromDoorstep()
        case let .keepBubble(spot): keepBubble(spot)
        case let .popBubble(spot): popBubble(spot)
        case let .choose(spot, family): choose(spot, family)
        case let .setDouble(on): setDouble(on)
        case let .giveWish(id, spot): giveWish(id, first: spot)
        case let .swapWish(id): swapWish(id)
        case let .giveProject(id, spot): giveProject(id, first: spot)
        case .startNextChapter: startNextChapter()
        case let .setFavourites(families): setFavourites(families)
        case .openPost: openPost()
        case let .buyOffer(id): buyOffer(id)
        case let .buyDeal(i): buyDeal(i)
        case let .pay(coins, what): if pay(coins) { log.append(.bought(what)) }
        case let .receive(reward, _): grant(reward)
        case .catchLadybug: catchLadybug()
        case .tick, .undo: break
        }
        feedPieces()
        wakeAll()
        goShopping()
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
        guard !log.contains(where: { if case .refused = $0 { true } else { false } }) else { return }
        switch action {
        // Everything the cat merges belongs to the step that sent it out.
        case .tick, .pawsStep, .stopPaws, .setDouble, .choose: break
        case .tap, .merge, .move, .use, .useBooster, .sell, .stow, .unstow, .takeFromDoorstep, .popBubble, .keepBubble: past = (past + [before]).suffix(rules.undoSteps)
        default: past = []
        }
    }

    /// The random numbers go back too, so the same tap gives the same thing again.
    private mutating func undo(_ now: Date) {
        guard let before = past.popLast() else { return refuse(.notPossible) }
        state = before
        pass(now)
        wakeAll()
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

    public func neighbours(_ spot: Spot, diagonal: Bool = false) -> [Spot] {
        let r = spot / rules.columns, c = spot % rules.columns
        let around = [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)] + (diagonal ? [(r - 1, c - 1), (r - 1, c + 1), (r + 1, c - 1), (r + 1, c + 1)] : [])
        return around.filter { (0..<rules.rows).contains($0.0) && (0..<rules.columns).contains($0.1) }.map { $0.0 * rules.columns + $0.1 }
    }

    /// Something that can be picked up: open, not in a bubble, and without a cat on it.
    public func isLoose(_ spot: Spot) -> Bool { piece(at: spot).map { !$0.isBubble && $0.id != state.nap?.on } ?? false }

    public func canMerge(_ from: Spot, _ to: Spot) -> Bool {
        guard from != to, isLoose(from), state.cells.indices.contains(to), state.cells[to].shows, let a = piece(at: from), let b = state.cells[to].piece,
              !b.isBubble, b.id != state.nap?.on, a.item == b.item else { return false }
        // A parcel or a bush that has given something away is no longer a whole one.
        return book[a.item].next != nil && a.charges >= maxCharges(a.item) && b.charges >= maxCharges(b.item)
    }

    /// Merges that are possible right now, each piece counted once. The first is an open piece, the second may be wrapped.
    /// What someone is waiting for comes first, then the highest level, then whatever frees a wrapped thing, then the closest together.
    public var pairs: [(from: Spot, to: Spot)] {
        var groups: [ItemID: (open: [Spot], wrapped: [Spot])] = [:]
        for spot in state.cells.indices where state.cells[spot].shows {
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
        guard from != on, isLoose(from), isLoose(on), let piece = item(at: from), let target = item(at: on), case let .part(slot) = piece.role else { return false }
        return target.chain == piece.chain && target.grown != nil && !has(slot, self.piece(at: on)!)
    }

    /// Whether a producer already has this piece for its next look.
    public func has(_ slot: Int, _ producer: Piece) -> Bool { producer.fed & (1 << slot) != 0 }

    /// Whether a booster from the belt does anything here. Without a spot: whether it can be used at all.
    public func canUse(_ booster: Booster, on spot: Spot?) -> Bool {
        guard state.belt[booster, default: 0] > 0 else { return false }
        switch booster {
        case .paws: return state.pawsLeft == 0
        case .jar: return true
        case .joker, .scissors:
            guard let spot else { return true }
            guard isLoose(spot), let item = item(at: spot), item.isGood else { return false }
            return booster == .joker ? item.next != nil : item.tier > 1
        }
    }

    public func spots(holding id: ItemID) -> [Spot] {
        state.cells.indices.filter { piece(at: $0).map { $0.item == id && !$0.isBubble } ?? false }
    }

    /// Board cells that would fulfil these needs, or nil if something is missing. The piece at `first` is taken before its twins.
    public func spots(for needs: [ItemID], first: Spot? = nil) -> [Spot]? {
        var used: Set<Spot> = []
        for need in needs {
            let free = spots(holding: need).filter { !used.contains($0) }
            guard let spot = free.first(where: { $0 == first }) ?? free.first else { return nil }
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

    public func isPlaced(_ id: ProjectID) -> Bool { state.placed.contains(id) }

    /// The stretch of the story that's being played.
    public var part: Part? {
        guard book.chapters.indices.contains(state.chapter), book.chapters[state.chapter].parts.indices.contains(state.part) else { return nil }
        return book.chapters[state.chapter].parts[state.part]
    }

    public var openProjects: [Project] { part?.projects.filter { p in !isPlaced(p.id) && p.after.allSatisfy(isPlaced) } ?? [] }

    public var chapterDone: Bool { state.chaptersFinished > state.chapter }
    public var storyDone: Bool { state.chaptersFinished >= book.chapters.count }

    /// Families in play. Nobody asks for any other, and nothing else falls out of producers and parcels.
    public var cast: Set<ChainID> {
        let chosen = Set(state.favourites)
        return storyDone && !chosen.isEmpty ? chosen : Set(part?.families ?? []).union(chosen)
    }

    // MARK: Projects take things one at a time

    public enum Need: Sendable, Equatable { case given, here, missing }

    /// What a project is still waiting for.
    public func needs(of project: Project) -> [ItemID] { zip(project.needs, split(project)).filter { !$0.1 }.map(\.0) }

    /// Everything open projects still wait for.
    public var openNeeds: [ItemID] { openProjects.flatMap(needs) }

    /// How far along each of its needs is, in order.
    public func progress(of project: Project) -> [Need] {
        var waiting = readiness(needs(of: project))[...]
        return split(project).map { $0 ? .given : waiting.removeFirst() ? .here : .missing }
    }

    /// Where the things lie that it could take right now. The piece at `first` is taken before its twins.
    public func ready(for project: Project, first: Spot? = nil) -> [Spot] {
        let missing = needs(of: project)
        return spots(for: zip(missing, readiness(missing)).filter(\.1).map(\.0), first: first) ?? []
    }

    public func canFinish(_ project: Project) -> Bool { !progress(of: project).contains(.missing) }

    /// Which of its needs it has been given already.
    private func split(_ project: Project) -> [Bool] {
        var given = state.handed[project.id] ?? []
        return project.needs.map { need in
            guard let i = given.firstIndex(of: need) else { return false }
            given.remove(at: i)
            return true
        }
    }

    /// Items some open wish or project needs right now.
    public var wanted: Set<ItemID> { Set(state.wishes.flatMap(\.needs) + openNeeds) }

    /// Families somebody still waits for, because the thing isn't on the board yet. Berries count as green things, because that's where they come from.
    public var missing: Set<ChainID> {
        let asked = state.wishes.map(\.needs) + openProjects.map(needs)
        return Set(asked.flatMap { needs in zip(needs, readiness(needs)).filter { !$0.1 }.map { id, _ in book.bundleOf[book[id].chain].map { book[$0].chain } ?? book[id].chain } })
    }

    public var xpForNextLevel: Int? { rules.levels.indices.contains(state.level - 1) ? rules.levels[state.level - 1] : rules.levels.last }

    public func energyWait(at now: Date) -> TimeInterval? {
        guard state.energy < rules.energyCap else { return nil }
        return max(0, rules.energyEvery - now.timeIntervalSince(state.energyDate))
    }

    /// Coins for keeping what's in a bubble, and what popping it pays.
    public func bubblePrice(_ id: ItemID) -> Int { max(8, Int((book[id].cost * 0.8).rounded(.up))) }
    public func popWorth(_ id: ItemID) -> Int { max(1, Int((2.4 * pow(2.45, Double(book[id].tier - 4))).rounded())) }

    public func sellPrice(_ id: ItemID) -> Int? {
        let item = book[id]
        return switch item.role {
        case .producer, .parcel: nil
        case .part, .keepsake: nil
        case .plain, .bundle: max(1, Int((item.cost * 0.22).rounded()))
        }
    }

    public var nextSlotPrice: Int? {
        let bought = state.storage.count - rules.freeSlots
        return rules.slotPrices.indices.contains(bought) ? rules.slotPrices[bought] : nil
    }
    public func swapPrice(_ wish: Wish) -> Int { max(5, wish.reward.coins / 2) }

    /// The producer as it is now, wherever it stands.
    public func look(of producer: ChainID) -> Item? { standing(producer).map { book[$0.item] } }

    public func standing(_ producer: ChainID) -> Piece? {
        let everywhere = state.cells.compactMap(\.piece) + state.storage.compactMap { $0 } + state.doorstep + state.shelf
        return everywhere.filter { book[$0.item].chain == producer && book[$0.item].isProducer }.max { book[$0.item].tier < book[$1.item].tier }
    }

    /// Taps it takes to make one of these with the producer she has.
    public func taps(for id: ItemID) -> Double {
        let item = book[id], maker = book.makerOf[item.chain] ?? book.bundleOf[item.chain].flatMap { book.makerOf[book[$0].chain] }
        let shop = maker.flatMap { look(of: $0) ?? book.firstLook(of: $0) }?.workshop
        return item.cost / (shop?.worth ?? 1)
    }

    /// The families a producer makes right now.
    public func families(of piece: Piece) -> [ChainID] {
        guard let shop = book[piece.item].workshop else { return [] }
        let cast = cast, now = shop.makes.filter(cast.contains)
        guard !now.isEmpty else { return shop.makes }
        return piece.only.flatMap { now.contains($0) ? [$0] : nil } ?? now
    }

    // MARK: Making things

    mutating func make(_ wanted: ItemID) -> Piece {
        let id = resolve(wanted)
        defer { state.nextID += 1 }
        return Piece(id: state.nextID, item: id, charges: maxCharges(id))
    }

    /// Turns a wildcard into a real item that's useful right now.
    /// `?good.3` is a level 3 thing from a family in play, `?part` a piece that a producer still needs.
    mutating func resolve(_ id: ItemID) -> ItemID {
        if book.items[id] != nil { return id }
        let words = id.rawValue.dropFirst().split(separator: ".")
        if words.first == "part", let piece = nextPiece() { return piece }
        let tier = words.count > 1 ? Int(words[1]) ?? 4 : 4
        let families = book.ordered(cast.filter { book.makerOf[$0] != nil }), useful = families.filter(missing.contains)
        let pool = !useful.isEmpty && state.random.chance(0.66) ? useful : families
        guard let family = state.random.pick(pool.isEmpty ? book.goods : pool) else { return book.items.keys.first! }
        return book.chains[family]!.item(tier)
    }

    /// Pieces go round: every producer that's out gets one before any gets a second. And there's never a copy, not even of one that a ribbon promises.
    private mutating func nextPiece() -> ItemID? {
        let promised = state.wishes.compactMap { if case let .thing(id)? = $0.ribbon { id } else { nil } }
        let loose = Set((state.cells.compactMap { $0.cover == .shut ? nil : $0.piece } + state.storage.compactMap { $0 } + state.doorstep).map(\.item) + promised)
        func missing(_ producer: ChainID) -> ItemID? {
            guard let mine = standing(producer), book[mine.item].grown != nil else { return nil }
            return book.chains[producer]!.items.first { if case let .part(slot) = book[$0].role { !has(slot, mine) && !loose.contains($0) } else { false } }
        }
        let out = Set((state.cells.compactMap { $0.cover == .open ? $0.piece : nil } + state.storage.compactMap { $0 }).map { book[$0.item] }.filter(\.isProducer).map(\.chain))
        let hungry = book.ordered(out).filter { missing($0) != nil }
        guard !hungry.isEmpty else { return nil }
        state.pieceBag.removeAll { !hungry.contains($0) }
        if state.pieceBag.isEmpty { state.pieceBag = hungry.shuffled(using: &state.random) }
        return missing(state.pieceBag.removeFirst())
    }

    /// What somebody says with a wish.
    public func line(of wish: Wish) -> String {
        let tastes = book.tastes.filter { $0.person == wish.person }, now = tastes.first { $0.chapters.contains(state.chapter) } ?? tastes.last
        return now.map { $0.lines[wish.line % $0.lines.count] } ?? ""
    }

    private mutating func sizeOfPiece() -> Int {
        let isBigger = state.random.chance(Double(state.level) / 40), isHuge = state.level > 25 && state.random.chance(0.2)
        return 1 + (isBigger ? 1 : 0) + (isHuge ? 1 : 0)
    }

    /// Pieces go round: every producer that's out gets one before any gets a second.
    private mutating func nextForPiece() -> ChainID? {
        let out = state.cells.compactMap { $0.cover == .open ? $0.piece : nil }.map { book[$0.item] }.filter { $0.grown != nil }.map(\.chain)
        let hungry = book.ordered(Set(out))
        guard !hungry.isEmpty else { return nil }
        state.pieceBag.removeAll { !hungry.contains($0) }
        if state.pieceBag.isEmpty { state.pieceBag = hungry.shuffled(using: &state.random) }
        return state.pieceBag.removeFirst()
    }

    public func maxCharges(_ id: ItemID) -> Int {
        switch book[id].role {
        case let .bundle(_, count, _), let .parcel(_, count, _): count
        default: 0
        }
    }

    mutating func place(_ piece: Piece, at spot: Spot) {
        state.cells[spot].piece = piece
        discover(piece.item)
    }

    mutating func discover(_ id: ItemID) {
        guard state.seen.insert(id).inserted, book[id].isGood else { return }
        log.append(.discovered(id))
        earn(.coins, book[id].tier * 2)
        if book[id].tier == rules.pieceAtTier { deliver([make("?part")]) }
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
        return state.random.pick(free.filter { $0.1 == best }.map(\.0))
    }

    /// Where new things arrive: the middle of the front row.
    var front: Spot { (rules.rows - 1) * rules.columns + rules.columns / 2 }
}
