#if targetEnvironment(simulator)
import Foundation
import HearthCore
import HearthOuting
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Commands for the old wall, all of them after the word `wall`.
extension Remote {
    static func wall(_ words: [String], _ store: GameStore) async {
        func word(_ i: Int) -> String { words.count > i ? words[i] : "" }
        func spot(_ i: Int) -> Spot { Int(word(i)) ?? 0 }
        let day = store.wall, pit = day.pit
        switch word(0) {
        case "open": // as if the card had been read
            store.outings.hasReadWallInvitation = true
            store.goToWall()
        case "visit": // visit 1: at home, with everything from the visits before
            let n = Int(word(1)) ?? 0
            var state = Outing.State()
            state.postcards = (0..<n).map { _ in Postcard(guests: [.a, .b], day: store.now) }
            state.kept = OldWall.book.visits.prefix(min(2, n)).flatMap(\.pits).flatMap(\.finds).map { keepsake($0.id) }
            store.outings.wall = state
        case "out": day.setOut(with: words.count > 2 ? [PersonID(word(1)), PersonID(word(2))] : [.a, .b])
        case "next": day.finishTalk()
        case "auto": await autoplay(store, Int(word(1)) ?? 10)
        case "play": // everything up to the goodbye
            for _ in 0..<900 {
                func press(_ words: String..., then seconds: Double) async {
                    store.remoteControl?(words)
                    try? await Task.sleep(for: .seconds(seconds))
                }
                switch store.wall.step {
                case .dig: await autoplay(store, 1)
                case .talk:
                    store.wall.finishTalk()
                    try? await Task.sleep(for: .seconds(0.8))
                case let .find(id):
                    await press("rub", "all", then: 0.8)
                    if OldWall.book.finds[id]?.isBroken == true {
                        await press("mend", then: 0.6)
                        await press("seam", "\(Int.random(in: 0..<32))", then: 1.2)
                    }
                    await press("done", then: 1.2)
                case .goodbye, .choose: return
                }
            }
        case "tap", "press":
            pit.press(at: pit.point(spot(1)))
            try? await Task.sleep(for: .seconds(0.05))
            pit.release()
        case "hold": // hold 12, or hold 12 13 to hover over the second one; until "wall release"
            pit.press(at: pit.point(spot(1)))
            if words.count > 2 { await glide(pit.point(spot(1)), pit.point(spot(2))) { pit.drag(to: $0) } }
        case "release": pit.release()
        case "drag":
            pit.press(at: pit.point(spot(1)))
            await glide(pit.point(spot(1)), pit.point(spot(2))) { pit.drag(to: $0) }
            pit.release()
        case "touch": day.touched(CGPoint(x: Double(word(1)) ?? 0, y: pit.size.height - (Double(word(2)) ?? 0)))
        case "give": if let request = day.outing.requests.first(where: day.isReady) { day.touch(request) }
        case "undo": day.send(.undo)
        case "pairs": pit.hintAtPair(glowing: true)
        case "find": // find 3, find tin.2: it has just come out
            change(store) { state in
                let id = ItemID(word(1).contains(".") ? word(1) : "find.\(word(1))")
                state.buried.removeAll { $0.id == id }
                state.bag = state.bag.filter { $0.isClean && $0.id != id } + [Keepsake(id)]
            }
        case "nearly": // one merge, and the first find comes out: find something to merge beside it
            change(store) { state in
                guard let find = state.buried.first, let last = find.cells.last else { return }
                for spot in state.cells.indices where find.cells.contains(spot) || spot / 7 > last / 7 { state.cells[spot].earth = find.cells.contains(spot) && spot == last ? 1 : 0 }
                for (i, side) in [last + 7, last + 8].enumerated() { state.cells[side].piece = Piece(id: 900 + i, item: "sherd.1") }
            }
        case "put": // put 30 sherd.1 31 sherd.1
            change(store) { state in for i in stride(from: 1, to: words.count - 1, by: 2) { state.cells[spot(i)].piece = Piece(id: 800 + i, item: ItemID(words[i + 1])) } }
        case "end": // the last pit of this visit is done, and everything in it has been cleaned
            change(store) { state in
                let visit = OldWall.book.visits[min(state.postcards.count, 2)]
                state.pit = visit.pits.count - 1
                state.bag = visit.pits.flatMap { $0.finds.prefix($0.hides) }.map { keepsake($0.id) }
                (state.buried, state.requests) = ([], [])
                for i in state.cells.indices { state.cells[i].earth = 0 }
            }
        case "tray": change(store) { state in state.tray = [Piece(id: 950, item: "tool.3"), Piece(id: 951, item: "sherd.2")] }
        default: store.remoteControl?(words) // rub, mend, seam, done, and whatever button the screen has
        }
    }

    private static func keepsake(_ id: ItemID) -> Keepsake {
        var keepsake = Keepsake(id)
        keepsake.isClean = true
        if let n = Int(id.rawValue.split(separator: ".").last ?? ""), OldWall.book.finds[id]?.isBroken == true { keepsake.seam = n == 3 ? .gold : n == 5 ? .white : .paint(n * 2) }
        return keepsake
    }

    /// Anything can be changed, as if the app had been closed and opened again.
    private static func change(_ store: GameStore, _ edit: (inout Outing.State) -> Void) {
        if !store.wall.outing.isUnderway { store.wall.setOut(with: [.a, .b]) }
        var state = store.outings.wall
        edit(&state)
        store.outings.wall = state
    }

    private static func glide(_ a: CGPoint, _ b: CGPoint, _ move: (CGPoint) -> Void) async {
        for i in 1...14 {
            let t = CGFloat(i) / 14
            move(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - 26 - a.y) * t))
            try? await Task.sleep(for: .seconds(0.016))
        }
    }

    /// Plays like the careful bot of `studio wall`: gives what's ready, carries a merge to where it loosens the most earth, and takes more where something is missing.
    private static func autoplay(_ store: GameStore, _ steps: Int) async {
        for _ in 0..<steps {
            let day = store.wall, outing = day.outing
            guard day.step == .dig else { return }
            if let request = outing.requests.first(where: day.isReady) {
                day.touch(request)
            } else if !outing.state.tray.isEmpty, outing.freeSpots.count > 2 {
                day.send(.takeFromTray(0))
            } else if let pair = outing.pairs.first {
                let level = outing.item(at: pair.from)!.tier + 1
                func gain(_ spot: Spot) -> Double { outing.earth(reachedFrom: spot, level: level).reduce(0) { $0 + (outing.hasCrumbs($1) ? 1.6 : 1) } }
                let (from, to) = gain(pair.from) > gain(pair.to) ? (pair.to, pair.from) : (pair.from, pair.to)
                if let best = outing.freeSpots.max(by: { gain($0) < gain($1) }), gain(best) > gain(to) + 0.7 {
                    day.send(.move(from: to, to: best))
                    try? await Task.sleep(for: .seconds(0.16))
                    day.send(.merge(from: from, to: best))
                } else {
                    day.send(.merge(from: from, to: to))
                }
            } else if !outing.freeSpots.isEmpty {
                let missing = outing.requests.flatMap { zip($0.needs, outing.readiness($0.needs)).filter { !$0.1 }.map { outing.book[$0.0].chain } }
                if let source = (missing.randomElement() ?? ["tool", "sherd"].randomElement()).flatMap(outing.source) { day.send(.tap(source)) }
            } else if let spot = outing.state.cells.indices.filter(outing.isLoose).min(by: { outing.item(at: $0)!.tier < outing.item(at: $1)!.tier }) {
                day.send(.putBack(spot))
            }
            try? await Task.sleep(for: .seconds(0.34))
        }
    }

    static func wallReport(_ store: GameStore) -> [String: Any] {
        let day = store.wall, state = day.outing.state
        return [
            "step": "\(day.step)", "company": day.company.report, "pit": state.pit, "visit": state.postcards.count, "guests": state.guests.map(\.rawValue), "kept": state.kept.map(\.id.rawValue), "bag": state.bag.map { "\($0.id)\($0.isClean ? "" : " dirty")" },
            "buried": state.buried.map { "\($0.id) \($0.cells)" }, "asked": day.outing.requests.map { "\($0.id): \($0.needs.map(\.rawValue).joined(separator: " "))" }, "tray": state.tray.map(\.item.rawValue),
            "board": state.cells.isEmpty ? [] : stride(from: 0, to: 42, by: 7).map { row in (row..<row + 7).map { i in state.cells[i].earth > 0 ? "\(state.cells[i].earth)\(day.outing.hasCrumbs(i) ? "*" : "")" : state.cells[i].piece?.item.rawValue ?? "." }.joined(separator: " ") },
        ]
    }
}
#endif
