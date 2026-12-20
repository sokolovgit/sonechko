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
        /// How often a few steps are taken back.
        public var regrets = 0.0

        public init(aims: Double, listens: Double, regrets: Double = 0) {
            (self.aims, self.listens, self.regrets) = (aims, listens, regrets)
        }
        public static let careful = Habits(aims: 0.75, listens: 0.6)
        public static let careless = Habits(aims: 0.25, listens: 0)
        public var regretful: Habits { Habits(aims: aims, listens: listens, regrets: 0.1) }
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
        let sources = outing.book.sources.keys.sorted()
        let source = random.chance(habits.listens) ? random.pick(missing).flatMap(outing.source) : random.pick(sources)
        return act(.tap(source ?? sources[0]))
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
