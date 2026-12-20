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
            if cell.cover == .covered { put(.cover((spot * 13 + spot / columns * 7) % 20), x, y, 50); continue }
            guard let piece = cell.piece else { continue }
            let item = engine.book[piece.item], wrapped = cell.cover == .wrapped, resting = item.isProducer && piece.isWaiting(at: now)
            if item.isProducer { put(.mat(item.id.rawValue, ready: !resting), x, y, 49) } else if item.isTreat { put(.doily, x, y, 49) }
            if !item.isProducer { put(.ornament(.shadow), x, y + 18, 39) }
            put(.item(item.id.rawValue), x, y, 50 * (item.isProducer ? 0.94 : 0.88) * (wrapped ? 0.8 : piece.isBubble ? 0.76 : 1), alpha: wrapped ? 0.82 : resting ? 0.6 : 1)
            if wrapped { put(.tissue, x, y, 49) }
            if piece.isBubble { put(.bubble, x, y, 50) }
            if item.isProducer, !resting { put(.ornament(.sunBadge), x + 16.5, y + 15, 17) }
            if wanted.contains(item.id), cell.cover == .open, !piece.isBubble { put(.ornament(.tick), x - 16, y - 16, 16) }
        }
    }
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
