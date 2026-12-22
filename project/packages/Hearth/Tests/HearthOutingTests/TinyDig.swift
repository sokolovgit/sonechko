import Foundation
import HearthCore
@testable import HearthOuting

let cup = Find("cup", "Cup", 2, 1), jar = Find("jar", "Jar", 2, 2, isBroken: true), spoon = Find("spoon", "Spoon", 3, 1), plank = Find("plank", "Plank", 4, 1)
let tin = Find("tin", "Tin", 1, 1, gift: Reward(coins: 5)), box = Find("box", "Box", 1, 1, gift: Reward(energy: 7))
let someday = Date(timeIntervalSince1970: 1_800_000_000)

private let chains = [
    Chain("tool", "Tools", (1...7).map { .init("Tool \($0)") }),
    Chain("sherd", "Sherds", (1...7).map { .init("Sherd \($0)") }),
    Chain("roll", "Roll", [.init("Tool roll", "", .producer(Workshop(makes: ["tool"], odds: [1, 1])))]),
    Chain("sieve", "Sieve", [.init("Sieve", "", .producer(Workshop(makes: ["sherd"], odds: [1])))]),
]

func book(columns: Int, rows: Int, sources: [Spot: ItemID] = [:], _ visits: [Visit], tune: (inout OutingRules) -> Void = { _ in }) -> OutingBook {
    var rules = OutingRules()
    (rules.columns, rules.rows) = (columns, rows)
    tune(&rules)
    return OutingBook(chains: chains, sources: sources, buries: "sherd", visits: visits, rules: rules)
}

/// A dig in the middle of things, drawn with the farthest row on top: `.` is a free cell, a number is earth, and `2:sherd.1` is earth with something in it.
func dig(_ board: String, finds: [ItemID: [Spot]] = [:], requests: [Request] = [], tune: (inout OutingRules) -> Void = { _ in }) -> Outing {
    let lines = board.split(separator: "\n").map { $0.split(separator: " ") }
    let pit = Pit("Pit", earth: [], finds: [cup, jar, spoon, plank, tin, box], requests: requests), small = Pit("Next", earth: [1], finds: [cup], requests: [])
    var state = Outing.State()
    state.guests = [.init("a"), .init("b")]
    state.cells = lines.flatMap(\.self).map { token in
        let parts = token.split(separator: ":"), earth = Int(parts[0]) ?? 0
        guard let name = parts.last, name != ".", Int(name) == nil else { return .init(earth: earth) }
        defer { state.nextID += 1 }
        return .init(earth: earth, piece: Piece(id: state.nextID, item: ItemID(String(name))))
    }
    state.buried = finds.sorted { $0.key < $1.key }.map { .init($0.key, $0.value) }
    state.requests = requests.map(\.id)
    return Outing(book: book(columns: lines[0].count, rows: lines.count, [Visit([pit, small], present: Reward())], tune: tune), state: state)
}

/// A visit from the start: four rows of five, with a roll and a sieve in the lower corners.
func visit(_ pits: [Pit], present: Reward = Reward(), seed: UInt64 = 1, tune: (inout OutingRules) -> Void = { _ in }) -> Outing {
    var g = Outing(book: book(columns: 5, rows: 4, sources: [15: "roll.1", 19: "sieve.1"], [Visit(pits, present: present)], tune: tune))
    g.perform(.setOut(with: ["a", "b"], seed: seed))
    return g
}

extension Outing {
    var earth: [Int] { state.cells.map(\.earth) }
    func count(_ id: ItemID) -> Int { spots(holding: id).count }
    /// Every loose thing on the board and in the tray.
    var loose: [ItemID] { (state.cells.filter { $0.earth == 0 }.compactMap(\.piece) + state.tray).map(\.item).filter { !book[$0].isProducer }.sorted() }

    mutating func clearEverything() {
        for spot in state.cells.indices { state.cells[spot].earth = 0 }
        state.buried = []
        state.requests = []
    }
}
