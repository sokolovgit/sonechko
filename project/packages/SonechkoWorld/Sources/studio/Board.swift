import CoreGraphics
import Foundation
import HearthCore
import HearthDiary
import HearthInk
import HearthLab
import ImageIO
import SonechkoArt
import SonechkoContent
import UniformTypeIdentifiers

/// Draws a board the way the app does, 50 points to a cell.
func boardPicture(_ engine: Engine, at now: Date, scale: CGFloat = 2) -> CGImage? {
    let columns = engine.book.balance.columns, rows = engine.book.balance.rows
    let tray = Sprite.ornament(.tray(columns: columns, rows: rows)), wanted = engine.wanted
    return Raster.image(tray.canvas, scale: scale) { c in
        func put(_ sprite: Sprite, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, alpha: CGFloat = 1) {
            let k = width / sprite.canvas.width
            c.saveGState()
            c.setAlpha(alpha)
            c.translateBy(x: x - width / 2, y: y - sprite.canvas.height * k / 2)
            c.scaleBy(x: k, y: k)
            c.beginTransparencyLayer(auxiliaryInfo: nil)
            sprite.draw(in: c)
            c.endTransparencyLayer()
            c.restoreGState()
        }
        tray.draw(in: c)
        for (spot, cell) in engine.state.cells.enumerated() {
            let x = 33 + CGFloat(spot % columns) * 50, y = 32 + CGFloat(spot / columns) * 49.8
            if cell.cover == .shut { put(.extra(.box((spot * 13 + spot / columns * 7) % 20, chapter: engine.chapterOpening(spot))), x, y, 50); continue }
            if !cell.shows { put(.cover((spot * 13 + spot / columns * 7) % 20), x, y, 50); continue }
            guard let piece = cell.piece else { continue }
            let item = engine.book[piece.item], wrapped = cell.cover == .wrapped
            if item.isProducer { put(.mat(item.id.rawValue, ready: true), x, y + 14.5, 50) } else if item.isParcel { put(.doily, x, y, 49) } else { put(.ornament(.shadow), x, y + 18, 39) }
            put(.item(item.id.rawValue), x, y, 50 * (item.isProducer ? 0.86 : 0.88) * (wrapped ? 0.8 : piece.isBubble ? 0.76 : 1))
            if wrapped { put(.tissue, x, y, 49) }
            if piece.isBubble { put(.bubble, x, y, 50) }
            if item.isProducer { put(.ornament(.buttons(piece.fed)), x, y + 14.5, 50); put(.ornament(.sunBadge), x + 18, y + 18, 14) }
            if wanted.contains(item.id), cell.cover == .open, !piece.isBubble { put(.ornament(.tick), x - 16, y - 16, 16) }
        }
    }
}

/// A full board of seven random families with everything that can lie on it, for judging the art.
func randomBoard(_ seed: UInt64) -> CGImage? {
    let book = World.book
    var dice = SeededRandom(seed: seed), state = Engine(book: book, seed: seed, now: Date(timeIntervalSince1970: 0)).state, pieces: [(ItemID, CellState.Cover)] = []
    /// Lower levels lie around more often.
    func pick(_ chain: ChainID, _ tiers: ClosedRange<Int>) -> ItemID {
        book.chains[chain]!.item(min(Int.random(in: tiers, using: &dice), Int.random(in: tiers, using: &dice)))
    }
    let makers = book.chainOrder.filter { book[book.chains[$0]!.items.last!].isProducer }
    for chain in book.goods.shuffled(using: &dice).prefix(7) { for _ in 0..<4 { pieces.append((pick(chain, 1...12), .open)) } }
    for chain in makers.shuffled(using: &dice).prefix(5) { pieces += [(pick(chain, 4...11), .open), (pick(chain, 1...3), .open)] }
    for chain in ["parcel", "parcel", "bag", "box", "pattern", "cut", "cut"] as [ChainID] { pieces.append((pick(chain, 1...4), .open)) }
    for _ in 0..<6 { pieces.append((pick(book.goods.randomElement(using: &dice)!, 1...6), .wrapped)) }
    for _ in 0..<6 { pieces.append(("cloth.1", .covered)) }
    for (i, spot) in state.cells.indices.shuffled(using: &dice).enumerated() {
        guard i < pieces.count else { state.cells[spot] = CellState(cover: .open); continue }
        var piece = Piece(id: i, item: pieces[i].0, charges: 1)
        piece.fed = Int.random(in: 0...5, using: &dice)
        state.cells[spot] = CellState(cover: pieces[i].1, piece: piece)
    }
    return boardPicture(Engine(book: book, state: state), at: Date(timeIntervalSince1970: 0))
}

func save(_ image: CGImage?, to path: String) {
    guard let image, let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(out, image, nil)
    CGImageDestinationFinalize(out)
    print(path)
}

// MARK: The play diary

/// Every screen and sheet that can be opened, so the report can say what was never found.
private let features = ["legend", "wish", "project", "album", "shop", "market", "hugs", "decor", "energy", "settings", "family", "daily", "cupboard"]

/// Reads sessions from files or folders.
private func sessions(_ paths: [String]) -> [Session] {
    let urls = paths.flatMap { path -> [URL] in
        let url = URL(fileURLWithPath: path)
        guard (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { return [url] }
        return (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
    }
    return urls.filter { $0.pathExtension == "jsonl" }.compactMap { url in
        do { return try Session(data: Data(contentsOf: url)) } catch { print("✘ \(url.lastPathComponent): \(error)"); return nil }
    }
}

/// studio diary FILE_OR_FOLDER...
func readDiary(_ paths: [String]) {
    let all = sessions(paths)
    if let zone = all.first.flatMap({ TimeZone(identifier: $0.opening.timeZone) }) { NSTimeZone.default = zone }
    DiaryReport(all, book: World.book, features: features).lines.forEach { print($0) }
}

/// studio replay FILE MINUTES:SECONDS OUT.png
func replay(_ path: String, at moment: String, to out: String) {
    guard let session = sessions([path]).first else { return }
    if let zone = TimeZone(identifier: session.opening.timeZone) { NSTimeZone.default = zone }
    let parts = moment.split(separator: ":").compactMap { Double($0) }, seconds = parts.reduce(0) { $0 * 60 + $1 }
    let stop = session.opening.time.addingTimeInterval(seconds), engine = session.replay(World.book, until: stop)
    print("level \(engine.state.level), sunshine \(engine.state.energy), coins \(engine.state.coins), \(engine.state.placed.count) projects, \(engine.freeSpots.count) free cells")
    save(boardPicture(engine, at: stop), to: out)
}
