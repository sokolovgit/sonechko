import Foundation
import HearthCore

/// An afternoon on another board, with a rule the one at home doesn't have. Deterministic: the same state and action always give the same result.
/// There's no sunshine, no clock and nothing to lose. She can leave at any moment, and the board waits as it was.
///
/// A visit starts with `setOut`. Every pit is played until `pitDone`, then comes `goOn`, and after the last one `goHome`.
public struct Outing: Sendable {
    public let book: OutingBook
    public internal(set) var state: State
    var log: [Happening] = []
    /// Boards to go back to, the latest last. Not saved.
    private var past: [State] = []

    var rules: OutingRules { book.rules }

    public init(book: OutingBook, state: State = State()) {
        self.book = book
        self.state = state
        catchUp()
    }

    /// The one way to change anything.
    @discardableResult
    public mutating func perform(_ action: Action) -> [Happening] {
        log = []
        defer { log = [] }
        if action == .undo {
            undo()
            return log
        }
        let before = state, wasDone = isPitDone
        switch action {
        case let .setOut(guests, seed): setOut(guests, seed)
        case let .tap(spot): tap(spot)
        case let .merge(from, to): merge(from, to)
        case let .move(from, to): move(from, to)
        case let .putBack(spot): putBack(spot)
        case let .takeFromTray(place): takeFromTray(place)
        case let .give(id): give(id)
        case let .rub(id): care(for: id, nil)
        case let .mend(id, seam): care(for: id, seam)
        case .goOn: goOn()
        case let .goHome(day): goHome(day)
        case .undo: break
        }
        if isPitDone, !wasDone { log.append(.pitDone(state.pit)) }
        remember(before, action)
        return log
    }

    mutating func refuse(_ why: Refusal, _ spot: Spot? = nil) { log.append(.refused(why, at: spot)) }

    // MARK: Undo

    public var undoSteps: Int { past.count }

    /// Steps on the board can be taken back. Whatever is given, mended or finished in between is final.
    private mutating func remember(_ before: State, _ action: Action) {
        guard state != before else { return }
        switch action {
        case .tap, .merge, .move, .putBack, .takeFromTray: past = (past + [before]).suffix(rules.undoSteps)
        default: past = []
        }
    }

    /// The random numbers go back too, so the same tap gives the same thing again.
    private mutating func undo() {
        guard let before = past.popLast() else { return refuse(.notPossible) }
        state = before
        log.append(.undone)
    }

    // MARK: The afternoon

    /// Whether a visit has begun and isn't over yet, also while she's at home in the middle of it.
    public var isUnderway: Bool { !state.cells.isEmpty }
    /// Which of the book's visits this is, or the next one while she's at home, counted from 0.
    public var visitNumber: Int { min(state.postcards.count, book.visits.count - 1) }
    public var visit: Visit { book.visits[visitNumber] }
    public var pit: Pit? { isUnderway ? visit.pits[state.pit] : nil }
    public var isPitDone: Bool { isUnderway && state.buried.isEmpty && state.requests.isEmpty }
    public var isLastPit: Bool { state.pit == visit.pits.count - 1 }

    private mutating func setOut(_ guests: [PersonID], _ seed: UInt64) {
        guard !isUnderway, guests.count == 2, guests[0] != guests[1] else { return refuse(.notPossible) }
        state.guests = guests
        state.random = SeededRandom(seed: seed)
        open(0, with: [])
    }

    private mutating func goOn() {
        guard isPitDone, !isLastPit else { return refuse(.notPossible) }
        open(state.pit + 1, with: loose)
    }

    private mutating func goHome(_ day: Date) {
        guard isPitDone, isLastPit else { return refuse(.notPossible) }
        let card = Postcard(guests: state.guests, day: day), present = state.bag.compactMap { book.finds[$0.id]?.gift }.reduce(visit.present, +)
        state.kept += state.bag.filter { book.finds[$0.id]?.gift == nil }
        state.postcards.append(card)
        (state.guests, state.pit, state.cells, state.tray, state.bag) = ([], 0, [], [], [])
        log.append(.wentHome(card, present: present))
    }

    /// Lays out a pit and puts the best of these things on its free cells. The next best wait in the tray, and the smallest go back where they came from.
    private mutating func open(_ number: Int, with things: [Piece]) {
        let pit = visit.pits[number]
        state.pit = number
        state.cells = Array(repeating: Cell(), count: rules.rows * rules.columns)
        for (spot, id) in book.sources.sorted(by: { $0.key < $1.key }) { state.cells[spot].piece = make(id) }
        state.requests = pick(pit.asks, of: pit.requests).map(\.id)
        cover(with: pit)
        let best = things.sorted { (book[$0.item].tier, $1.id) > (book[$1.item].tier, $0.id) }
        for piece in best.prefix(rules.carry) { if let spot = nearestFree(to: front) { state.cells[spot].piece = piece } }
        state.tray = Array(best.dropFirst(rules.carry).prefix(rules.tray))
        log.append(.pitOpened(number))
    }

    /// An update may have changed the pit under a board that was left in the middle. Then it's laid out again, without what she has already found.
    private mutating func catchUp() {
        guard isUnderway else { return }
        let pits = visit.pits
        let fits = pits.indices.contains(state.pit) && state.cells.count == rules.columns * rules.rows && state.requests.allSatisfy(pits[state.pit].requests.map(\.id).contains)
            && state.buried.allSatisfy { book.finds[$0.id] != nil } && (state.cells.compactMap(\.piece) + state.tray).allSatisfy { book.items[$0.item] != nil }
        guard !fits else { return }
        open(min(state.pit, pits.count - 1), with: loose)
        log = []
    }

    // MARK: Requests

    /// What can be seen of them right now.
    public var requests: [Request] { state.requests.prefix(rules.shown).compactMap { id in pit?.requests.first { $0.id == id } } }

    /// Who asks, or nil for whoever invited everybody.
    public func guest(_ request: Request) -> PersonID? {
        if case let .guest(i) = request.asker, state.guests.indices.contains(i) { state.guests[i] } else { nil }
    }

    public var wanted: Set<ItemID> { Set(requests.flatMap(\.needs)) }

    private mutating func give(_ id: RequestID) {
        let seen = requests
        guard let request = seen.first(where: { $0.id == id }), let spots = spots(for: request.needs) else { return refuse(.notPossible) }
        for spot in spots { state.cells[spot].piece = nil }
        state.requests.removeAll { $0 == id }
        log.append(.given(request, from: spots))
        if let next = requests.last, !seen.contains(next) { log.append(.asked(next)) }
    }

    // MARK: Caring for finds

    /// Also at home, whenever she'd like another colour.
    private mutating func care(for id: ItemID, _ seam: Seam?) {
        guard let find = book.finds[id], find.isBroken == (seam != nil) else { return refuse(.notPossible) }
        for list in [\State.bag, \State.kept] {
            guard let i = state[keyPath: list].firstIndex(where: { $0.id == id }) else { continue }
            state[keyPath: list][i].isClean = true
            state[keyPath: list][i].seam = seam
            return log.append(seam.map { .mended(id, $0) } ?? .rubbedClean(id))
        }
        refuse(.notPossible)
    }
}
