import Foundation
import HearthCore
import HearthOuting

/// Plays an outing with the same actions a finger would use, and notes how it went.
public struct Digger {
    public struct Habits: Sendable {
        /// How often a merge is carried to the cell where it loosens the most earth.
        public var aims: Double
        /// How often the next tap and the next merge are for somebody who asks for something. Otherwise it's whatever comes to hand.
        public var listens: Double
        /// How often something new is tapped out although there's still something to merge.
        public var hoards: Double
        /// How often a few steps are taken back.
        public var regrets: Double

        public init(aims: Double, listens: Double, hoards: Double = 0, regrets: Double = 0) {
            (self.aims, self.listens, self.hoards, self.regrets) = (aims, listens, hoards, regrets)
        }
        public static let careful = Habits(aims: 0.75, listens: 0.6)
        public static let careless = Habits(aims: 0.25, listens: 0)
        /// Taps until the board is full, and then a little more.
        public static let hoarder = Habits(aims: 0.4, listens: 0.3, hoards: 0.6)
        public var regretful: Habits { Habits(aims: aims, listens: listens, hoards: hoards, regrets: 0.1) }
    }

    /// One pit, as it was played.
    public struct Stretch: Sendable {
        public var actions = 0, taps = 0, merges = 0, moves = 0, undone = 0, putBack = 0, inTray = 0
        /// How many actions it took until the first find came out, the last one, and the last request was met.
        public var firstFind = 0, lastFind = 0, lastRequest = 0
        /// Free cells before each action.
        public var free: [Int] = []
    }

    public struct Report: Sendable {
        public var pits: [Stretch] = []
        public var finished = false
        public init() {}
        public var actions: Int { pits.map(\.actions).reduce(0, +) }
    }

    public private(set) var outing: Outing
    private let habits: Habits
    private var random: SeededRandom
    private var report = Report()

    public init(_ outing: Outing, habits: Habits, seed: UInt64) {
        self.outing = outing
        self.habits = habits
        random = SeededRandom(seed: seed ^ 0xD16)
    }

    /// One whole visit. Gives up after `most` actions, which never happens in a game that can be finished.
    public mutating func visit(with guests: [PersonID], most: Int = 3000) -> Report {
        report = Report()
        outing.perform(.setOut(with: guests, seed: random.next()))
        report.pits = [Stretch()]
        while outing.isUnderway, report.actions < most, step() {}
        report.finished = !outing.isUnderway
        return report
    }

    /// Only so many moves, to see a board in the middle of an afternoon.
    public mutating func play(_ moves: Int, with guests: [PersonID]) {
        report.pits = [Stretch()]
        if !outing.isUnderway { outing.perform(.setOut(with: guests, seed: random.next())) }
        for _ in 0..<moves where outing.isUnderway { _ = step() }
    }

    /// The board as text, for looking into a game that went wrong. A number is earth, and a star the crumbs beside a find.
    public var snapshot: String {
        let state = outing.state, columns = outing.book.rules.columns
        let cells = state.cells.indices.map { spot in
            state.cells[spot].earth > 0 ? "\(state.cells[spot].earth)\(outing.hasCrumbs(spot) ? "*" : "")" : state.cells[spot].piece?.item.rawValue ?? "·"
        }
        var lines = stride(from: 0, to: cells.count, by: columns).map { row in cells[row..<(row + columns)].map { $0.padding(toLength: 9, withPad: " ", startingAt: 0) }.joined() }
        lines.append("visit \(outing.visitNumber + 1), pit \(state.pit + 1), tray: \(state.tray.map(\.item.rawValue)), in the ground: \(state.buried.map { "\($0.id)\($0.cells)" })")
        lines.append("asked for: " + outing.requests.map { "\($0.id)\($0.needs)" }.joined(separator: " ") + ", and \(max(0, state.requests.count - outing.requests.count)) more")
        return lines.joined(separator: "\n")
    }

    @discardableResult
    private mutating func act(_ action: Outing.Action) -> Bool {
        let i = report.pits.count - 1, log = outing.perform(action)
        guard !log.contains(where: { if case .refused = $0 { true } else { false } }) else { return false }
        report.pits[i].actions += 1
        let now = report.pits[i].actions
        for h in log {
            switch h {
            case .spawned: report.pits[i].taps += 1
            case .merged: report.pits[i].merges += 1
            case .moved, .swapped: report.pits[i].moves += 1
            case .undone: report.pits[i].undone += 1
            case .putBack: report.pits[i].putBack += 1
            case .wentToTray: report.pits[i].inTray += 1
            case .cameOut:
                if report.pits[i].firstFind == 0 { report.pits[i].firstFind = now }
                report.pits[i].lastFind = now
            case .given: report.pits[i].lastRequest = now
            default: break
            }
        }
        return true
    }

    /// One move. False if there's nothing at all to do.
    private mutating func step() -> Bool {
        for find in outing.state.bag where !find.isClean { return act(outing.book.finds[find.id]!.isBroken ? .mend(find.id, .gold) : .rub(find.id)) }
        if outing.isPitDone {
            outing.perform(outing.isLastPit ? .goHome(Date(timeIntervalSince1970: 1_800_000_000)) : .goOn)
            if outing.isUnderway { report.pits.append(Stretch()) }
            return true
        }
        let free = outing.freeSpots
        report.pits[report.pits.count - 1].free.append(free.count)
        if outing.undoSteps > 0, random.chance(habits.regrets) {
            for _ in 0...Int(random.next() % 3) where outing.undoSteps > 0 { act(.undo) }
            return true
        }
        for request in outing.requests where outing.spots(for: request.needs) != nil { return act(.give(request.id)) }
        if !outing.state.tray.isEmpty, free.count > 2 { return act(.takeFromTray(0)) }
        if random.chance(habits.hoards), tap(free) { return true }
        return merge(free) || tap(free) || makeRoom()
    }

    private mutating func merge(_ free: [Spot]) -> Bool {
        let listens = random.chance(habits.listens), pairs = outing.pairs
        let wanted = listens ? pairs.filter { spare($0) } : pairs
        guard let pair = listens ? wanted.first : random.pick(wanted), let item = outing.item(at: pair.from) else { return false }
        /// Earth that comes off, worth more where crumbs lie.
        func gain(_ spot: Spot) -> Double { outing.earth(reachedFrom: spot, level: item.tier + 1).reduce(0) { $0 + (outing.hasCrumbs($1) ? 1.6 : 1) } }
        let (from, to) = gain(pair.from) > gain(pair.to) ? (pair.to, pair.from) : (pair.from, pair.to)
        if random.chance(habits.aims), let best = free.max(by: { gain($0) < gain($1) }), gain(best) > gain(to) + 0.7 {
            guard act(.move(from: to, to: best)) else { return false }
            return act(.merge(from: from, to: best))
        }
        return act(.merge(from: from, to: to))
    }

    /// Not a pair of which one is being asked for.
    private func spare(_ pair: (from: Spot, to: Spot)) -> Bool {
        let id = outing.item(at: pair.from)!.id
        return outing.spots(holding: id).count - 2 >= outing.requests.flatMap(\.needs).count { $0 == id }
    }

    private mutating func tap(_ free: [Spot]) -> Bool {
        guard !free.isEmpty else { return false }
        let missing = outing.requests.map(\.needs).flatMap { zip($0, outing.readiness($0)).filter { !$0.1 }.map { outing.book[$0.0].chain } }
        let asked = random.chance(habits.listens) ? random.pick(missing).flatMap(outing.source) : nil
        guard let source = asked ?? random.pick(outing.book.sources.keys.sorted()) else { return false }
        return act(.tap(source))
    }

    /// A full board without a pair: something small goes back.
    private mutating func makeRoom() -> Bool {
        let wanted = outing.wanted, loose = outing.state.cells.indices.filter(outing.isLoose)
        guard let least = loose.min(by: { a, b in
            let x = outing.item(at: a)!, y = outing.item(at: b)!
            return (wanted.contains(x.id) ? 1 : 0, x.tier, a) < (wanted.contains(y.id) ? 1 : 0, y.tier, b)
        }) else { return false }
        return act(.putBack(least))
    }
}
