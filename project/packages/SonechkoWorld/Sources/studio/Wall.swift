import Foundation
import HearthCore
import HearthLab
import HearthOuting
import SonechkoContent

/// The bot spends many afternoons at the old wall: the first visit, the second and one for fun, with different habits.
func digAll(games: Int) {
    let book = OldWall.book
    let players: [(String, Digger.Habits)] = [("careful", .careful), ("careless", .careless), ("careful, with regrets", Digger.Habits.careful.regretful), ("careless, with regrets", Digger.Habits.careless.regretful)]
    func middle(_ list: [Int], _ part: Double = 0.5) -> Int { list.isEmpty ? 0 : list.sorted()[min(list.count - 1, Int(Double(list.count) * part))] }
    for (name, habits) in players {
        nonisolated(unsafe) var slots = [[Digger.Report]](repeating: [], count: games)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: games) { i in
            var digger = Digger(Outing(book: book), habits: habits, seed: UInt64(i) &* 7919 &+ 17)
            let reports = book.visits.indices.map { _ in digger.visit(with: [.a, .b]) }
            lock.withLock { slots[i] = reports }
        }
        print(name)
        for v in book.visits.indices {
            let reports = slots.map { $0[v] }, done = reports.filter(\.finished), actions = done.map(\.actions)
            func minutes(_ part: Double) -> String { String(format: "%.1f", Double(middle(actions, part)) / 25) }
            print("  visit \(v + 1): \(done.count) of \(games) finished, \(minutes(0.5)) min at 25 actions a minute (\(minutes(0.1)) to \(minutes(0.9)))")
            print("    pit  actions  taps  merges  moves  first find  last find  last request  free cells (mid, lowest, worst)  to the tray  put back")
            for p in book.visits[v].pits.indices {
                let pits = done.compactMap { $0.pits.indices.contains(p) ? $0.pits[p] : nil }
                func m(_ what: (Digger.Stretch) -> Int) -> Int { middle(pits.map(what)) }
                print(String(format: "    %d    %7d  %4d  %6d  %5d  %10d  %9d  %12d      %3d, %3d, %3d                     %7.2f   %7.2f", p + 1, m(\.actions), m(\.taps), m(\.merges), m(\.moves), m(\.firstFind), m(\.lastFind), m(\.lastRequest),
                             middle(pits.flatMap(\.free)), m { $0.free.min() ?? 0 }, pits.map { $0.free.min() ?? 0 }.min() ?? 0, Double(pits.map(\.inTray).reduce(0, +)) / Double(max(1, pits.count)), Double(pits.map(\.putBack).reduce(0, +)) / Double(max(1, pits.count))))
            }
        }
    }
}
