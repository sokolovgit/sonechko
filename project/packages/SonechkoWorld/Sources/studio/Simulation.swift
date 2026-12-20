import Foundation
import HearthLab
import SonechkoContent

/// The bot plays many games at once. Trust the differences between two versions more than the numbers.
func simulate(games: Int, habits: Player.Habits) {
    let book = World.book
    nonisolated(unsafe) var slots = [Player.Report](repeating: .init(), count: games)
    nonisolated(unsafe) var stuck: String?
    let lock = NSLock()
    DispatchQueue.concurrentPerform(iterations: games) { i in
        var player = Player(book: book, seed: UInt64(i) &* 7919 &+ 17, habits: habits)
        let report = player.playThrough()
        lock.withLock {
            slots[i] = report
            if !report.finished, stuck == nil { stuck = "game \(i) never finished:\n" + player.snapshot }
        }
    }
    let reports = slots
    if let stuck { print(stuck) }
    func median<T: Comparable>(_ a: [T]) -> T? { a.isEmpty ? nil : a.sorted()[a.count / 2] }
    func low(_ a: [Int]) -> Int { a.isEmpty ? 0 : a.sorted()[a.count / 20] }

    print("\(games) games, \(reports.filter(\.finished).count) finished, median \(String(format: "%.1f", (median(reports.map(\.minutes)) ?? 0) / 60)) h at their pace")
    print("  part   minutes  taps  merges  wishes  free cells (mid, worst 5%)  pairs  families  sold  level  longest wait for a project")
    var total = 0.0
    for (c, chapter) in book.chapters.enumerated() {
        for n in chapter.parts.indices {
            let s = reports.flatMap(\.stretches).filter { $0.chapter == c && $0.part == n }
            guard !s.isEmpty else { print("  \(c + 1).\(n + 1)   not reached"); continue }
            let free = s.flatMap(\.free), minutes = median(s.map(\.minutes))!
            total += minutes
            print(String(format: "  %d.%d   %6.0f  %5d  %5d   %4d      %3d, %3d                %4d   %5d   %5d  %4d     %4.0f min", c + 1, n + 1, minutes, median(s.map(\.taps))!, median(s.map(\.merges))!, median(s.map(\.wishes))!,
                         median(free) ?? 0, low(free), median(s.flatMap(\.pairs)) ?? 0, median(s.flatMap(\.families)) ?? 0, s.map(\.sold).reduce(0, +) / s.count, median(s.map(\.level))!, median(s.map { $0.projects.map(\.minutes).max() ?? 0 })!))
        }
    }
    let waits = Dictionary(grouping: reports.flatMap(\.stretches).flatMap(\.projects), by: \.id).mapValues { median($0.map(\.minutes))! }
    print("  longest in the making: " + waits.sorted { $0.value > $1.value }.prefix(10).map { "\($0.key) \(Int($0.value))" }.joined(separator: ", "))
    let sessions = reports.flatMap(\.sessionLengths)
    print(String(format: "  sittings: middle %.1f min, longest %.0f | ends: ", median(sessions) ?? 0, sessions.max() ?? 0) + tally(reports.map(\.endings), games))
    print("  in a game, on average: " + tally(reports.map(\.happened), games) + ", hugs \(reports.flatMap(\.stretches).map(\.refuelled).reduce(0, +) / games), best run \(median(reports.map(\.bestRun)) ?? 0)")
    let looks = reports.map(\.looks), producers = book.chainOrder.filter(book.producers.contains)
    print("  looks at the end: " + producers.map { p in "\(p) \(median(looks.compactMap { $0[p] }) ?? 0)" }.joined(separator: ", "))
    let r = reports[0]
    print("  first sitting: " + r.firstSession.prefix(14).joined(separator: " · "))
    let step = max(1, r.days.count / 10)
    print("  day by day (game 1): " + r.days.enumerated().filter { $0.offset.isMultiple(of: step) }.map { "d\($0.offset + 1) ch\($0.element.chapter + 1) L\($0.element.level) projects \($0.element.projects) ¢\($0.element.coins)" }.joined(separator: " | "))
}

private func tally(_ counts: [[String: Int]], _ games: Int) -> String {
    Dictionary(counts.flatMap { $0.map { ($0.key, $0.value) } }, uniquingKeysWith: +).sorted { $0.value > $1.value }.map { "\($0.key) \($0.value / max(1, games))" }.joined(separator: ", ")
}
