import Foundation
import HearthCore
import HearthDiary

/// Plays the whole game: merges beside whatever wants warmth, keeps the board tidy, and looks after projects and wishes in its own manner.
public struct Player {
    public enum Manner: String, Sendable, CaseIterable {
        /// Keeps what a project needs, and what a wish asks for.
        case careful
        /// Projects first. What's left over goes to whoever wants it.
        case practical
        /// Gives everybody everything the moment it lights up.
        case generous
    }

    public struct Habits: Sendable {
        public var manner = Manner.careful
        /// Hours of the day at which a sitting starts.
        public var sessions: [Double] = [8, 13, 18.5, 22]
        public var sessionMinutes = 15.0
        public var takesHugs = true
        public var usesDouble = true
        public var maxDays = 75
        /// Seconds for a tap and a merge, with looking and thinking. Measured in the first real playtest.
        public var tap = 0.8, merge = 1.7
        public init() {}

        /// Two people on a sofa who don't want to stop.
        public static var longEvenings: Habits {
            var h = Habits()
            (h.sessions, h.sessionMinutes) = ([11, 20], 60)
            return h
        }
    }

    public struct Day: Sendable { public var chapter = 0, level = 1, minutes = 0.0, wishes = 0, projects = 0, energy = 0, coins = 0 }

    /// One part of a chapter, as it was played.
    public struct Stretch: Sendable {
        public let chapter: Int, part: Int
        public var minutes = 0.0, taps = 0, merges = 0, wishes = 0, sold = 0, level = 1
        public var free: [Int] = [], pairs: [Int] = [], families: [Int] = []
        /// Finished projects, each with the minutes since the one before.
        public var projects: [(id: ProjectID, minutes: Double)] = []
        public var refuelled = 0
        /// Sunshine left in the jar whenever a sitting ended here.
        public var jar: [Int] = []
    }

    public struct Report: Sendable {
        public init() {}
        public var days: [Day] = []
        public var stretches: [Stretch] = []
        public var endings: [String: Int] = [:]
        public var sold = 0, bestRun = 0, ladybugs = 0, finished = false
        public var sessionLengths: [Double] = []
        public var firstSession: [String] = []
        public var happened: [String: Int] = [:]
        /// Sunshine by where it came from, and how much was spent.
        public var sunshine: [String: Int] = [:]
        public var looks: [ChainID: Int] = [:]
        public var minutes = 0.0
        /// Wishes that came, those that asked again for something just given or given back, and those far smaller than their size.
        public var wishesCame = 0, echoes = 0, smallWishes = 0
    }

    public private(set) var engine: Engine
    public private(set) var now: Date
    private let habits: Habits
    private var report = Report()
    private var played = 0.0, lastProject = 0.0, lastTrace = 0.0, taps = 0
    private var lately: [ItemID] = []
    public private(set) var counts: [String: Int] = [:]
    public var trace = false
    /// Every move with its time, if `keepsDiary` is on.
    public private(set) var diary: [Entry] = []
    public var keepsDiary = false
    private var written = 0
    /// Where to stop: a chapter and a part, both counted from 0.
    public var goal: (chapter: Int, part: Int)?
    private var isThere: Bool { goal.map { (engine.state.chapter, engine.state.part) >= ($0.chapter, $0.part) } ?? false }

    public init(book: Rulebook, seed: UInt64, habits: Habits = Habits()) {
        self.habits = habits
        now = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000)).addingTimeInterval(8 * 3600)
        engine = Engine(book: book, seed: seed, now: now)
    }

    private var book: Rulebook { engine.book }
    private var spots: Range<Spot> { engine.state.cells.indices }
    private var clock: String { String(format: "%02d:%02d", Int(played) / 60, Int(played) % 60) }

    @discardableResult
    private mutating func act(_ action: Action, _ seconds: Double) -> Bool {
        now.addTimeInterval(seconds)
        played += seconds
        counts[String(describing: action).prefix { $0 != "(" }.description, default: 0] += 1
        if keepsDiary { diary.append(Entry(now, .move(action))) }
        if report.stretches.last.map({ $0.chapter != engine.state.chapter || $0.part != engine.state.part }) ?? true { report.stretches.append(Stretch(chapter: engine.state.chapter, part: engine.state.part)) }
        let i = report.stretches.count - 1, before = engine.state.stats
        let full = engine.state.energy, log = engine.perform(action, at: now)
        if keepsDiary {
            written += 1
            if written.isMultiple(of: Fingerprint.every) { diary.append(Entry(now, .event(Fingerprint.event, Fingerprint.of(engine.state)))) }
        }
        count(log, action, full)
        report.stretches[i].minutes += seconds / 60
        report.stretches[i].taps += engine.state.stats.taps - before.taps
        report.stretches[i].merges += engine.state.stats.merges - before.merges
        report.stretches[i].wishes += engine.state.stats.wishes - before.wishes
        report.stretches[i].level = engine.state.level
        for h in log { note(h, i) }
        return !log.contains { if case .refused = $0 { true } else { false } }
    }

    private mutating func count(_ log: [Happening], _ action: Action, _ before: Int) {
        var left = log.reduce(0) { if case let .earned(.energy, n, _) = $1 { $0 + n } else { $0 } }
        for case let .leveledUp(_, reward) in log {
            report.sunshine["levels", default: 0] += reward.energy
            left -= reward.energy
        }
        let name = String(describing: action).prefix { $0 != "(" }.description
        if left > 0 { report.sunshine[name, default: 0] += left }
        let spent = before + left + log.reduce(0) { if case let .leveledUp(_, r) = $1 { $0 + r.energy } else { $0 } } - engine.state.energy
        if spent > 0 { report.sunshine["spent", default: 0] += spent } else if spent < 0 { report.sunshine["time", default: 0] -= spent }
    }

    private mutating func note(_ happening: Happening, _ i: Int) {
        let isFirstSitting = report.sessionLengths.isEmpty
        switch happening {
        case .projectDone(let p, _):
            report.stretches[i].projects.append((p.id, (played - lastProject) / 60))
            lastProject = played
            if isFirstSitting { report.firstSession.append("\(clock) project \(p.id)") }
        case let .leveledUp(n, _): if isFirstSitting { report.firstSession.append("\(clock) level \(n)") }
        case let .wishGranted(wish, _):
            lately = (lately + wish.needs).suffix(6)
            if isFirstSitting, engine.state.stats.wishes <= 3 { report.firstSession.append("\(clock) wish \(engine.state.stats.wishes)") }
        case let .wishArrived(wish):
            report.wishesCame += 1
            if wish.needs.contains(where: lately.contains) { report.echoes += 1 }
            if wish.needs.reduce(0, { $0 + engine.taps(for: $1) }) < engine.book.balance.wishTaps[wish.size] * 0.4 { report.smallWishes += 1 }
        case let .thanked(piece, _, _):
            lately = (lately + [piece.item]).suffix(6)
            report.happened["thanked", default: 0] += 1
        case .grew, .parcelOpened, .warmedUp, .uncovered, .clockStruck, .napEnded, .trainLeft, .ladybugArrived, .bubbled, .bubbleKept, .marketChanged, .gotBooster, .served:
            report.happened[String(describing: happening).prefix { $0 != "(" }.description, default: 0] += 1
        default: break
        }
    }

    public mutating func playThrough() -> Report {
        let start = Calendar.current.startOfDay(for: now)
        days: for day in 0..<habits.maxDays {
            report.days.append(Day())
            for hour in habits.sessions {
                now = max(now, start.addingTimeInterval((Double(day) * 24 + hour) * 3600))
                let before = played, why = session()
                report.endings[why, default: 0] += 1
                if !report.stretches.isEmpty { report.stretches[report.stretches.count - 1].jar.append(engine.state.energy) }
                report.sessionLengths.append((played - before) / 60)
                report.days[day].minutes += (played - before) / 60
                if why == "finished" || isThere { report.finished = true; break }
            }
            let s = engine.state
            report.days[day].chapter = s.chapter
            report.days[day].level = s.level
            report.days[day].wishes = s.stats.wishes
            report.days[day].projects = s.placed.count
            report.days[day].energy = s.stats.energySpent
            report.days[day].coins = s.coins
            if trace { print("day \(day + 1) ch\(s.chapter + 1).\(s.part + 1) L\(s.level) projects \(s.placed.count) free \(engine.freeSpots.count) min \(Int(report.days[day].minutes)) \(counts.sorted { $0.value > $1.value }.prefix(9).map { "\($0.key):\($0.value)" }.joined(separator: " "))"); counts = [:] }
            if report.finished { break days }
        }
        report.minutes = played / 60
        report.bestRun = engine.state.stats.bestRun
        report.ladybugs = engine.state.stats.ladybugs
        for producer in book.chainOrder where book.producers.contains(producer) {
            if let look = engine.look(of: producer), let first = book.firstLook(of: producer) { report.looks[producer] = look.tier - first.tier + 1 }
        }
        return report
    }

    /// The board as text, for looking into a game that went wrong.
    public var snapshot: String {
        let s = engine.state, b = book.balance
        let grid = s.cells.map { c -> String in
            let name = c.piece.map { $0.item.rawValue } ?? "·"
            return switch c.cover { case .open: name; case .wrapped: "(\(name))"; case .covered: "#"; case .shut: "##" }
        }
        var lines: [String] = []
        for r in stride(from: 0, to: grid.count, by: b.columns) {
            lines.append(grid[r..<(r + b.columns)].map { $0.padding(toLength: 10, withPad: " ", startingAt: 0) }.joined())
        }
        lines.append("cupboard: " + s.storage.map { $0?.item.rawValue ?? "-" }.joined(separator: " "))
        lines.append("at the door \(s.doorstep.count), projects: " + engine.openProjects.map { "\($0.id)\(engine.needs(of: $0))" }.joined(separator: " "))
        lines.append("wishes: " + s.wishes.map { "\($0.person)\($0.needs)" }.joined(separator: " "))
        lines.append("sunshine \(s.energy) coins \(s.coins) level \(s.level) belt \(s.belt)")
        return lines.joined(separator: "\n")
    }

    private mutating func session() -> String {
        let end = played + habits.sessionMinutes * 60
        act(.tick, 2)
        var idle = 0
        while played < end, !isThere {
            if engine.chapterDone {
                guard engine.state.chapter + 1 < book.chapters.count else { return "finished" }
                act(.startNextChapter, 60)
                continue
            }
            if trace, played - lastTrace > 300 {
                lastTrace = played
                print("  \(clock) ch\(engine.state.chapter + 1).\(engine.state.part + 1) jar \(engine.state.energy) short of \(engine.openProjects.map { "\($0.id)\(engine.needs(of: $0).map(\.rawValue))" }) wishes \(engine.state.wishes.map { $0.needs.map(\.rawValue) })")
            }
            let i = report.stretches.count - 1
            report.stretches[i].free.append(engine.freeSpots.count)
            report.stretches[i].pairs.append(engine.pairs.count)
            report.stretches[i].families.append(Set(spots.compactMap { engine.item(at: $0) }.filter { !$0.isProducer }.map(\.chain)).count)
            if step() { idle = 0; continue }
            if engine.state.energy < 1, habits.takesHugs, act(.buyOffer("hug"), 3) {
                report.stretches[report.stretches.count - 1].refuelled += 1
                continue
            }
            idle += 1
            if engine.state.energy > 0, idle < 4 { act(.tick, 15); continue }
            return engine.state.energy > 5 ? "nothing to do" : "out of sunshine"
        }
        return "time's up"
    }

    /// One sensible move. False if there's nothing to do.
    private mutating func step() -> Bool {
        let free = engine.freeSpots.count, projects = engine.openProjects
        if engine.state.ladybugWaiting { return act(.catchLadybug, 1) }
        for p in projects where !engine.ready(for: p).isEmpty { return act(.giveProject(p.id), engine.canFinish(p) ? 25 : 2) }
        for w in engine.state.wishes where engine.spots(for: w.needs) != nil && w.needs.allSatisfy(isSpare) { return act(.giveWish(w.id), 3) }
        if !engine.state.post.isEmpty { return act(.openPost, 4) }
        if engine.state.pawsLeft > 0 { return act(.pawsStep, 0.35) }
        if useBelt(free) { return true }
        if merge() { return true }
        for s in spots {
            guard let piece = engine.piece(at: s), !piece.isBubble else { continue }
            switch book[piece.item].role {
            case .parcel: if piece.isOpen, free > 4 { return act(.tap(s), 0.5) }
            case .plain: if engine.isTrain(book[piece.item]), engine.warmth(at: s) >= 25, act(.tap(s), 1.5) { return true }
            // Choosing somebody, a garment and a cloth takes a while.
            case .keepsake: if engine.goesHome(piece.item), engine.isLoose(s) { return act(.takeHome(s), 25) }
            case let .bundle(drops, _, _):
                let item = book[piece.item], berries = book[drops[0]].chain
                // Harvest, unless a project waits for this very family to grow further.
                let isGrowing = engine.openNeeds.contains { book[$0].chain == item.chain && book[$0].tier > item.tier }, isNeeded = engine.openNeeds.contains { book[$0].chain == berries }
                if free > 8, stillMissing.contains(berries), isNeeded || !isGrowing { return act(.tap(s), 0.5) }
            default: break
            }
        }
        if engine.canServe, let (vessel, taste) = supper { return act(.serve(vessel: vessel, taste: taste), 4) }
        if !engine.state.doorstep.isEmpty, free > 5 { return act(.takeFromDoorstep, 0.8) }
        if let price = engine.nextSlotPrice, engine.state.coins > price * 2 { return act(.buySlot, 2) }
        return free <= 2 ? makeRoom() : tapProducer()
    }

    private var stillMissing: Set<ChainID> {
        Set((engine.openProjects.map(engine.needs) + engine.state.wishes.map(\.needs)).flatMap { needs in zip(needs, engine.readiness(needs)).filter { !$0.1 }.map { book[$0.0].chain } })
    }

    /// Not a step on the way to something bigger that a project waits for.
    private func isSpare(_ id: ItemID) -> Bool {
        if habits.manner == .generous { return engine.spots(holding: id).count > engine.openNeeds.count { $0 == id } }
        let item = book[id], higher = engine.openNeeds.map { book[$0] }.filter { $0.chain == item.chain && (item.tier..<item.tier + 4).contains($0.tier) }
        return higher.isEmpty || engine.spots(holding: id).count > 2
    }

    /// The simplest supper that takes nothing anybody waits for.
    private var supper: (Spot, Spot)? {
        guard let kitchen = book.kitchen else { return nil }
        let wanted = engine.wanted
        func cheapest(_ kinds: [[ItemID]]) -> Spot? {
            let fits = Set(kinds.flatMap(\.self)).subtracting(wanted)
            return spots.filter { engine.isLoose($0) && fits.contains(engine.item(at: $0)!.id) }.min { engine.item(at: $0)!.tier < engine.item(at: $1)!.tier }
        }
        guard let vessel = cheapest(kitchen.vessels), let taste = cheapest(kitchen.tastes), engine.item(at: vessel)!.tier + engine.item(at: taste)!.tier <= 9 else { return nil }
        return (vessel, taste)
    }

    private mutating func useBelt(_ free: Int) -> Bool {
        let needed = Set(engine.openNeeds.map { book[$0].chain })
        if engine.state.belt[.joker] != nil, let best = spots.filter({ engine.canUse(.joker, on: $0) && needed.contains(engine.item(at: $0)!.chain) }).max(by: { engine.item(at: $0)!.tier < engine.item(at: $1)!.tier }), engine.item(at: best)!.tier >= 5 {
            return act(.useBooster(.joker, on: best), 2)
        }
        if engine.state.belt[.paws] != nil, engine.pairs.count >= 5 || free < 4 { return act(.useBooster(.paws, on: nil), 2) }
        if engine.state.belt[.jar] != nil, engine.state.energy < 30, engine.state.freeTaps == 0 { return act(.useBooster(.jar, on: nil), 2) }
        return false
    }

    // MARK: Merging

    private func thirst(around spot: Spot) -> Int { engine.neighbours(spot).count { engine.ring(at: $0) != nil } }

    /// Merges everything that isn't waiting to be handed over, beside something that wants warmth if that's easy.
    private mutating func merge() -> Bool {
        var keep: [ItemID: Int] = [:]
        let steps = engine.openNeeds.map { book[$0] }
        func isStep(_ id: ItemID) -> Bool { steps.contains { $0.chain == book[id].chain && $0.tier > book[id].tier } }
        let asked = engine.state.wishes.flatMap(\.needs)
        for need in (habits.manner == .practical ? asked.filter { !isStep($0) } : asked) + engine.openNeeds { keep[need, default: 0] += 1 }
        for pair in engine.pairs {
            let id = engine.item(at: pair.from)!.id, isWrapped = engine.state.cells[pair.to].cover == .wrapped
            guard engine.spots(holding: id).count - (isWrapped ? 1 : 2) >= keep[id, default: 0] else { continue }
            if isWrapped { return act(.merge(from: pair.from, to: pair.to), habits.merge) }
            let (from, to) = thirst(around: pair.from) > thirst(around: pair.to) ? (pair.to, pair.from) : (pair.from, pair.to)
            if thirst(around: to) == 0, book[id].tier >= 2, let better = engine.freeSpots.max(by: { thirst(around: $0) < thirst(around: $1) }), thirst(around: better) > 0 {
                guard act(.move(from: to, to: better), habits.tap) else { return false }
                return act(.merge(from: from, to: better), habits.merge)
            }
            return act(.merge(from: from, to: to), habits.merge)
        }
        return false
    }

    // MARK: Tapping

    private mutating func tapProducer() -> Bool {
        let isGift = engine.state.freeTaps > 0
        if habits.usesDouble, !engine.state.isDouble, !isGift, engine.state.level >= book.balance.doubleFrom, engine.state.energy > book.balance.energyCap / 2 { act(.setDouble(true), 1) }
        if engine.state.isDouble, engine.state.energy < book.balance.energyCap / 4 { act(.setDouble(false), 1) }
        let projects = engine.openNeeds, wishes = engine.state.wishes.flatMap(\.needs)
        func missing(_ needs: [ItemID]) -> [ItemID] { zip(needs, engine.readiness(needs)).filter { !$0.1 }.map(\.0) }
        func quickest(_ needs: [ItemID]) -> [ItemID] { needs.sorted { engine.taps(for: $0) < engine.taps(for: $1) } }
        // Two taps out of three go towards one project, the rest towards whichever wish is closest.
        taps += 1
        let forProjects = quickest(missing(projects)), all = quickest(missing(projects) + missing(wishes))
        for goal in (taps / 12).isMultiple(of: 3) ? all : forProjects + all {
            let family = book[goal].chain, maker = book.makerOf[family] ?? book.bundleOf[family].flatMap { book.makerOf[book[$0].chain] }
            let best = spots.filter { s in
                guard let piece = engine.piece(at: s), let item = engine.item(at: s), item.isProducer, item.chain == maker else { return false }
                return isGift || piece.free > 0 || engine.state.energy > 0
            }.max { engine.item(at: $0)!.tier < engine.item(at: $1)!.tier }
            if let best {
                let made = book.makerOf[family] == nil ? book.bundleOf[family].map { book[$0].chain } : family
                if engine.canChoose(best), engine.piece(at: best)!.only != made { act(.choose(best, made), 0.6) }
                return act(.tap(best), habits.tap)
            }
        }
        return false
    }

    private mutating func makeRoom() -> Bool {
        let wanted = Set(engine.wanted.map { book[$0].chain }), needs = engine.state.wishes.flatMap(\.needs) + engine.openNeeds
        let junk = spots.filter { s in
            guard engine.isLoose(s), let item = engine.item(at: s), item.isGood else { return false }
            return engine.spots(holding: item.id).count > needs.count { $0 == item.id }
        }
        func value(_ s: Spot) -> Double {
            let item = engine.item(at: s)!
            return item.next == nil ? 0.5 : pow(2, Double(item.tier)) * (wanted.contains(item.chain) ? 5 : 1)
        }
        guard let worst = junk.min(by: { value($0) < value($1) }) else { return false }
        if engine.state.storage.contains(where: { $0 == nil }), value(worst) > 6 { return act(.stow(worst, slot: nil), 1) }
        report.sold += 1
        report.stretches[report.stretches.count - 1].sold += 1
        return act(.sell(worst), 1)
    }
}
