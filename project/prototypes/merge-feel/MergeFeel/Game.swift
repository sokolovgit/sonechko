import Foundation
import Observation

struct Piece: Codable, Identifiable, Equatable {
    enum Kind: Codable, Hashable { case item(Chain, Int), producer(Chain) }
    let id: Int
    var kind: Kind

    var sprite: Sprite {
        switch kind {
        case let .item(chain, tier): .item(chain, tier, style: 0)
        case let .producer(chain): .producer(chain)
        }
    }
}

struct Wish: Codable, Identifiable, Equatable {
    let id: Int
    let person: Person
    let chain: Chain
    let tier: Int
    let line: String
    var kind: Piece.Kind { .item(chain, tier) }
    var isFurniture: Bool { tier == chain.top }
}

struct MergeResult {
    let piece: Piece
    let run: Int
    let uncovered: [Int]
    let twin: Int?
}

enum SpawnResult { case spawned(Piece, Int), noRoom, noEnergy }

@Observable
final class Game {
    static let cols = 7
    static let refillsPerDay = 3

    private struct Save: Codable {
        var cells: [Piece?], covered: [Bool], wishes: [Wish], placed: [Chain: Int]
        var energy: Int, energyDate: Date, nextID: Int, nextWish: Int, wishesDone: Int
        var mergesSinceLadybug: Int, refillDay: Date, refillsUsed: Int
    }

    private var s: Save
    @ObservationIgnored private let tuning: Tuning
    @ObservationIgnored private var lastMerge = Date.distantPast
    @ObservationIgnored private var lastTick = Date()
    @ObservationIgnored private var run = 0
    @ObservationIgnored var onLuckySecond: ((Int) -> Void)?

    private(set) var ladybugWaiting = false
    private(set) var luckyLeft = 0.0
    var paused = false
    var selected: Int?

    var rows: Int { s.cells.count / Self.cols }
    var cells: [Piece?] { s.cells }
    var covered: [Bool] { s.covered }
    var wishes: [Wish] { s.wishes }
    var placed: [Chain: Int] { s.placed }
    var energy: Int { s.energy }
    var wishesDone: Int { s.wishesDone }
    var isLucky: Bool { luckyLeft > 0 }
    var refillsLeft: Int { Calendar.current.isDateInToday(s.refillDay) ? max(0, Self.refillsPerDay - s.refillsUsed) : Self.refillsPerDay }
    var secondsToNextEnergy: Int? {
        guard s.energy < Int(tuning.v.maxEnergy) else { return nil }
        return max(0, Int(tuning.v.secondsPerEnergy - Date().timeIntervalSince(s.energyDate)))
    }

    init(tuning: Tuning) {
        self.tuning = tuning
        s = UserDefaults.standard.data(forKey: "game").flatMap { try? JSONDecoder().decode(Save.self, from: $0) }
            ?? Self.fresh(tuning.v)
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(s), forKey: "game")
    }

    func reset() {
        s = Self.fresh(tuning.v)
        luckyLeft = 0
        ladybugWaiting = false
        selected = nil
        run = 0
        save()
    }

    private static func fresh(_ v: TuningValues) -> Save {
        let rows = Int(v.rows.rounded()), mid = rows / 2
        let count = cols * rows
        var cells = [Piece?](repeating: nil, count: count)
        var covered = [Bool](repeating: true, count: count)
        var id = 0
        for r in (mid - 1)...min(mid + 2, rows - 1) { for c in 1...5 { covered[r * cols + c] = false } }
        for i in 0..<count where covered[i] && Double.random(in: 0..<1) < 0.7 {
            id += 1
            cells[i] = Piece(id: id, kind: .item(Chain.allCases.randomElement()!, [1, 1, 2, 2, 3].randomElement()!))
        }
        for (chain, cell) in zip(Chain.allCases, [mid * cols + 2, mid * cols + 3, mid * cols + 4]) {
            id += 1
            cells[cell] = Piece(id: id, kind: .producer(chain))
        }
        return Save(
            cells: cells, covered: covered, wishes: (0..<3).map(wish), placed: [:],
            energy: Int(v.maxEnergy), energyDate: Date(), nextID: id + 1, nextWish: 3, wishesDone: 0,
            mergesSinceLadybug: 0, refillDay: .distantPast, refillsUsed: 0
        )
    }

    private static func wish(_ n: Int) -> Wish {
        let script: [(Person, Chain, Int, String)] = [
            (.robin, .sewing, 3, "My sleeve has a hole in it."),
            (.sam, .candle, 3, "A little light for the windowsill?"),
            (.cat, .book, 2, "Mrow. (Something to sit on.)"),
            (.sam, .sewing, 4, "The floor is not a pillow."),
            (.robin, .book, 3, "One chapter before bed."),
            (.cat, .sewing, 5, "Mrow. (Something taller.)"),
            (.robin, .candle, 4, "The power's out again."),
            (.sam, .sewing, 7, "Somewhere proper to sit. Please."),
            (.robin, .candle, 6, "Let's light up that corner."),
            (.sam, .book, 4, "I found more books. Sorry."),
            (.robin, .book, 6, "Okay, we need a bookcase."),
        ]
        if n < script.count {
            let w = script[n]
            return Wish(id: n, person: w.0, chain: w.1, tier: w.2, line: w.3)
        }
        let chain = Chain.allCases.randomElement()!
        let tier = [3, 3, 4, 4, 5, chain.top].randomElement()!
        return Wish(id: n, person: Person.allCases.randomElement()!, chain: chain, tier: tier, line: "Could we have one of these?")
    }

    // MARK: Time

    func tick() {
        let now = Date()
        let dt = min(now.timeIntervalSince(lastTick), 0.5)
        lastTick = now

        let maxEnergy = Int(tuning.v.maxEnergy)
        if s.energy >= maxEnergy {
            s.energyDate = now
        } else {
            let gained = Int(now.timeIntervalSince(s.energyDate) / tuning.v.secondsPerEnergy)
            if gained > 0 {
                s.energy = min(maxEnergy, s.energy + gained)
                s.energyDate = s.energyDate.addingTimeInterval(Double(gained) * tuning.v.secondsPerEnergy)
            }
        }

        if luckyLeft > 0, !paused {
            let before = Int(luckyLeft.rounded(.up))
            luckyLeft = max(0, luckyLeft - dt)
            let after = Int(luckyLeft.rounded(.up))
            if after != before { onLuckySecond?(after) }
        }
    }

    func startLucky() {
        ladybugWaiting = false
        s.mergesSinceLadybug = 0
        luckyLeft = tuning.v.luckySeconds
    }

    func callLadybug() { ladybugWaiting = true }

    func refill() -> Bool {
        guard refillsLeft > 0 else { return false }
        s.refillsUsed = Calendar.current.isDateInToday(s.refillDay) ? s.refillsUsed + 1 : 1
        s.refillDay = Date()
        s.energy = max(s.energy, Int(tuning.v.maxEnergy))
        save()
        return true
    }

    // MARK: Board

    private func newPiece(_ kind: Piece.Kind) -> Piece {
        defer { s.nextID += 1 }
        return Piece(id: s.nextID, kind: kind)
    }

    func piece(at i: Int) -> Piece? { s.covered[i] ? nil : s.cells[i] }
    func isOpen(_ i: Int) -> Bool { !s.covered[i] && s.cells[i] == nil }
    func index(of id: Int) -> Int? { s.cells.firstIndex { $0?.id == id } }

    func canMerge(_ a: Int, _ b: Int) -> Bool {
        guard a != b, let x = piece(at: a), let y = piece(at: b), x.kind == y.kind, case let .item(chain, tier) = x.kind else { return false }
        return tier < chain.top
    }

    private func neighbours(_ i: Int) -> [Int] {
        let r = i / Self.cols, c = i % Self.cols
        return [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]
            .filter { (0..<rows).contains($0.0) && (0..<Self.cols).contains($0.1) }
            .map { $0.0 * Self.cols + $0.1 }
    }

    func merge(from: Int, to: Int) -> MergeResult? {
        guard canMerge(from, to), case let .item(chain, tier)? = s.cells[to]?.kind else { return nil }
        let now = Date()
        run = now.timeIntervalSince(lastMerge) <= tuning.v.runWindow ? run + 1 : 1
        lastMerge = now

        let piece = newPiece(.item(chain, tier + 1))
        s.cells[from] = nil
        s.cells[to] = piece
        let opened = neighbours(to).filter { s.covered[$0] }
        for i in opened { s.covered[i] = false }

        if !isLucky, !ladybugWaiting {
            s.mergesSinceLadybug += 1
            if s.mergesSinceLadybug >= Int(tuning.v.mergesPerLadybug) { ladybugWaiting = true }
        }
        selected = to
        save()
        return MergeResult(piece: piece, run: run, uncovered: opened, twin: s.cells.indices.first { canMerge(to, $0) })
    }

    func moveOrSwap(from: Int, to: Int) {
        s.cells.swapAt(from, to)
        selected = to
        save()
    }

    func spawn(from producer: Int) -> SpawnResult? {
        guard case let .producer(own)? = piece(at: producer)?.kind else { return nil }
        guard isLucky || s.energy > 0 else { return .noEnergy }
        func distance(_ i: Int) -> Int {
            let dr = i / Self.cols - producer / Self.cols, dc = i % Self.cols - producer % Self.cols
            return dr * dr + dc * dc
        }
        guard let target = s.cells.indices.filter(isOpen).shuffled().min(by: { distance($0) < distance($1) }) else { return .noRoom }

        let chain = Double.random(in: 0..<1) < tuning.v.mixedDrops ? Chain.allCases.filter { $0 != own }.randomElement()! : own
        var tier = Double.random(in: 0..<1) < tuning.v.tier2Chance ? 2 : 1
        if isLucky { tier += 1 } else { s.energy -= 1 }
        let piece = newPiece(.item(chain, tier))
        s.cells[target] = piece
        save()
        return .spawned(piece, target)
    }

    func giveAway(_ i: Int) {
        guard case .item? = piece(at: i)?.kind else { return }
        s.cells[i] = nil
        selected = nil
        save()
    }

    // MARK: Wishes

    func cell(for wish: Wish) -> Int? { s.cells.indices.first { piece(at: $0)?.kind == wish.kind } }

    func take(for wish: Wish) -> Int? {
        guard let i = cell(for: wish) else { return nil }
        s.cells[i] = nil
        selected = nil
        return i
    }

    func complete(_ wish: Wish) {
        guard let slot = s.wishes.firstIndex(of: wish) else { return }
        s.wishes[slot] = Self.wish(s.nextWish)
        s.nextWish += 1
        s.wishesDone += 1
        s.energy += max(1, Int((Double(1 << (wish.tier - 1)) * tuning.v.wishRefund).rounded()))
        if wish.isFurniture, s.placed[wish.chain] == nil { s.placed[wish.chain] = 0 }
        save()
    }

    func restyle(_ chain: Chain, _ style: Int) {
        s.placed[chain] = style
        save()
    }

    // MARK: Shortcuts for the tuning panel

    /// Tiers 1 to 6 and a spare button: one long run up to the armchair.
    func setUpRun() {
        clearItems()
        let spots = [3, 2, 5, 1, 6, 4].map { $0 * Self.cols + ($0.isMultiple(of: 2) ? 1 : 5) }
        for (k, i) in spots.enumerated() { put(.item(.sewing, k + 1), near: i) }
        put(.item(.sewing, 1), near: 5 * Self.cols + 3)
        save()
    }

    func crowd() {
        while s.cells.indices.filter(isOpen).count > 4 {
            put(.item(Chain.allCases.randomElement()!, [1, 2, 2, 3, 3, 4].randomElement()!), near: Int.random(in: 0..<s.cells.count))
        }
        save()
    }

    func openEverything() {
        s.covered = s.covered.map { _ in false }
        save()
    }

    func grantArmchair() {
        if s.cells.indices.filter(isOpen).isEmpty { clearItems() }
        put(.item(.sewing, 7), near: 5 * Self.cols + 3)
        if !s.wishes.contains(where: { $0.kind == .item(.sewing, 7) }) {
            s.wishes[0] = Wish(id: s.nextWish, person: .sam, chain: .sewing, tier: 7, line: "Somewhere proper to sit. Please.")
            s.nextWish += 1
        }
        save()
    }

    private func clearItems() {
        for i in s.cells.indices { if case .item? = piece(at: i)?.kind { s.cells[i] = nil } }
        selected = nil
    }

    private func put(_ kind: Piece.Kind, near i: Int) {
        func d(_ j: Int) -> Int { abs(j / Self.cols - i / Self.cols) + abs(j % Self.cols - i % Self.cols) }
        guard let spot = s.cells.indices.filter(isOpen).min(by: { d($0) < d($1) }) else { return }
        s.cells[spot] = newPiece(kind)
    }
}
