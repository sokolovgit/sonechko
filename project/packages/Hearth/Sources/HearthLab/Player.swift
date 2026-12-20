import Foundation
import HearthCore
import HearthDiary

/// Plays like a sensible person: short sessions, a few a day, going for projects first.
public struct Player {
    public struct Habits: Sendable {
        public var sessions: [Double] = [8, 13, 18.5, 22]
        public var sessionMinutes = 15.0
        public var takesHugs = true
        public var maxDays = 75
        public init() {}
    }

    public struct Day: Sendable { public var chapter = 0, level = 1, minutes = 0.0, wishes = 0, projects = 0, energy = 0, coins = 0, gems = 0 }

    public struct Report: Sendable {
        public init() {}
        public var days: [Day] = []
        public var chapterDays: [Int] = []
        public var chapterMinutes: [Double] = []
        public var chapterLevels: [Int] = []
        public var freeCells: [Int] = []
        public var endings: [String: Int] = [:]
        public var sold = 0, bestRun = 0, luckyMinutes = 0, finished = false
        public var sessionLengths: [Double] = []
        public var firstSession: [String] = []
        public var longestProjectGap = 0.0
        public var producerTiers: [ChainID: Int] = [:]
    }

    public private(set) var engine: Engine
    public private(set) var now: Date
    private let habits: Habits
    private var report = Report()
    private var played = 0.0
    private var lastProject = 0.0
    private var taps = 0
    public private(set) var counts: [String: Int] = [:]
    public var trace = false
    /// Every move with its time, if `keepsDiary` is on.
    public private(set) var diary: [Entry] = []
    public var keepsDiary = false

    public init(book: Rulebook, seed: UInt64, habits: Habits = Habits()) {
        self.habits = habits
        now = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000)).addingTimeInterval(8 * 3600)
        engine = Engine(book: book, seed: seed, now: now)
    }

    private var book: Rulebook { engine.book }
    private var specialSeen: Int { engine.state.seen.count(where: { book.specialChains.contains(book[$0].chain) }) }

    @discardableResult
    private mutating func act(_ action: Action, _ seconds: Double) -> Bool {
        now.addTimeInterval(seconds)
        played += seconds
        if trace { counts[String(describing: action).prefix { $0 != "(" }.description, default: 0] += 1 }
        if keepsDiary { diary.append(Entry(now, .move(action))) }
        let log = engine.perform(action, at: now)
        for h in log {
            switch h {
            case .projectDone(let p, _):
                report.longestProjectGap = max(report.longestProjectGap, played - lastProject)
                lastProject = played
                if report.days.count <= 1 { report.firstSession.append("\(clock) project \(p.id)") }
            case let .leveledUp(n, _): if report.days.count <= 1 { report.firstSession.append("\(clock) level \(n)") }
            case .wishGranted: if report.days.count <= 1, engine.state.stats.wishes <= 3 { report.firstSession.append("\(clock) wish \(engine.state.stats.wishes)") }
            default: break
            }
        }
        return !log.contains { if case .refused = $0 { true } else { false } }
    }

    private var clock: String { String(format: "%02d:%02d", Int(played) / 60, Int(played) % 60) }

    public mutating func playThrough() -> Report {
        let start = Calendar.current.startOfDay(for: now)
        days: for day in 0..<habits.maxDays {
            report.days.append(Day())
            for hour in habits.sessions {
                now = max(now, start.addingTimeInterval((Double(day) * 24 + hour) * 3600))
                let before = played
                let why = session()
                report.endings[why, default: 0] += 1
                report.sessionLengths.append((played - before) / 60)
                report.days[day].minutes += (played - before) / 60
                if why == "finished" { report.finished = true; break }
            }
            let s = engine.state
            report.days[day].chapter = s.chapter
            report.days[day].level = s.level
            report.days[day].wishes = s.stats.wishes
            report.days[day].projects = s.placed.count
            report.days[day].energy = s.stats.energySpent
            report.days[day].coins = s.coins
            report.days[day].gems = s.gems
            if trace { print("day \(day + 1) ch\(s.chapter + 1) L\(s.level) projects \(s.placed.count) free \(engine.freeSpots.count) min \(Int(report.days[day].minutes)) \(counts.sorted { $0.value > $1.value }.prefix(9).map { "\($0.key):\($0.value)" }.joined(separator: " "))") ; counts = [:] }
            if report.finished { break days }
        }
        report.bestRun = engine.state.stats.bestRun
        report.luckyMinutes = engine.state.stats.luckyMinutes
        for piece in engine.state.cells.compactMap(\.piece) + engine.state.storage.compactMap({ $0 }) where book[piece.item].isProducer {
            let item = book[piece.item]
            report.producerTiers[item.chain] = max(report.producerTiers[item.chain] ?? 0, item.tier)
        }
        return report
    }

    /// The board as text, for looking into a game that went wrong.
    public var snapshot: String {
        let s = engine.state, b = book.balance
        let grid = s.cells.map { c -> String in
            let name = c.piece?.item.rawValue ?? "·"
            return switch c.cover { case .open: name; case .wrapped: "(\(name))"; case .covered: "#" }
        }
        var lines: [String] = []
        for r in stride(from: 0, to: grid.count, by: b.columns) {
            lines.append(grid[r..<(r + b.columns)].map { $0.padding(toLength: 10, withPad: " ", startingAt: 0) }.joined())
        }
        lines.append("storage: " + s.storage.map { $0?.item.rawValue ?? "-" }.joined(separator: " "))
        lines.append("doorstep \(s.doorstep.count), projects: " + engine.openProjects.map { "\($0.id)\($0.needs)" }.joined(separator: " "))
        lines.append("wishes: " + s.wishes.map { "\($0.person)\($0.needs)" }.joined(separator: " "))
        lines.append("energy \(s.energy) coins \(s.coins) gems \(s.gems) level \(s.level)")
        return lines.joined(separator: "\n")
    }

    private mutating func session() -> String {
        let end = played + habits.sessionMinutes * 60
        act(.claimDaily, 2)
        var idle = 0
        while played < end {
            if engine.chapterDone {
                report.chapterDays.append(report.days.count)
                report.chapterMinutes.append(played / 60)
                report.chapterLevels.append(engine.state.level)
                guard engine.state.chapter + 1 < book.chapters.count else { return "finished" }
                act(.startNextChapter, 60)
                continue
            }
            report.freeCells.append(engine.freeSpots.count)
            if step() { idle = 0; continue }
            if refuel() { continue }
            idle += 1
            if engine.state.energy > 0, idle < 4 { act(.tick, 15); continue } // waits a moment for a producer
            return engine.state.energy > 0 ? "everything resting" : "out of energy"
        }
        return "time's up"
    }

    /// One sensible move. False if there's nothing to do.
    private mutating func step() -> Bool {
        let cells = engine.state.cells.indices, free = engine.freeSpots.count
        if engine.state.ladybugWaiting { return act(.catchLadybug, 1) }
        for p in engine.openProjects where engine.spots(for: p.needs) != nil { return act(.giveProject(p.id), 25) }
        for w in engine.state.wishes where engine.spots(for: w.needs) != nil { return act(.giveWish(w.id), 2.5) }
        if engine.state.seen.count - specialSeen != engine.state.claimed.count, let id = engine.state.seen.subtracting(engine.state.claimed).filter({ !book.specialChains.contains(book[$0].chain) }).min(by: { book[$0].rank < book[$1].rank }) { return act(.claimDiscovery(id), 0.5) }

        // Merge everything that isn't waiting to be handed over.
        var keep: [ItemID: Int] = [:]
        for need in engine.state.wishes.flatMap(\.needs) + engine.openProjects.flatMap(\.needs) { keep[need, default: 0] += 1 }
        var groups: [ItemID: [Spot]] = [:]
        for s in cells where engine.state.cells[s].cover != .covered { if let piece = engine.state.cells[s].piece, !piece.isBubble { groups[piece.item, default: []].append(s) } }
        for (id, spots) in groups.filter({ $0.value.count > 1 }).sorted(by: { book[$0.key].rank < book[$1.key].rank }) {
            let open = spots.filter { engine.state.cells[$0].cover == .open }
            let spare = open.count - keep[id, default: 0]
            guard let a = open.first else { continue }
            let target = spots.first { engine.state.cells[$0].cover == .wrapped && spare >= 1 } ?? (spare >= 2 ? open.dropFirst().first : nil)
            if let target, engine.canMerge(a, target) { return act(.merge(from: a, to: target), 0.75) }
        }
        for s in cells {
            guard let item = engine.item(at: s), engine.isProducerChain(item.chain), let t = cells.first(where: { engine.canUse(s, on: $0) }) else { continue }
            return act(.use(from: s, on: t), 0.8)
        }
        for s in cells {
            guard let piece = engine.piece(at: s) else { continue }
            switch book[piece.item].role {
            case let .currency(kind, _):
                if free < 12 || book[piece.item].tier >= 3 || (kind == .energy && engine.state.energy < 20) { return act(.tap(s), 0.4) }
            case .parcel:
                if piece.readyAt == nil { return act(.tap(s), 0.6) }
                if !piece.isWaiting(at: now), free > 4 { return act(.tap(s), 0.35) }
            case .booster(.joker):
                if let t = cells.filter({ engine.canUse(s, on: $0) }).max(by: { book[engine.piece(at: $0)!.item].tier < book[engine.piece(at: $1)!.item].tier }) { return act(.use(from: s, on: t), 1) }
            case .booster(.luckyJar): if engine.state.energy < 30, !engine.isLucky(at: now) { return act(.tap(s), 1) }
            case .booster(.hourglass): return act(.tap(s), 1)
            case .booster(.scissors), .bundle: if free > 8 { return act(book[piece.item].role == .booster(.scissors) ? .sell(s) : .tap(s), 0.5) }
            default: break
            }
        }
        if !engine.state.doorstep.isEmpty, free > 5 { return act(.takeFromDoorstep, 0.6) }
        if let price = engine.nextSlotPrice, case let .coins(n) = price, engine.state.coins > n * 2 { return act(.buySlot, 2) }
        return free <= 2 ? makeRoom() : tapProducer()
    }

    private mutating func tapProducer() -> Bool {
        let lucky = engine.isLucky(at: now)
        guard lucky || engine.state.energy > 0 else { return false }
        let projects = engine.openProjects.flatMap(\.needs), wishes = engine.state.wishes.flatMap(\.needs)
        let missing = zip(projects, engine.readiness(projects)).filter { !$0.1 }.map(\.0) + zip(wishes, engine.readiness(wishes)).filter { !$0.1 }.map(\.0)
        // Two taps out of three go towards one project; the rest towards whichever wish is closest.
        taps += 1
        let projectGoals = zip(projects, engine.readiness(projects)).filter { !$0.1 }.map(\.0).sorted { book[$0].cost < book[$1].cost }
        let goals = (taps / 12).isMultiple(of: 3) ? missing.sorted { book[$0].cost < book[$1].cost } : projectGoals + missing.sorted { book[$0].cost < book[$1].cost }
        for goal in goals {
            let best = engine.state.cells.indices.filter { s in
                guard let piece = engine.piece(at: s), case let .producer(drops, _, _, _) = book[piece.item].role else { return false }
                return (lucky || !piece.isWaiting(at: now)) && drops.entries.contains { book.items[$0.item]?.chain == book[goal].chain }
            }.max { book[engine.piece(at: $0)!.item].tier < book[engine.piece(at: $1)!.item].tier }
            if let best { return act(.tap(best), 0.4) }
        }
        return false
    }

    private mutating func makeRoom() -> Bool {
        let wanted = Set(engine.wanted.map { book[$0].chain })
        let junk = engine.state.cells.indices.filter { s in
            guard let piece = engine.piece(at: s), !piece.isBubble, engine.sellPrice(piece.item) != nil else { return false }
            let needed = (engine.state.wishes.flatMap(\.needs) + engine.openProjects.flatMap(\.needs)).count { $0 == piece.item }
            return !book[piece.item].isProducer && engine.spots(holding: piece.item).count > needed
        }
        func value(_ s: Spot) -> Double {
            let item = book[engine.piece(at: s)!.item]
            if item.next == nil { return 0.5 } // finished and more than anyone needs
            return pow(2, Double(item.tier)) * (wanted.contains(item.chain) ? 5 : engine.isProducerChain(item.chain) ? 6 : 1)
        }
        guard let worst = junk.min(by: { value($0) < value($1) }) else { return false }
        if engine.state.storage.contains(where: { $0 == nil }), value(worst) > 6 { return act(.stow(worst, slot: nil), 1) }
        report.sold += 1
        return act(.sell(worst), 1)
    }

    private mutating func refuel() -> Bool {
        guard engine.state.energy < 1 else { return false }
        if habits.takesHugs, act(.buyOffer("hug"), 3) { return true }
        if engine.state.gems >= engine.energyPrice + 15 { return act(.buyEnergy, 2) }
        return false
    }
}
