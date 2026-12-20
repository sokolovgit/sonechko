import AVFoundation
import CoreGraphics
import Foundation
import HearthCore
import HearthLab
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SonechkoScore

setvbuf(stdout, nil, _IOLBF, 0)
let arguments = Array(CommandLine.arguments.dropFirst())
func number(_ i: Int, _ usual: Int) -> Int { arguments.indices.contains(i) ? Int(arguments[i]) ?? usual : usual }

switch arguments.first {
case "check": exit(check())
case "sim": simulate(games: arguments.dropFirst().first.flatMap { Int($0) } ?? 12, words: Array(arguments.dropFirst(2)))
case "wall": digAll(games: arguments.dropFirst().first.flatMap { Int($0) } ?? 400)
case "dig": save(digPicture(visit: number(2, 1) - 1, moves: number(3, 0), seed: UInt64(number(4, 1))), to: arguments[1])
case "outing": save(outingPicture(step: number(2, 0), season: Season.allCases[number(3, 1)], seed: UInt64(number(4, 2))), to: arguments[1])
case "wallart": save(wallPicture(arguments[2], number(3, 0), width: CGFloat(number(4, 600))), to: arguments[1])
case "chains": listChains()
case "art":
    // studio art OUT.png WHAT...   where WHAT is a chain id, or cat
    var list: [(String, CGSize, (CGContext) -> Void)] = []
    for what in arguments.dropFirst(2) {
        list += wallSheet(what)
        if let chain = World.book.chains[ChainID(what)] { list += chain.items.map { sheetEntry(.item($0.rawValue)) } }
        if what == "people" {
            let robin = PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1), sam = PersonLook(skin: 3, hair: 0, hairColor: 0, outfit: 0, color: 2)
            for (i, act) in PersonAct.allCases.enumerated() { for f in [1, 3] { list.append(sheetEntry(.person(i.isMultiple(of: 2) ? robin : sam, act, f))) } }
            list += [PersonLook(build: .elder, skin: 1, hair: 3, hairColor: 5, outfit: 3, color: 4, glasses: true), PersonLook(build: .child, skin: 2, hair: 5, hairColor: 3, outfit: 2, color: 5)].map { sheetEntry(.person($0, .idle, 2)) }
        }
        if what == "baby" { for act in [PersonAct.idle, .walk, .cheer, .sleep] { for f in [1, 3] { list.append(sheetEntry(.person(PersonLook(build: .baby, skin: 2, hairColor: 2, color: 2), act, f))) } } }
        if what == "looks" { for i in 0..<10 { list.append(sheetEntry(.portrait(PersonLook(skin: i % 6, hair: i, hairColor: (i * 2 + 1) % 9, outfit: i % 6, color: i % 8, glasses: i % 4 == 3), Mood.allCases[i % 8], blink: false))) } }
        if what == "board" { list += [.cover(0), .cover(1), .cover(2), .cover(3), .tissue, .mat(ready: true), .mat(ready: false), .bubble, .ladybug(open: 0, 0), .ladybug(open: 10, 2)].map(sheetEntry) }
        if what.hasPrefix("room") { let r = Int(what.dropFirst(4)) ?? 0; for f in Furnishing.all where f.room == r { list += (0..<max(3, f.shapes)).map { i in var look = f.offers[i % 3]; look.shape = i % f.shapes; return sheetEntry(.furniture(f.project, look, 0)) } } }
        if what == "icons" { list += Icon.allCases.map { sheetEntry(.icon($0)) } + ([.shadow, .spark, .petal, .ring, .selection, .tick, .sleep, .dial(7), .dial(20), .sunBadge, .growBadge, .halo, .postbox(mail: true), .postbox(mail: false)] as [Ornament]).map { sheetEntry(.ornament($0)) } }
        if what == "extras" {
            let warm: [Extra] = [0, 1, 8, 16, 24].map { .warmth($0) }, boxes: [Extra] = (1...5).flatMap { [.box(4, chapter: $0), .box(5, chapter: $0)] }
            list += (warm + [.lamplight, .pieces(0), .pieces(1), .pieces(5), .pieces(7), .boxFront, .doubleBadge, .freeBadge, .paws, .movingBox(0), .movingBox(1), .movingBox(2)] + boxes).map { sheetEntry(.extra($0)) }
        }
        if what == "patterns" { list += Cloth.Pattern.allCases.enumerated().flatMap { i, p in [Cloth(p, 8 + i % 8, 0), Cloth(p, (i * 3) % 8, 16 + i % 8)].map { sheetEntry(.swatch($0)) } } }
        if what == "tray" { list.append(sheetEntry(.ornament(.tray(columns: 7, rows: 9)))) }
        if what == "cat" { for act in CatAct.allCases { list += stride(from: 0, to: act.frames, by: max(1, act.frames / 4)).prefix(4).map { sheetEntry(.cat(CatLook(), act, $0)) } } }
    }
    writeSheet(list, cell: 190, columns: 8, to: arguments[1])
case "home":
    // studio home OUT.png ROOM [done] [style] [things]   a furnished room with people, or `all` for the whole house. `things` fills every place
    let what = arguments.dropFirst(2).first ?? "0", done = arguments.dropFirst(3).first.flatMap { Int($0) } ?? 9, style = arguments.dropFirst(4).first.flatMap { Int($0) } ?? 0
    writeHome(what, done: done, style: style, withThings: arguments.contains("things"), to: arguments[1])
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
    time("furniture", Furnishing.all.map { (.furniture($0.project, $0.offers[0], 0), $0.size.width) })
    time("rooms", (0..<4).map { (.room($0, .first(in: $0), .first, .winter, .day), 400) })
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
case "figure": figure(Array(arguments.dropFirst()))
case "play":
    // studio play CHAPTER PART OUT.json [SEED]   a game as the bot would have it at the start of that part, both counted from 1
    let chapter = (arguments.dropFirst(1).first.flatMap { Int($0) } ?? 1) - 1, part = (arguments.dropFirst(2).first.flatMap { Int($0) } ?? 1) - 1
    var player = Player(book: World.book, seed: arguments.dropFirst(4).first.flatMap { UInt64($0) } ?? 5)
    player.goal = (chapter, part)
    _ = player.playThrough()
    var progress = StoryProgress(), house = House(), family = Family()
    progress.opened = chapter + 1
    progress.finales = chapter
    progress.created = Set(Story.chapters.prefix(chapter + 1).flatMap(\.arrives))
    progress.coachDone = true
    family.child.look.build = chapter >= 4 ? .child : .baby
    for (i, id) in player.engine.state.placed.enumerated() { if let f = Furnishing.byProject[id.rawValue] { house.finishes[id] = f.offers[i % 3]; if f.project == "wallpaper" { house.walls[2] = Wall(f.offers[i % 3]) } } }
    try SaveFile(state: player.engine.state, family: family, house: house, progress: progress).data().write(to: URL(filePath: arguments[3]))
case "trace":
    // studio trace [SEED] [DAYS] [generous]   one bot game: every day, then the last moves and the board
    var habits = Player.Habits()
    habits.maxDays = arguments.dropFirst(2).first.flatMap { Int($0) } ?? habits.maxDays
    for manner in Player.Manner.allCases where arguments.contains(manner.rawValue) { habits.manner = manner }
    var player = Player(book: World.book, seed: arguments.dropFirst().first.flatMap { UInt64($0) } ?? 17, habits: habits)
    player.trace = true
    player.keepsDiary = true
    _ = player.playThrough()
    player.diary.suffix(40).forEach { print($0.what) }
    print(player.snapshot)
default:
    print("""
    studio: tools for making Sonechko
      check           find mistakes in the content
      sim [GAMES] [short] [evenings] [nohugs] [manner=generous] [thanks=1 gap=4 rows=5,6,7,8,9 …]   three kinds of players go through the whole game; prints pacing
      wall [games]    a bot spends afternoons at the old wall, careful and careless; prints who finishes and how long it takes
      dig OUT VISIT MOVES [SEED]      the pit after that many moves of the bot; visits count from 1
      outing OUT STEP SEASON [SEED]   the place behind the school with a pit in it, about as an iPhone shows it
      wallart OUT SHEET NUMBER WIDTH  one picture from a sheet of `art`: finds, dirty, buried, broken, tins, keepsakes, places, papers
      chains          every chain with costs
      art OUT WHAT    contact sheet: chain ids, cat, people, baby, looks, icons, board, room0 to room4
      figure ...      the living figures: sheets, turns, films and measurements. Alone it lists them
      home OUT ROOM   a furnished room, or all, or stage0 to stage4
      music FOLDER    render the music
      icon OUT        the app icon
      sounds          length and loudness of every sound effect
      speed           how long drawing takes
      play CHAPTER PART OUT    a save file from a game the bot played up to there
      trace [SEED] [DAYS] [generous]      one bot game, day by day, with its last moves
      diary FILES     what happened in recorded sessions; takes files or folders
      replay FILE MINUTES:SECONDS OUT   the board as it was at that moment
    """)
}

func check() -> Int32 {
    let result = ContentCheck(World.book)
    result.notes.forEach { print("  \($0)") }
    let paid = Furnishing.all.map { ($0, max(0, $0.shapes - House.freeShapes)) }
    print("  \(paid.reduce(0) { $0 + $1.1 }) shapes to buy for \(paid.reduce(0) { $0 + $1.1 * House.price($1.0) }) coins: " + (0..<5).map { r in "room \(r): \(paid.filter { $0.0.room == r }.reduce(0) { $0 + $1.1 * House.price($1.0) })" }.joined(separator: ", "))
    result.problems.forEach { print("✘ \($0)") }
    print(result.problems.isEmpty ? "✔ content is fine" : "\(result.problems.count) problems")
    return result.problems.isEmpty ? 0 : 1
}

func listChains() {
    for id in World.book.chainOrder {
        let chain = World.book.chains[id]!
        print("\(id): " + chain.items.map { "\(World.book[$0].name) (\(Int(World.book[$0].cost.rounded())))" }.joined(separator: " → "))
    }
}
