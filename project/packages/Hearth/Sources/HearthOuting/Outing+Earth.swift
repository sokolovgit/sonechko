import HearthCore

/// What this board can do and the one at home can't: the upper rows lie under earth, and merging beside it takes it off.
extension Outing {
    private func reach(_ level: Int) -> Reach { rules.reach.last { $0.from <= level } ?? rules.reach[0] }

    /// The cells that would lose earth if something of this level was made here.
    public func earth(reachedFrom spot: Spot, level: Int) -> [Spot] { neighbours(spot, corners: reach(level).corners).filter { state.cells[$0].earth > 0 } }

    /// Dark crumbs say that a find lies under this earth or right beside it.
    public func hasCrumbs(_ spot: Spot) -> Bool {
        guard state.cells[spot].earth > 0 else { return false }
        let near = Set(neighbours(spot) + [spot])
        return state.buried.contains { !near.isDisjoint(with: $0.cells) }
    }

    // MARK: Digging

    mutating func loosen(around spot: Spot, level: Int) {
        for n in earth(reachedFrom: spot, level: level) {
            state.cells[n].earth = max(0, state.cells[n].earth - reach(level).layers)
            log.append(.loosened(n, left: state.cells[n].earth, from: spot))
            guard let piece = piece(at: n) else { continue }
            log.append(.turnedUp(piece, at: n))
            discover(piece.item)
        }
    }

    /// Finds that lie clear come out. Whatever stood above them hops to the nearest free cell or waits in the tray. With no room anywhere it simply stays.
    mutating func raiseFinds() {
        let clear = state.buried.filter { $0.cells.allSatisfy { state.cells[$0].earth == 0 } }, above = Set(clear.flatMap(\.cells))
        for spot in above.sorted() {
            guard let piece = state.cells[spot].piece else { continue }
            if let free = nearestFree(to: spot, without: above) {
                state.cells[free].piece = piece
                log.append(.hopped(from: spot, to: free))
            } else if state.tray.count < rules.tray {
                state.tray.append(piece)
                log.append(.wentToTray(piece, from: spot))
            } else { continue }
            state.cells[spot].piece = nil
        }
        for find in clear {
            state.buried.removeAll { $0 == find }
            state.bag.append(Keepsake(find.id))
            log.append(.cameOut(find))
        }
    }

    // MARK: A fresh pit

    /// Earth over the upper rows, the finds under it and something small in between. What she has found before doesn't turn up again.
    mutating func cover(with pit: Pit) {
        let deep = pit.earth.count
        for spot in state.cells.indices where spot / rules.columns < deep { state.cells[spot].earth = pit.earth[deep - 1 - spot / rules.columns] }
        let left = pit.finds.filter { find in !(state.bag + state.kept).contains { $0.id == find.id } }
        state.buried = bury(pick(pit.hides, of: left).sorted { $0.columns * $0.rows > $1.columns * $1.rows }[...]) ?? []
        let above = Set(state.buried.flatMap(\.cells)), family = book.chains[book.buries]!
        for spot in state.cells.indices where state.cells[spot].earth > 0 && !above.contains(spot) && state.random.chance(rules.hiding) {
            state.cells[spot].piece = make(family.item(state.random.index(rules.hidden) + 1))
        }
    }

    /// Finds a place in the earth for each, the biggest first, so that none lies on another. The last and smallest reaches to the edge, so the first find of a pit never takes long.
    private mutating func bury(_ finds: ArraySlice<Find>, beside taken: Set<Spot> = []) -> [Buried]? {
        guard let find = finds.first else { return [] }
        let edge = (state.cells.lastIndex { $0.earth > 0 } ?? 0) / rules.columns
        for place in places(for: find).filter({ taken.isDisjoint(with: $0.cells) && (finds.count > 1 || $0.cells.last! / rules.columns == edge) }).shuffled(using: &state.random) {
            if let rest = bury(finds.dropFirst(), beside: taken.union(place.cells)) { return [place] + rest }
        }
        return nil
    }

    private func places(for find: Find) -> [Buried] {
        let sides = find.columns == find.rows ? [false] : [false, true]
        return sides.flatMap { isOnItsSide in
            let (columns, rows) = isOnItsSide ? (find.rows, find.columns) : (find.columns, find.rows)
            return state.cells.indices.compactMap { corner -> Buried? in
                guard corner % rules.columns + columns <= rules.columns, corner / rules.columns + rows <= rules.rows else { return nil }
                let cells = (0..<rows).flatMap { r in (0..<columns).map { corner + r * rules.columns + $0 } }
                return cells.allSatisfy { state.cells[$0].earth > 0 } ? Buried(find.id, cells, isOnItsSide: isOnItsSide) : nil
            }
        }
    }
}
