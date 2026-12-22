import Foundation
import HearthCore

/// Finds mistakes in a game's content that would only show up after hours of play.
public struct ContentCheck {
    public private(set) var problems: [String] = []
    public private(set) var notes: [String] = []
    let book: Rulebook

    /// What fits on a board without turning into a search.
    private static let mostFamilies = 6, mostProducers = 6

    public init(_ book: Rulebook) {
        self.book = book
        checkIDs()
        checkBoard()
        checkStory()
        checkTastes()
    }

    private mutating func problem(_ text: String) { problems.append(text) }

    private func known(_ id: ItemID) -> Bool { book.items[id] != nil || id.rawValue.hasPrefix("?good.") || id.rawValue.hasPrefix("?part") }

    private mutating func checkIDs() {
        func check(_ ids: [ItemID], _ place: String) { for id in ids where !known(id) { problem("\(place) uses unknown item \(id)") } }
        func check(_ table: LootTable, _ place: String) { check((table.sure + table.entries.map(\.loot)).compactMap { if case let .thing(id) = $0 { id } else { nil } }, place) }
        for item in book.items.values.sorted(by: { $0.rank < $1.rank }) {
            switch item.role {
            case let .producer(shop):
                for family in shop.makes where book.chains[family] == nil { problem("\(item.id) makes unknown family \(family)") }
            case let .bundle(drops, _, leaves): check(drops + [leaves], "\(item.id)")
            case let .parcel(loot, count, _):
                check(loot, "\(item.id)")
                if loot.entries.isEmpty, loot.sure.count != count { problem("\(item.id) promises \(count) things and holds \(loot.sure.count)") }
            case .plain, .part, .keepsake: break
            }
            if item.name.count > 22 { problem("\(item.id) has a long name: \(item.name)") }
        }
        for chapter in book.chapters {
            check(chapter.parts.flatMap { $0.arrives + $0.brings } + chapter.reward.items, "chapter \(chapter.id)")
            for p in chapter.projects { check(p.needs + p.reward.items, "project \(p.id)") }
        }
        for (i, r) in book.balance.levelRewards.enumerated() { check(r.items, "level \(i + 2)") }
        for o in book.offers { check(o.reward.items, "offer \(o.id)") }
        check(book.post.flatMap(\.items), "post")
        check(book.boxes, "boxes")
        if let kitchen = book.kitchen { check([kitchen.bag] + (kitchen.vessels + kitchen.tastes).flatMap(\.self), "supper") }
        check(book.runGifts, "run gifts")
        if let kitchen = book.kitchen {
            check((kitchen.vessels + kitchen.tastes).flatMap(\.self), "the kitchen")
            if book.projects[kitchen.table] == nil { problem("supper needs unknown table \(kitchen.table)") }
        }
        check(book.balance.ribbons.compactMap { if case let .thing(id) = $0 { id } else { nil } }, "ribbons")
    }

    private mutating func checkBoard() {
        let size = book.balance.rows * book.balance.columns
        if book.start.count != size { problem("starting board has \(book.start.count) cells, needs \(size)") }
        for cell in book.start {
            switch cell {
            case let .item(id), let .wrapped(id), let .covered(id?): if !known(id) { problem("starting board uses unknown item \(id)") }
            default: break
            }
        }
        func count(_ fits: (StartCell) -> Bool) -> Int { book.start.count(where: fits) }
        notes.append("starting board: \(count { $0 == .empty }) free, \(count { if case .wrapped = $0 { true } else { false } }) wrapped, \(count { if case .covered = $0 { true } else { false } }) in boxes")
    }

    /// Walks the story in order and makes sure that every part can be played with the producers that are there by then.
    private mutating func checkStory() {
        var producers = Set(book.start.compactMap { if case let .item(id) = $0, book.items[id]?.isProducer == true { book[id].chain } else { nil } })
        var done: Set<ProjectID> = []
        for (c, chapter) in book.chapters.enumerated() {
            for (n, part) in chapter.parts.enumerated() {
                let place = "chapter \(chapter.id), part \(n + 1)", cast = Set(part.families)
                if n > 0, !cast.isSuperset(of: chapter.parts[n - 1].families) { problem("\(place) puts families away in the middle of a chapter") }
                producers.formUnion(part.arrives.compactMap { book.items[$0]?.chain })
                for family in part.families {
                    let comesOut = book.bundleOf[family].map { cast.contains(book[$0].chain) } ?? false
                    if !comesOut, !(book.makerOf[family].map(producers.contains) ?? false) { problem("\(place): nobody can make \(family) yet") }
                }
                let tools = Set(part.families.compactMap { book.makerOf[$0] })
                if cast.count > Self.mostFamilies { problem("\(place) has \(cast.count) families at once") }
                if tools.count > Self.mostProducers { problem("\(place) has \(tools.count) producers at once") }
                if book.tastes.count(where: { $0.chapters.contains(c) && !cast.isDisjoint(with: $0.chains) }) < min(2, c + 1) { problem("\(place): too few people wish for anything") }

                var left = part.projects, cost = 0.0
                while !left.isEmpty {
                    let open = left.filter { $0.after.allSatisfy(done.contains) }
                    guard !open.isEmpty else {
                        problem("\(place) gets stuck before \(left.map(\.id.rawValue))")
                        break
                    }
                    for p in open {
                        done.insert(p.id)
                        for need in p.needs {
                            guard let item = book.items[need] else { continue }
                            cost += item.cost
                            if !cast.contains(item.chain) { problem("project \(p.id) needs \(need), which nobody makes in \(place)") }
                            if book.isHeirloom(need) { problem("project \(p.id) needs \(need), the top of its family") }
                        }
                    }
                    left.removeAll { done.contains($0.id) }
                }
                let idle = cast.subtracting(part.projects.flatMap(\.needs).compactMap { book.items[$0]?.chain })
                notes.append("\(place): \(part.projects.count) projects, \(Int(cost)) things of level 1, \(tools.count) producers\(idle.isEmpty ? "" : ", only wishes use \(idle.sorted().map(\.rawValue).joined(separator: " and "))")")
            }
        }
    }

    private mutating func checkTastes() {
        for t in book.tastes {
            if t.lines.isEmpty { problem("\(t.person) has nothing to say") }
            for c in t.chains where book.chains[c] == nil { problem("\(t.person) likes unknown family \(c)") }
        }
        let liked = Set(book.tastes.flatMap(\.chains)), used = Set(book.chapters.flatMap(\.projects).flatMap(\.needs).compactMap { book.items[$0]?.chain })
        for family in book.goods where !liked.contains(family) && !used.contains(family) && !book.guests.contains(family) { problem("nobody ever needs \(family)") }
    }
}
