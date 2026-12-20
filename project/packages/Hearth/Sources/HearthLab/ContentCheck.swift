import Foundation
import HearthCore

/// Finds mistakes in a game's content that would only show up after hours of play.
public struct ContentCheck {
    public private(set) var problems: [String] = []
    public private(set) var notes: [String] = []
    let book: Rulebook

    public init(_ book: Rulebook) {
        self.book = book
        checkIDs()
        checkBoard()
        checkProjects()
        checkTastes()
    }

    private mutating func problem(_ text: String) { problems.append(text) }

    private func known(_ id: ItemID) -> Bool {
        if id.rawValue.hasPrefix("?plain.") || id.rawValue.hasPrefix("?part.") { return true }
        return book.items[id] != nil
    }

    private mutating func check(_ ids: [ItemID], _ place: String) {
        for id in ids {
            if !known(id) { problem("\(place) uses unknown item \(id)") }
            if let item = book.items[id], item.tier > book.chains[item.chain]!.top { problem("\(place) uses \(id), and nothing leads there yet") }
        }
    }

    private mutating func checkIDs() {
        for item in book.items.values {
            switch item.role {
            case let .producer(drops, _, _, _): check(drops.entries.map(\.item), "\(item.id)")
            case let .bundle(drops, _, leaves): check(drops.entries.map(\.item) + (leaves.map { [$0] } ?? []), "\(item.id)")
            case let .parcel(drops, _, _): check(drops.entries.map(\.item), "\(item.id)")
            default: break
            }
            if item.name.count > 22 { problem("\(item.id) has a long name: \(item.name)") }
        }
        for chapter in book.chapters {
            check(chapter.arrives + chapter.reward.items, "chapter \(chapter.id)")
            for p in chapter.projects {
                check(p.needs + p.reward.items, "project \(p.id)")
                for other in p.after where !chapter.projects.contains(where: { $0.id == other }) { problem("project \(p.id) waits for \(other), which isn't in its chapter") }
            }
        }
        for (i, r) in book.balance.levelRewards.enumerated() { check(r.items, "level \(i + 2)") }
        for o in book.offers { check(o.reward.items, "offer \(o.id)") }
        for r in book.dailyGifts { check(r.items, "daily gift") }
        check(book.runGifts.entries.map(\.item), "run gifts")
    }

    private mutating func checkBoard() {
        let size = book.balance.rows * book.balance.columns
        if book.start.count != size { problem("starting board has \(book.start.count) cells, needs \(size)") }
        for cell in book.start {
            switch cell {
            case let .item(id), let .wrapped(id), let .covered(id?): check([id], "starting board")
            default: break
            }
        }
        let free = book.start.filter { $0 == .empty }.count
        notes.append("starting board: \(free) free, \(book.start.filter { if case .wrapped = $0 { true } else { false } }.count) wrapped, \(book.start.filter { if case .covered = $0 { true } else { false } }.count) hidden")
    }

    /// Walks the story in order and makes sure each project can be made with what the player has by then.
    private mutating func checkProjects() {
        var owned = Set(book.start.compactMap { cell -> ItemID? in if case let .item(id) = cell { id } else { nil } })
        func chains() -> Set<ChainID> {
            var out: Set<ChainID> = []
            for id in owned { if case let .producer(drops, _, _, _)? = book.items[id]?.role { out.formUnion(drops.entries.compactMap { book.items[$0.item]?.chain }) } }
            for item in book.items.values { if case let .bundle(drops, _, _) = item.role, out.contains(item.chain) { out.formUnion(drops.entries.compactMap { book.items[$0.item]?.chain }) } }
            return out
        }
        for chapter in book.chapters {
            owned.formUnion(chapter.arrives)
            var done: Set<ProjectID> = []
            var left = chapter.projects
            var total = 0.0
            while !left.isEmpty {
                let open = left.filter { $0.after.allSatisfy(done.contains) }
                let makeable = open.filter { p in p.needs.allSatisfy { chains().contains(book.items[$0]!.chain) } }
                guard !makeable.isEmpty else {
                    problem("chapter \(chapter.id) gets stuck at \(open.map(\.id.rawValue)): missing \(Set(open.flatMap(\.needs).map { book.items[$0]!.chain }).subtracting(chains()).sorted())")
                    break
                }
                for p in makeable {
                    done.insert(p.id)
                    owned.formUnion(p.reward.items)
                    total += p.needs.reduce(0) { $0 + book[$1].cost }
                }
                left.removeAll { done.contains($0.id) }
            }
            notes.append("chapter \(chapter.id): \(chapter.projects.count) projects, about \(Int(total)) energy with the simplest producers")
        }
    }

    private mutating func checkTastes() {
        for t in book.tastes {
            if t.lines.isEmpty { problem("\(t.person) has nothing to say") }
            for c in t.chains where book.chains[c] == nil { problem("\(t.person) likes unknown chain \(c)") }
        }
        let liked = Set(book.tastes.flatMap(\.chains)), used = Set(book.chapters.flatMap(\.projects).flatMap(\.needs).map { book[$0].chain })
        for chain in book.chains.values where !chain.isSpecial && !chain.items.contains(where: { book[$0].isProducer }) {
            if !liked.contains(chain.id), !used.contains(chain.id) { problem("nobody ever needs \(chain.id)") }
        }
    }
}
