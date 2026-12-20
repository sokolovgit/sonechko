import Foundation
import HearthCore
import SonechkoArt
import SonechkoContent

/// Version 3 took everything off the board that isn't a thing, gave each family one producer that grows with pieces, and moved looks into the house.
struct OldBoard {
    private var state: Upgrade.JSON
    private var coins = 0, sunshine = 0, stars = 0
    private var belt: [Booster: Int] = [:]
    /// Loose parts of each producer, counted in the smallest old size, and the best look of each producer.
    private var parts: [ChainID: Int] = [:], best: [ChainID: Int] = [:]
    private var nextID: Int
    private let book = World.book

    private static let coinsFor = [2, 6, 15, 36, 85], sunshineFor = [5, 12, 28, 65], starsFor = [3, 8, 20, 50], dewdropsFor = [1, 3, 7, 16]
    private static let coinsForADewdrop = 10

    static func upgrade(_ save: inout Upgrade.JSON) {
        guard let state = save["state"] as? Upgrade.JSON else { return }
        var board = OldBoard(state)
        save["house"] = board.house()
        if var progress = save["progress"] as? Upgrade.JSON {
            progress["notes"] = Array(0..<(progress["finales"] as? Int ?? 0))
            save["progress"] = progress
        }
        board.clear()
        save["state"] = board.state
    }

    private init(_ state: Upgrade.JSON) {
        self.state = state
        nextID = state["nextID"] as? Int ?? 1
    }

    /// The old wallpapers and floors by number, in the closest cloth and wood.
    private static let walls: [Wall] = [
        Wall(Cloth(.plain, 1)), Wall(Cloth(.leaves, 0, 15)), Wall(Cloth(.stripes, 0, 11)), Wall(Cloth(.dots, 11, 0)), Wall(Cloth(.plain, 1), mural: .meadow), Wall(Cloth(.plain, 5), mural: .night), Wall(Cloth(.gingham, 0, 11)),
    ]
    private static let floors = [Floor(.boards, 2), Floor(.boards, 4), Floor(.tiles, Timber.painted(0), 22), Floor(.herringbone, 2), Floor(.boards, Timber.painted(7)), Floor(.bricks, Timber.painted(19), 3)]

    private func house() -> Upgrade.JSON {
        let shown = state["shownDecor"] as? [String: String] ?? [:], styles = state["placed"] as? [String: Int] ?? [:]
        let rooms = Dictionary(uniqueKeysWithValues: book.chapters.enumerated().map { ($1.id.rawValue, $0) })
        func decor<T>(_ kind: String, _ list: [T]) -> [Int: T] {
            Dictionary(uniqueKeysWithValues: shown.compactMap { slot, id in
                guard slot.hasPrefix(kind), let room = rooms[String(slot.dropFirst(kind.count))], let i = Int(id.split(separator: ".").last ?? ""), list.indices.contains(i) else { return nil }
                return (room, list[i])
            })
        }
        var house = House()
        for (id, style) in styles {
            guard var finish = Furnishing.byProject[id]?.offers[style % 3] else { continue }
            // Back then three pieces had shapes of their own, and everything else had one.
            finish.shape = style % (["pendant": 2, "nightlight": 3, "swing": 3][id] ?? 1)
            house.finishes[ProjectID(id)] = finish
        }
        house.walls = decor("wall.", Self.walls)
        house.floors = decor("floor.", Self.floors)
        if let paper = house.finishes["wallpaper"], house.walls[2] == nil { house.walls[2] = Wall(paper) }
        let json = try? JSONSerialization.jsonObject(with: JSONEncoder().encode(house))
        return json as? Upgrade.JSON ?? [:]
    }

    private mutating func clear() {
        let now = Date.timeIntervalSinceReferenceDate
        func pieces(_ key: String) -> [Upgrade.JSON?] { (state[key] as? [Any] ?? []).map { $0 as? Upgrade.JSON } }
        let cells = (state["cells"] as? [Upgrade.JSON] ?? []), cupboard = pieces("storage"), doorstep = pieces("doorstep").compactMap(\.self)
        for piece in cells.compactMap({ $0["piece"] as? Upgrade.JSON }) + cupboard.compactMap(\.self) + doorstep {
            guard let (chain, tier) = split(piece), book.producers.contains(chain), tier > 3 else { continue }
            best[chain] = max(best[chain] ?? 0, tier)
        }

        var seen: Set<ChainID> = []
        state["cells"] = cells.map { cell -> Upgrade.JSON in
            var cell = cell
            let isHidden = cell["cover"] as? String == "covered"
            cell["piece"] = (cell["piece"] as? Upgrade.JSON).flatMap { keep($0, isHidden: isHidden, now, &seen) }
            if cell["piece"] == nil, !isHidden { cell["cover"] = "open" }
            return cell
        }
        state["storage"] = cupboard.map { piece -> Any in piece.flatMap { keep($0, isHidden: false, now, &seen) } ?? NSNull() }
        var arriving = doorstep.compactMap { keep($0, isHidden: false, now, &seen) }
        for (chain, count) in parts.sorted(by: { $0.key < $1.key }) {
            // Never two of the same: a producer needs each of its three pieces once.
            arriving += (1...min(3, max(1, count / 4))).map { piece in
                defer { nextID += 1 }
                return ["id": nextID, "item": "\(chain).\(piece)", "charges": 0]
            }
        }
        state["doorstep"] = arriving

        func add(_ amount: Int, to key: String) { state[key] = (state[key] as? Int ?? 0) + amount }
        add(coins + (state["gems"] as? Int ?? 0) * Self.coinsForADewdrop, to: "coins")
        add(sunshine, to: "energy")
        add(stars, to: "xp")
        state["belt"] = Dictionary(uniqueKeysWithValues: belt.map { ($0.key.rawValue, $0.value) })
        state["nextID"] = nextID
        let placed = state["placed"] as? [String: Int] ?? [:]
        state["placed"] = book.chapters.flatMap(\.projects).map(\.id.rawValue).filter { placed[$0] != nil }
        state["seen"] = (state["seen"] as? [String] ?? []).filter { book.items[ItemID($0)] != nil }
        if var stats = state["stats"] as? Upgrade.JSON {
            stats["ladybugs"] = stats["luckyMinutes"]
            state["stats"] = stats
        }
        for gone in ["wishes", "market", "gems", "claimed", "ownedDecor", "shownDecor", "luckyUntil", "luckyPaused", "marketDate", "refillsToday", "dailyClaims", "dailyClaimedToday", "lastSold", "version"] { state[gone] = nil }
        state["wishes"] = [Any]()
        state["market"] = [Any]()
    }

    private func split(_ piece: Upgrade.JSON) -> (ChainID, Int)? {
        let words = (piece["item"] as? String ?? "").split(separator: ".")
        guard words.count == 2, let tier = Int(words[1]) else { return nil }
        return (ChainID(String(words[0])), tier)
    }

    /// The piece as it lies on the new board, or nil if it went somewhere else.
    private mutating func keep(_ old: Upgrade.JSON, isHidden: Bool, _ now: TimeInterval, _ seen: inout Set<ChainID>) -> Upgrade.JSON? {
        guard let (chain, tier) = split(old), tier > 0 else { return nil }
        func worth(_ list: [Int]) -> Int { isHidden ? 0 : list[min(tier, list.count) - 1] }
        switch chain {
        case "coin": coins += worth(Self.coinsFor)
        case "sun": sunshine += worth(Self.sunshineFor)
        case "star": stars += worth(Self.starsFor)
        case "gem": coins += worth(Self.dewdropsFor) * Self.coinsForADewdrop
        case "joker": belt[.joker, default: 0] += 1
        case "scissors": belt[.scissors, default: 0] += 1
        case "ladybug": belt[.jar, default: 0] += 1
        case "glass": belt[.paws, default: 0] += 1
        default:
            guard let item = book.items[ItemID("\(chain).\(tier)")] else { return nil }
            var piece: Upgrade.JSON = ["id": old["id"] as? Int ?? 0, "item": item.id.rawValue, "charges": old["charges"] as? Int ?? 0]
            if item.isPart {
                if !isHidden { parts[chain, default: 0] += 1 << (tier - 1) }
                return nil
            }
            if item.isProducer, !isHidden {
                // The best one stays, every other one is worth a few pieces.
                guard tier == best[chain], seen.insert(chain).inserted else {
                    parts[chain, default: 0] += 8
                    return nil
                }
            }
            if item.isParcel, let ready = old["readyAt"] as? TimeInterval { piece["open"] = ready <= now }
            if old["bubbleUntil"] as? TimeInterval != nil { piece["bubble"] = book.balance.bubbleLife }
            return piece
        }
        return nil
    }
}
