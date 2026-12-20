import CoreGraphics
import Foundation
import HearthCore
import HearthInk
import HearthLab
import HearthOuting
import SonechkoArt
import SonechkoContent

/// The bot spends many afternoons at the old wall: the first visit, the second and one for fun, with different habits.
func digAll(games: Int) {
    let book = OldWall.book
    let players: [(String, Digger.Habits)] = [
        ("careful", .careful), ("careless", .careless), ("hoarder, taps until the board is full", .hoarder),
        ("careful, with a lot of undo", Digger.Habits.careful.regretful), ("careless, with a lot of undo", Digger.Habits.careless.regretful), ("hoarder, with a lot of undo", Digger.Habits.hoarder.regretful),
    ]
    func middle(_ list: [Int], _ part: Double = 0.5) -> Int { list.isEmpty ? 0 : list.sorted()[min(list.count - 1, Int(Double(list.count) * part))] }
    for (name, habits) in players {
        nonisolated(unsafe) var slots = [[Digger.Report]](repeating: [], count: games)
        nonisolated(unsafe) var stuck: String?
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: games) { i in
            var digger = Digger(Outing(book: book), habits: habits, seed: UInt64(i) &* 7919 &+ 17), reports: [Digger.Report] = []
            for _ in book.visits.indices where reports.allSatisfy(\.finished) { reports.append(digger.visit(with: [.a, .b])) }
            lock.withLock {
                slots[i] = reports
                if !reports.allSatisfy(\.finished), stuck == nil { stuck = "game \(i) got stuck:\n" + digger.snapshot }
            }
        }
        print(name)
        if let stuck { print(stuck) }
        for v in book.visits.indices {
            let reports = slots.compactMap { $0.indices.contains(v) ? $0[v] : nil }, done = reports.filter(\.finished), actions = done.map(\.actions)
            func minutes(_ part: Double) -> String { String(format: "%.1f", Double(middle(actions, part)) / 25) }
            print("  visit \(v + 1): \(done.count) of \(games) finished, \(reports.count - done.count) stuck, \(minutes(0.5)) min at 25 actions a minute (\(minutes(0.1)) to \(minutes(0.9)))")
            print("    pit  actions  taps  merges  moves  first find  last find  last request  free cells (middle, lowest, lowest ever)  to the tray  put back")
            for p in book.visits[v].pits.indices {
                let pits = done.compactMap { $0.pits.indices.contains(p) ? $0.pits[p] : nil }
                func m(_ what: (Digger.Stretch) -> Int) -> Int { middle(pits.map(what)) }
                print(String(format: "    %d    %7d  %4d  %6d  %5d  %10d  %9d  %12d          %3d, %3d, %3d                         %7.2f   %7.2f", p + 1, m(\.actions), m(\.taps), m(\.merges), m(\.moves), m(\.firstFind), m(\.lastFind), m(\.lastRequest),
                             middle(pits.flatMap(\.free)), m { $0.free.min() ?? 0 }, pits.map { $0.free.min() ?? 0 }.min() ?? 0, Double(pits.map(\.inTray).reduce(0, +)) / Double(max(1, pits.count)), Double(pits.map(\.putBack).reduce(0, +)) / Double(max(1, pits.count))))
            }
        }
    }
}

/// Contact sheets for `studio art OUT WHAT`.
func wallSheet(_ what: String) -> [(String, CGSize, (CGContext) -> Void)] {
    if let chain = OldWall.book.chains[ChainID(what)] { return chain.items.map { sheetEntry(.item($0.rawValue)) } }
    if what == "earth" { return (0..<WallArt.earthVariants).map { sheetEntry(.wall(.earth($0 % 5 + 1, variant: $0, crumbs: $0 / 5 % 3, hole: $0 % 5 == 0 && $0 > 9))) } }
    let ids = (1...12).map { "find.\($0)" }, tins = (1...7).map { "tin.\($0)" }
    switch what {
    case "finds": return ids.map { sheetEntry(.wall(.find($0, .clean))) }
    case "dirty": return ids.map { sheetEntry(.wall(.find($0, .dirty))) }
    case "buried": return (ids + tins).map { sheetEntry(.wall(.find($0, .buried))) }
    case "broken": return ids.filter { Relic[$0]!.isBroken }.flatMap { id in [.clean, .shard(0), .shard(1), .shard(2), .mended(nil), .mended(0), .mended(20), .mended(30)].map { sheetEntry(.wall(.find(id, $0))) } }
    case "tins": return tins.map { sheetEntry(.wall(.find($0, .clean))) }
    case "places": return (0...6).map { sheetEntry(.wall(.place($0, Season.allCases[[1, 1, 2, 1, 3, 0, 1][$0]]))) }
    case "papers": return ([.invitation, .postcard(3, .summer), .postcard(5, .autumn), .postcard(6, .winter), .signpost(waiting: false), .signpost(waiting: true), .mark(.done), .mark(.now), .mark(.later), .clod(0), .clod(1), .clod(2), .worm] as [WallArt]).map { sheetEntry(.wall($0)) }
    case "keepsakes": return ids.map { sheetEntry(.wall(.keepsake($0, .mended(nil)))) }
    default: return []
    }
}

/// studio dig OUT VISIT MOVES [SEED]   the pit after so many moves of the careful bot, the way the app shows it
func digPicture(visit: Int, moves: Int, seed: UInt64, scale: CGFloat = 2) -> CGImage? {
    var state = Outing.State()
    state.postcards = Array(repeating: Postcard(guests: [.a, .b], day: .now), count: visit)
    state.kept = OldWall.book.visits.prefix(visit).flatMap(\.pits).flatMap(\.finds).filter { $0.gift == nil }.map { Keepsake($0.id) }
    var digger = Digger(Outing(book: OldWall.book, state: state), habits: .careful, seed: seed)
    digger.play(moves, with: [.a, .b])
    print(digger.snapshot)
    return pitPicture(digger.outing, scale: scale)
}

func pitPicture(_ outing: Outing, scale: CGFloat) -> CGImage? {
    let columns = outing.book.rules.columns, rows = outing.book.rules.rows, pit = Sprite.wall(.pit(columns: columns, rows: rows, .summer)), rim = (pit.canvas.width - CGFloat(columns) * 50) / 2
    return Raster.image(pit.canvas, scale: scale, grain: 0.6) { c in
        func put(_ sprite: Sprite, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, turned: Bool = false) {
            let k = width / sprite.canvas.width
            c.saveGState()
            c.translateBy(x: x, y: y)
            if turned { c.rotate(by: -.pi / 2) }
            c.scaleBy(x: k, y: k)
            c.translateBy(x: -sprite.canvas.width / 2, y: -sprite.canvas.height / 2)
            sprite.draw(in: c)
            c.restoreGState()
        }
        pit.draw(in: c)
        func middle(_ spot: Spot) -> CGPoint { CGPoint(x: rim + CGFloat(spot % columns) * 50 + 25, y: rim + CGFloat(spot / columns) * 50 + 25) }
        for find in outing.state.buried {
            let a = middle(find.cells.first!), b = middle(find.cells.last!)
            put(.wall(.find(find.id.rawValue, .buried)), (a.x + b.x) / 2, (a.y + b.y) / 2, CGFloat(Relic[find.id.rawValue]!.columns) * 50, turned: find.isOnItsSide)
        }
        for spot in outing.state.cells.indices where outing.state.cells[spot].earth > 0 {
            let p = middle(spot), earth = outing.state.cells[spot].earth, isAbove = outing.state.buried.contains { $0.cells.contains(spot) }
            put(.wall(.earth(earth, variant: (spot * 13 + 5) % WallArt.earthVariants, crumbs: outing.hasCrumbs(spot) ? (isAbove ? 2 : 1) : 0, hole: isAbove && earth == 1)), p.x, p.y - WallArt.earthRise * 50, 50 * WallArt.earthSize.width)
        }
        for spot in outing.state.cells.indices {
            guard let item = outing.item(at: spot) else { continue }
            let p = middle(spot)
            // Like on the board: a source stands on its mat, which lies on the floor.
            if item.isProducer { put(.mat(item.id.rawValue, ready: true), p.x, p.y + 14.5, 50) } else { put(.ornament(.shadow), p.x, p.y + 18, 39) }
            put(.item(item.id.rawValue), p.x, p.y, 50 * (item.isProducer ? 0.86 : 0.88))
        }
    }
}

/// studio outing OUT STEP SEASON [SEED]   about what an iPhone shows: the place, the two who came along, the caretaker and the pit
func outingPicture(step: Int, season: Season, seed: UInt64, scale: CGFloat = 2) -> CGImage? {
    let size = CGSize(width: 402, height: 874), line: CGFloat = 340
    var digger = Digger(Outing(book: OldWall.book), habits: .careful, seed: seed)
    digger.play(Int(seed) * 7, with: [.a, .b])
    let pit = pitPicture(digger.outing, scale: scale * 1.07)
    return Raster.image(size, scale: scale) { c in
        func put(_ sprite: Sprite, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            c.saveGState()
            c.translateBy(x: x, y: y)
            c.scaleBy(x: k, y: k)
            sprite.draw(in: c)
            c.restoreGState()
        }
        put(.wall(.place(step, season)), 0, line - Place.wallGround, 1)
        let guests: [(PersonLook, CGFloat, CGFloat)] = [(PersonLook(skin: 3, hair: 8, hairColor: 5, outfit: 1, color: 6), 201, 0.66), (PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1), 66, 0.78), (PersonLook(skin: 2, hair: 0, hairColor: 0, outfit: 0, color: 2), 336, 0.78)]
        for (look, x, k) in guests { put(.ornament(.shadow), x - 40 * k, line - 18 * k, 0.8 * k); put(.person(look, .idle, 2), x - 75 * k, line - 180 * k - (k < 0.7 ? 8 : 0), k) }
        if let pit {
            let w = CGFloat(pit.width) / scale, h = CGFloat(pit.height) / scale
            c.saveGState()
            c.translateBy(x: 201 - w / 2, y: line - 14 + h)
            c.scaleBy(x: 1, y: -1)
            c.draw(pit, in: CGRect(x: 0, y: 0, width: w, height: h))
            c.restoreGState()
        }
    }
}

/// studio wallart OUT WHAT NUMBER WIDTH   one picture of a sheet, as big as needed
func wallPicture(_ what: String, _ number: Int, width: CGFloat) -> CGImage? {
    let list = wallSheet(what)
    guard list.indices.contains(number) else { return nil }
    let (_, size, draw) = list[number], k = width / size.width
    return Raster.image(CGSize(width: width, height: size.height * k), scale: 1, unit: k) { draw($0) }
}
