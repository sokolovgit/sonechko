import Foundation
import HearthCore
import HearthLab
import SonechkoContent

/// Bots play many games at once. Trust the differences between two versions more than the numbers, and look at the worst games, not only at the middle one.
/// Words like `thanks=0` or `rows=5,5,6,6,7` try out other numbers.
func simulate(games: Int, words: [String]) {
    var balance = World.book.balance, habits = words.contains("evenings") ? Player.Habits.longEvenings : .init(), manners = Player.Manner.allCases
    if words.contains("nohugs") { habits.takesHugs = false }
    for word in words {
        let parts = word.split(separator: "=").map(String.init)
        guard parts.count == 2 else { continue }
        let numbers = parts[1].split(separator: ",").compactMap { Double($0) }
        switch parts[0] {
        case "manner": manners = manners.filter { $0.rawValue == parts[1] }
        case "thanks": balance.thanksBelow = Int(numbers[0])
        case "share": balance.wishSunshineShare = numbers[0]
        case "gap": balance.wishGap = Int(numbers[0])
        case "coins": balance.wishCoins = numbers[0]
        case "rows": balance.rowsByChapter = numbers.map(Int.init)
        case "wishes": balance.wishTaps = numbers
        case "sunshine": balance.wishSunshine = numbers.map(Int.init)
        case "jar": balance.energyCap = Int(numbers[0])
        case "boxes": balance.boxesByPart = numbers.map(Int.init)
        case "room": balance.roomKept = Int(numbers[0])
        default: print("? \(word)")
        }
    }
    let book = World.book(with: balance)
    var all: [(Player.Manner, [Player.Report])] = []
    for manner in manners {
        habits.manner = manner
        all.append((manner, play(games, book, habits)))
    }
    print("\(games) games each   finished   hours: middle, 9 of 10 under, worst   longest wait for a project: middle, worst   over an hour   wishes an hour   hugs   coins left")
    for (manner, reports) in all {
        let hours = reports.map { $0.minutes / 60 }.sorted(), waits = reports.map { r in r.stretches.flatMap(\.projects).map(\.minutes).max() ?? 0 }.sorted(), granted = reports.flatMap(\.stretches).map(\.wishes).reduce(0, +)
        print(pad(manner.rawValue, 18) + String(format: "%2d of %2d      %4.1f  %4.1f  %4.1f                             %3.0f, %3.0f                              %2d               %3.0f             %4.1f   %d", reports.filter(\.finished).count, games, hours[games / 2], hours[min(games - 1, games * 9 / 10)], hours.last!, waits[games / 2], waits.last!, waits.count { $0 > 60 }, Double(granted) / hours.reduce(0, +), Double(reports.flatMap(\.stretches).map(\.refuelled).reduce(0, +)) / Double(games), median(reports.map { $0.days.last?.coins ?? 0 }) ?? 0))
    }
    for (manner, reports) in all { print("  sunshine in a game, \(manner.rawValue): " + tally(reports.map(\.sunshine), games)) }
    for (manner, reports) in all {
        let worst = reports.enumerated().flatMap { i, r in r.stretches.flatMap(\.projects).map { (i, $0) } }.sorted { $0.1.minutes > $1.1.minutes }.prefix(4)
        print("  longest waits, \(manner.rawValue): " + worst.map { "\($0.1.id) \(Int($0.1.minutes)) min in game \($0.0)" }.joined(separator: ", "))
    }
    if words.contains("short") {
        for (manner, reports) in all {
            print("  free cells, \(manner.rawValue): " + book.chapters.indices.map { c in
                let free = reports.flatMap(\.stretches).filter { $0.chapter == c }.flatMap(\.free)
                return "\(median(free) ?? 0)/\(low(free))"
            }.joined(separator: "  ") + "   jar after a sitting: " + book.chapters.indices.map { c in
                let jar = reports.flatMap(\.stretches).filter { $0.chapter == c }.flatMap(\.jar)
                return "\(median(jar) ?? -1)/\(low(jar))"
            }.joined(separator: "  "))
        }
    } else {
        all.forEach { details($0.0, $0.1, book) }
    }
}

private func play(_ games: Int, _ book: Rulebook, _ habits: Player.Habits) -> [Player.Report] {
    nonisolated(unsafe) var slots = [Player.Report](repeating: .init(), count: games)
    nonisolated(unsafe) var stuck: String?
    let lock = NSLock()
    DispatchQueue.concurrentPerform(iterations: games) { i in
        var player = Player(book: book, seed: UInt64(i) &* 7919 &+ 17, habits: habits)
        let report = player.playThrough()
        lock.withLock {
            slots[i] = report
            if !report.finished, stuck == nil { stuck = "\(habits.manner) game \(i) never finished:\n" + player.snapshot }
        }
    }
    if let stuck { print(stuck) }
    return slots
}

private func details(_ manner: Player.Manner, _ reports: [Player.Report], _ book: Rulebook) {
    let games = reports.count
    print("\n\(manner.rawValue.uppercased())\n  part   minutes  taps  merges  wishes  free cells (mid, worst 5%)  pairs  families  sold  level  wait for a project (mid, worst)")
    for (c, chapter) in book.chapters.enumerated() {
        for n in chapter.parts.indices {
            let s = reports.flatMap(\.stretches).filter { $0.chapter == c && $0.part == n }
            guard !s.isEmpty else { print("  \(c + 1).\(n + 1)   not reached"); continue }
            let free = s.flatMap(\.free), waits = s.map { $0.projects.map(\.minutes).max() ?? 0 }
            print(String(format: "  %d.%d   %6.0f  %5d  %5d   %4d      %3d, %3d                %4d   %5d   %5d  %4d     %4.0f, %3.0f min", c + 1, n + 1, median(s.map(\.minutes))!, median(s.map(\.taps))!, median(s.map(\.merges))!, median(s.map(\.wishes))!,
                         median(free) ?? 0, low(free), median(s.flatMap(\.pairs)) ?? 0, median(s.flatMap(\.families)) ?? 0, s.map(\.sold).reduce(0, +) / s.count, median(s.map(\.level))!, median(waits)!, waits.max()!))
        }
    }
    let waits = Dictionary(grouping: reports.flatMap(\.stretches).flatMap(\.projects), by: \.id).mapValues { median($0.map(\.minutes))! }
    print("  longest in the making: " + waits.sorted { $0.value > $1.value }.prefix(10).map { "\($0.key) \(Int($0.value))" }.joined(separator: ", "))
    let sessions = reports.flatMap(\.sessionLengths)
    print(String(format: "  sittings: middle %.1f min, longest %.0f | ends: ", median(sessions) ?? 0, sessions.max() ?? 0) + tally(reports.map(\.endings), games))
    print("  in a game, on average: " + tally(reports.map(\.happened), games) + ", best run \(median(reports.map(\.bestRun)) ?? 0)")
    let came = max(1, reports.map(\.wishesCame).reduce(0, +))
    print(String(format: "  wishes: %d a game, %.0f%% asked again for something just given or given back, %.0f%% far smaller than their size", came / max(1, games), Double(reports.map(\.echoes).reduce(0, +)) * 100 / Double(came), Double(reports.map(\.smallWishes).reduce(0, +)) * 100 / Double(came)))
    let looks = reports.map(\.looks), producers = book.chainOrder.filter(book.producers.contains)
    print("  looks at the end: " + producers.map { p in "\(p) \(median(looks.compactMap { $0[p] }) ?? 0)" }.joined(separator: ", "))
    let r = reports[0]
    print("  first sitting: " + r.firstSession.prefix(14).joined(separator: " · "))
    let step = max(1, r.days.count / 10)
    print("  day by day (game 1): " + r.days.enumerated().filter { $0.offset.isMultiple(of: step) }.map { "d\($0.offset + 1) ch\($0.element.chapter + 1) L\($0.element.level) projects \($0.element.projects) ¢\($0.element.coins)" }.joined(separator: " | "))
}

private func median<T: Comparable>(_ a: [T]) -> T? { a.isEmpty ? nil : a.sorted()[a.count / 2] }
private func low(_ a: [Int]) -> Int { a.isEmpty ? 0 : a.sorted()[a.count / 20] }
private func pad(_ s: String, _ n: Int) -> String { s.padding(toLength: n, withPad: " ", startingAt: 0) }

private func tally(_ counts: [[String: Int]], _ games: Int) -> String {
    Dictionary(counts.flatMap { $0.map { ($0.key, $0.value) } }, uniquingKeysWith: +).sorted { $0.value > $1.value }.map { "\($0.key) \($0.value / max(1, games))" }.joined(separator: ", ")
}
