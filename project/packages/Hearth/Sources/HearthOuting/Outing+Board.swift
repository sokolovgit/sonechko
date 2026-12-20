import HearthCore

extension Outing {
    // MARK: Looking at the board

    /// What can be seen on this cell. Things in the earth stay hidden until it's clear.
    public func piece(at spot: Spot) -> Piece? {
        guard state.cells.indices.contains(spot), state.cells[spot].earth == 0 else { return nil }
        return state.cells[spot].piece
    }

    public func item(at spot: Spot) -> Item? { piece(at: spot).map { book[$0.item] } }

    public func isFree(_ spot: Spot) -> Bool { state.cells.indices.contains(spot) && state.cells[spot].earth == 0 && state.cells[spot].piece == nil }

    public var freeSpots: [Spot] { state.cells.indices.filter(isFree) }

    /// Something that can be picked up. Sources stay where they are.
    public func isLoose(_ spot: Spot) -> Bool { item(at: spot).map { !$0.isProducer } ?? false }

    /// Everything loose on the board and in the tray, as far as the book knows it.
    var loose: [Piece] { (state.cells.filter { $0.earth == 0 }.compactMap(\.piece) + state.tray).filter { book.items[$0.item].map { !$0.isProducer } ?? false } }

    /// The source that gives this family.
    public func source(of family: ChainID) -> Spot? { state.cells.indices.first { item(at: $0)?.workshop?.makes.contains(family) ?? false } }

    public func neighbours(_ spot: Spot, corners: Bool = false) -> [Spot] {
        let r = spot / rules.columns, c = spot % rules.columns
        let around = [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)] + (corners ? [(r - 1, c - 1), (r - 1, c + 1), (r + 1, c - 1), (r + 1, c + 1)] : [])
        return around.filter { (0..<rules.rows).contains($0.0) && (0..<rules.columns).contains($0.1) }.map { $0.0 * rules.columns + $0.1 }
    }

    private func distance(_ a: Spot, _ b: Spot) -> Int {
        let dr = a / rules.columns - b / rules.columns, dc = a % rules.columns - b % rules.columns
        return dr * dr + dc * dc
    }

    public func canMerge(_ from: Spot, _ to: Spot) -> Bool {
        guard from != to, isLoose(from), isLoose(to), let item = item(at: from) else { return false }
        return item.id == self.item(at: to)!.id && item.next != nil
    }

    /// Merges that are possible right now, each thing counted once. First those that lead to something somebody asks for, last those that would take it away again.
    /// Within that the highest level comes first, then whatever lies closest together.
    public var pairs: [(from: Spot, to: Spot)] {
        let needs = requests.map(\.needs), all = needs.flatMap(\.self), missing = needs.flatMap { zip($0, readiness($0)).filter { !$0.1 }.map { book[$0.0] } }
        var found: [(order: [Int], from: Spot, to: Spot)] = []
        for (id, spots) in Dictionary(grouping: state.cells.indices.filter(isLoose), by: { item(at: $0)!.id }) where book[id].next != nil {
            let item = book[id], needed = all.count { $0 == id }, leads = missing.contains { $0.chain == item.chain && $0.tier > item.tier }
            for i in stride(from: 0, to: spots.count - 1, by: 2) {
                let a = spots[i], b = spots[i + 1]
                found.append(([spots.count - i - 2 < needed ? 2 : leads ? 0 : 1, -item.tier, distance(a, b), a], a, b))
            }
        }
        return found.sorted { $0.order.lexicographicallyPrecedes($1.order) }.map { ($0.from, $0.to) }
    }

    public func spots(holding id: ItemID) -> [Spot] { state.cells.indices.filter { piece(at: $0)?.item == id } }

    /// Board cells that would fulfil these needs, or nil if something is missing.
    public func spots(for needs: [ItemID]) -> [Spot]? {
        var used: [Spot] = []
        for need in needs {
            guard let spot = spots(holding: need).first(where: { !used.contains($0) }) else { return nil }
            used.append(spot)
        }
        return needs.isEmpty ? nil : used.sorted()
    }

    /// Which of these are already on the board, in order.
    public func readiness(_ needs: [ItemID]) -> [Bool] {
        var left: [ItemID: Int] = [:]
        return needs.map { need in
            left[need, default: spots(holding: need).count] -= 1
            return left[need]! >= 0
        }
    }

    // MARK: Moves

    mutating func tap(_ spot: Spot) {
        guard let shop = item(at: spot)?.workshop, let family = state.random.pick(shop.makes) else { return }
        guard let target = nearestFree(to: spot) else { return refuse(.noRoom, spot) }
        let new = make(book.chains[family]!.item(state.random.index(shop.odds) + 1))
        state.cells[target].piece = new
        log.append(.spawned(new, from: spot, to: target))
        discover(new.item)
    }

    mutating func merge(_ from: Spot, _ to: Spot) {
        guard canMerge(from, to), let next = item(at: to)?.next else { return refuse(.notPossible, from) }
        let new = make(next)
        state.cells[from].piece = nil
        state.cells[to].piece = new
        log.append(.merged(new, from: from, to: to, twin: state.cells.indices.first { canMerge(to, $0) }))
        discover(next)
        loosen(around: to, level: book[next].tier)
        raiseFinds()
    }

    mutating func move(_ from: Spot, _ to: Spot) {
        guard from != to, isLoose(from), state.cells.indices.contains(to), isFree(to) || isLoose(to) || state.cells[to].earth > 0 else { return refuse(.notPossible, from) }
        guard state.cells[to].earth == 0 else { return refuse(.stillClosed, from) }
        let other = state.cells[to].piece
        state.cells[to].piece = state.cells[from].piece
        state.cells[from].piece = other
        log.append(other == nil ? .moved(from: from, to: to) : .swapped(from, to))
    }

    mutating func putBack(_ spot: Spot) {
        guard isLoose(spot), let piece = piece(at: spot), let source = source(of: book[piece.item].chain) else { return refuse(.notPossible, spot) }
        state.cells[spot].piece = nil
        log.append(.putBack(piece, from: spot, into: source))
    }

    mutating func takeFromTray(_ place: Int) {
        guard state.tray.indices.contains(place) else { return refuse(.notPossible) }
        guard let spot = nearestFree(to: front) else { return refuse(.noRoom) }
        let piece = state.tray.remove(at: place)
        state.cells[spot].piece = piece
        log.append(.tookFromTray(piece, to: spot))
    }

    // MARK: Helpers

    mutating func make(_ id: ItemID) -> Piece {
        defer { state.nextID += 1 }
        return Piece(id: state.nextID, item: id)
    }

    mutating func discover(_ id: ItemID) { if state.seen.insert(id).inserted { log.append(.discovered(id)) } }

    /// A few of them by luck, in the order of the list.
    mutating func pick<T>(_ count: Int, of list: [T]) -> [T] { list.indices.shuffled(using: &state.random).prefix(count).sorted().map { list[$0] } }

    /// The free cell closest to `spot`. Ties are broken by the game's own random numbers.
    mutating func nearestFree(to spot: Spot, without taken: Set<Spot> = []) -> Spot? {
        let free = freeSpots.filter { !taken.contains($0) }.map { (spot: $0, far: distance($0, spot)) }
        guard let best = free.map(\.far).min() else { return nil }
        return state.random.pick(free.filter { $0.far == best }.map(\.spot))
    }

    /// The middle of the row closest to her thumb.
    var front: Spot { (rules.rows - 1) * rules.columns + rules.columns / 2 }
}
