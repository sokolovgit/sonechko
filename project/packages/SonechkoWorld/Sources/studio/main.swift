import AVFoundation
import CoreGraphics
import Foundation
import HearthCore
import HearthLab
import SonechkoArt
import SonechkoContent
import SonechkoScore

setvbuf(stdout, nil, _IOLBF, 0)
let arguments = Array(CommandLine.arguments.dropFirst())

switch arguments.first {
case "check": exit(check())
case "sim": simulate(games: arguments.dropFirst().first.flatMap { Int($0) } ?? 12)
case "chains": listChains()
case "art":
    // studio art OUT.png WHAT...   where WHAT is a chain id, or cat. Every chain gets a row of its own. A number is the size of a cell.
    var list: [(String, CGSize, (CGContext) -> Void)] = [], cell: CGFloat = 190
    let columns = arguments.compactMap { World.book.chains[ChainID($0)]?.items.count }.max().map { max(8, $0) } ?? 8
    let makers = World.book.chainOrder.filter(World.book.families.contains)
    for what in arguments.dropFirst(2) {
        if let size = Double(what) { cell = size }
        if let chain = World.book.chains[ChainID(what)] {
            while !list.count.isMultiple(of: columns) { list.append(("", CGSize(width: 1, height: 1), { _ in })) }
            list += chain.items.map { sheetEntry(.item($0.rawValue)) }
        }
        if what == "people" {
            let robin = PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1), sam = PersonLook(skin: 3, hair: 0, hairColor: 0, outfit: 0, color: 2)
            for (i, act) in PersonAct.allCases.enumerated() { for f in [1, 3] { list.append(sheetEntry(.person(i.isMultiple(of: 2) ? robin : sam, act, f))) } }
            list += [PersonLook(build: .elder, skin: 1, hair: 3, hairColor: 5, outfit: 3, color: 4, glasses: true), PersonLook(build: .child, skin: 2, hair: 5, hairColor: 3, outfit: 2, color: 5)].map { sheetEntry(.person($0, .idle, 2)) }
        }
        if what == "baby" { for act in [PersonAct.idle, .walk, .cheer, .sleep] { for f in [1, 3] { list.append(sheetEntry(.person(PersonLook(build: .baby, skin: 2, hairColor: 2, color: 2), act, f))) } } }
        if what == "looks" { for i in 0..<10 { list.append(sheetEntry(.portrait(PersonLook(skin: i % 6, hair: i, hairColor: (i * 2 + 1) % 9, outfit: i % 6, color: i % 8, glasses: i % 4 == 3), Mood.allCases[i % 8], blink: false))) } }
        if what == "board" { list += [.cover(0), .cover(1), .cover(2), .cover(3), .tissue, .bubble, .doily, .ladybug(open: 0, 0), .ladybug(open: 10, 2)].map(sheetEntry) }
        if what.hasPrefix("room") { let r = Int(what.dropFirst(4)) ?? 0; for f in Furnishing.all where f.room == r { list += (0..<3).map { sheetEntry(.furniture(f.project, style: $0, 0)) } } }
        if what == "icons" { list += Icon.allCases.map { sheetEntry(.icon($0)) } + ([.shadow, .spark, .petal, .ring, .selection, .tick, .sleep, .dial(7), .dial(20), .sunBadge, .growBadge, .stitches(filled: 1, of: 3), .stitches(filled: 7, of: 10), .halo, .postbox(mail: true), .postbox(mail: false)] as [Ornament]).map { sheetEntry(.ornament($0)) } }
        if what == "mats" { for id in makers { list += (4...11).map { sheetEntry(.mat("\(id).\($0)", ready: true)) } } }
        if what == "resting" { for id in makers { list += (4...11).map { sheetEntry(.resting("\(id).\($0)")) } } }
        if what == "tray" { list.append(sheetEntry(.ornament(.tray(columns: 7, rows: 9)))) }
        if what == "cat" { for act in CatAct.allCases { list += stride(from: 0, to: act.frames, by: max(1, act.frames / 4)).prefix(4).map { sheetEntry(.cat(CatLook(), act, $0)) } } }
    }
    writeSheet(list, cell: cell, columns: columns, to: arguments[1])
case "board": save(randomBoard(arguments.dropFirst(2).first.flatMap { UInt64($0) } ?? 1), to: arguments[1])
case "home":
    // studio home OUT.png ROOM [done] [style]   a furnished room with people, or `all` for the whole house
    let what = arguments.dropFirst(2).first ?? "0", done = arguments.dropFirst(3).first.flatMap { Int($0) } ?? 9, style = arguments.dropFirst(4).first.flatMap { Int($0) } ?? 0
    writeHome(what, done: done, style: style, to: arguments[1])
case "speed":
    // How long drawing takes on one core, at iPhone sizes.
    func time(_ name: String, _ list: [(Sprite, CGFloat)]) {
        let start = Date()
        for (s, w) in list { _ = s.image(width: w, scale: 3) }
        let ms = Date().timeIntervalSince(start) * 1000
        print("\(name): \(list.count) in \(Int(ms)) ms, \(String(format: "%.1f", ms / Double(list.count))) ms each")
    }
    time("items", World.book.items.keys.map { (.item($0.rawValue), 50) })
    time("cat frames", (0..<10).map { (.cat(CatLook(), .walk, $0), 70) })
    time("person frames", (0..<10).map { (.person(PersonLook(), .walk, $0), 111) })
    time("furniture", Furnishing.all.map { (.furniture($0.project, style: 0, 0), $0.size.width) })
    time("rooms", (0..<4).map { (.room($0, wall: 0, floor: 0, .winter, .day), 400) })
    time("outside", [(.outdoors(.winter, .day, garden: true), 700), (.house(stage: 4, .winter), 490)])
case "icon":
    // studio icon OUT.png
    let sprite = Sprite.ornament(.appIcon)
    if let image = sprite.image(width: 1024, scale: 1), let c = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) {
        c.draw(image, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: arguments[1]) as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(out, c.makeImage()!, nil)
        CGImageDestinationFinalize(out)
    }
case "sounds":
    let all = Effects.render()
    for (name, samples) in all {
        let peak = samples.map(abs).max() ?? 0, rms = sqrt(samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count))
        print("\(name)  \(String(format: "%.2f s  peak %.2f  level %.3f", Double(samples.count) / 44100, peak, rms))")
    }
    print("\(all.count) sounds, \(Set(all.map(\.0)).count) names")
case "music":
    // studio music FOLDER   writes every piece as .m4a
    for name in Music.names {
        let mix = Music.render(name), url = URL(fileURLWithPath: arguments[1]).appending(path: "\(name).m4a")
        try? FileManager.default.removeItem(at: url)
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 112_000]
        let file = try AVAudioFile(forWriting: url, settings: settings)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(mix.left.count))!
        buffer.frameLength = buffer.frameCapacity
        for i in mix.left.indices { buffer.floatChannelData![0][i] = mix.left[i]; buffer.floatChannelData![1][i] = mix.right[i] }
        try file.write(from: buffer)
        let rms = sqrt(mix.left.reduce(0) { $0 + $1 * $1 } / Float(mix.left.count))
        print("\(name): \(mix.left.count / 44100) s, average level \(String(format: "%.3f", rms))")
    }
case "diary": readDiary(Array(arguments.dropFirst()))
case "replay": replay(arguments[1], at: arguments[2], to: arguments[3])
case "trace":
    var player = Player(book: World.book, seed: 17)
    player.trace = true
    _ = player.playThrough()
default:
    print("""
    studio: tools for making Sonechko
      check           find mistakes in the content
      sim [games]     a bot plays the whole game; prints pacing
      chains          every chain with costs
      art OUT WHAT    contact sheet: chain ids, cat, people, baby, looks, icons, board, mats, resting, room0 to room4; 48 for phone size
      board OUT [N]   a full random board; another N, another board
      home OUT ROOM   a furnished room, or all, or stage0 to stage4
      music FOLDER    render the music
      icon OUT        the app icon
      sounds          length and loudness of every sound effect
      speed           how long drawing takes
      trace           one bot game, move by move
      diary FILES     what happened in recorded sessions; takes files or folders
      replay FILE MINUTES:SECONDS OUT   the board as it was at that moment
    """)
}

func check() -> Int32 {
    let result = ContentCheck(World.book)
    result.notes.forEach { print("  \($0)") }
    result.problems.forEach { print("✘ \($0)") }
    print(result.problems.isEmpty ? "✔ content is fine" : "\(result.problems.count) problems")
    return result.problems.isEmpty ? 0 : 1
}

func listChains() {
    for id in World.book.chainOrder {
        let chain = World.book.chains[id]!
        func list(_ ids: ArraySlice<ItemID>) -> String { ids.map { "\(World.book[$0].name) (\(Int(World.book[$0].cost.rounded())))" }.joined(separator: " → ") }
        print("\(id): " + list(chain.inPlay) + (chain.top < chain.items.count ? " | not in play yet: " + list(chain.items.dropFirst(chain.top)) : ""))
    }
}

func simulate(games: Int) {
    let book = World.book
    nonisolated(unsafe) var slots = [Player.Report](repeating: .init(), count: games)
    let lock = NSLock()
    nonisolated(unsafe) var stuck: String?
    DispatchQueue.concurrentPerform(iterations: games) { i in
        var player = Player(book: book, seed: UInt64(i) &* 7919 &+ 17)
        let report = player.playThrough()
        lock.withLock {
            slots[i] = report
            if !report.finished, stuck == nil { stuck = "game \(i) never finished:\n" + player.snapshot }
        }
    }
    let reports = slots
    if let stuck { print(stuck) }
    func median<T: Comparable>(_ a: [T]) -> T? { a.isEmpty ? nil : a.sorted()[a.count / 2] }
    print("\(games) games, \(reports.filter(\.finished).count) finished")
    for c in World.book.chapters.indices {
        let days = reports.compactMap { $0.chapterDays.indices.contains(c) ? $0.chapterDays[c] : nil }
        let hours = reports.compactMap { $0.chapterMinutes.indices.contains(c) ? $0.chapterMinutes[c] / 60 : nil }
        let levels = reports.compactMap { $0.chapterLevels.indices.contains(c) ? $0.chapterLevels[c] : nil }
        guard let d = median(days), let h = median(hours), let l = median(levels) else { print("  chapter \(c + 1): not reached"); continue }
        print(String(format: "  chapter %d done on day %2d (%d–%d), after %4.1f h of play, level %d", c + 1, d, days.min()!, days.max()!, h, l))
    }
    let free = reports.flatMap(\.freeCells)
    let histogram = [0...2, 3...6, 7...12, 13...20, 21...63].map { r in "\(r.lowerBound)-\(r.upperBound): \(free.filter(r.contains).count * 100 / max(1, free.count))%" }
    print("  free cells while playing: median \(median(free) ?? 0) | " + histogram.joined(separator: "  "))
    let sessions = reports.flatMap(\.sessionLengths)
    print(String(format: "  sessions: median %.1f min, longest %.0f | ends: ", median(sessions) ?? 0, sessions.max() ?? 0) + Dictionary(reports.flatMap { $0.endings.map { ($0.key, $0.value) } }, uniquingKeysWith: +).sorted { $0.value > $1.value }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
    print("  best run \(median(reports.map(\.bestRun)) ?? 0), lucky minutes \(median(reports.map(\.luckyMinutes)) ?? 0), sold \(median(reports.map(\.sold)) ?? 0), longest wait for a project \(Int((median(reports.map(\.longestProjectGap)) ?? 0) / 60)) min of play")
    let r = reports[0]
    print("  first day: " + r.firstSession.prefix(14).joined(separator: " · "))
    print("  day by day (game 1): " + r.days.enumerated().filter { $0.offset % 3 == 0 }.map { "d\($0.offset + 1) ch\($0.element.chapter + 1) L\($0.element.level) p\($0.element.projects) w\($0.element.wishes) ¢\($0.element.coins) ◆\($0.element.gems)" }.joined(separator: " | "))
    print("  best producers at the end (game 1): " + r.producerTiers.sorted { $0.key < $1.key }.map { "\($0.key).\($0.value)" }.joined(separator: " "))
}
