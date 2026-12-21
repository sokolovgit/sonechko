import Foundation
import HearthCore
import HearthDiary

/// Reads sessions back and says in plain words how the game was played.
public struct DiaryReport {
    public private(set) var lines: [String] = []

    private struct Minute { var free = 0, loose = 0, families = 0, pairs = 0 }

    /// `features` are the names of screens and sheets that could have been opened.
    public init(_ sessions: [Session], book: Rulebook, features: [String]) {
        let sessions = sessions.sorted { $0.opening.time < $1.opening.time }
        guard !sessions.isEmpty else { lines = ["No sessions."]; return }
        var played = 0.0, opened: [String: Int] = [:], scenes: [String: Int] = [:], refused: [String: Int] = [:], done: [(String, Double)] = [], notes: [String] = []

        for (i, session) in sessions.enumerated() {
            let start = session.opening.time
            func clock(_ date: Date) -> String { let s = Int(date.timeIntervalSince(start)); return String(format: "%d:%02d", s / 60, s % 60) }
            var minutes: [Int: Minute] = [:], actions: [String: Int] = [:], late: [String: Int] = [:]
            var lastMerge = start, longestDry = (0.0, start), stutters: [Double] = []
            let energyBefore = session.opening.state.stats.energySpent

            let end = session.replay(book) { engine, entry, happened in
                let name: String
                switch entry.what {
                case let .move(action):
                    name = String(String(describing: action).prefix { $0 != "(" })
                    if action != .tick { actions[name, default: 0] += 1 }
                case let .event(what, detail):
                    name = [what, detail].compactMap(\.self).joined(separator: " ")
                    if what == "open" { opened[detail ?? "", default: 0] += 1 }
                    if what == "scene" { scenes[detail ?? "", default: 0] += 1 }
                    if what == "stutter" { stutters.append(Double(detail?.split(separator: " ").first ?? "") ?? 0) }
                case let .note(text, picture):
                    name = "note"
                    notes.append("  session \(i + 1), \(clock(entry.time)): \(text)\(picture.map { "  [\($0)]" } ?? "")")
                }
                if name != "tick", name.prefix(7) != "stutter", session.end.timeIntervalSince(entry.time) < 120 { late[name, default: 0] += 1 }
                for h in happened {
                    switch h {
                    case .merged:
                        let dry = entry.time.timeIntervalSince(lastMerge)
                        if dry > longestDry.0 { longestDry = (dry, lastMerge) }
                        lastMerge = entry.time
                    case let .refused(why, _): refused[why.rawValue, default: 0] += 1
                    case let .projectDone(p, _): done.append(("\(p.id)", played + entry.time.timeIntervalSince(start)))
                    case let .chapterFinished(c): done.append(("CHAPTER \(c + 1)", played + entry.time.timeIntervalSince(start)))
                    default: break
                    }
                }
                minutes[Int(entry.time.timeIntervalSince(start) / 60)] = Self.look(engine)
            }

            let length = session.length / 60, moves = actions.values.reduce(0, +)
            func most(_ counts: [String: Int], _ n: Int = 9) -> String { counts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.prefix(n).map { "\($0.key) \($0.value)" }.joined(separator: ", ") }
            lines.append("SESSION \(i + 1)  \(start.formatted(date: .abbreviated, time: .shortened))  version \(session.opening.game)  \(String(format: "%.1f", length)) min  \(session.saidGoodbye ? "left on purpose" : i == sessions.count - 1 ? "still open, or it crashed" : "⚠️ ENDED WITHOUT A GOODBYE")")
            if length > 0.2 {
                lines.append(String(format: "  %.0f moves a minute, %.1f sunshine a minute. ", Double(moves) / length, Double(end.state.stats.energySpent - energyBefore) / length) + most(actions))
                lines.append("  Last two minutes: " + (late.isEmpty ? "nothing" : most(late)))
                let dry = end.state.stats.merges == session.opening.state.stats.merges ? (session.length, start) : longestDry
                lines.append(String(format: "  Longest time without a merge: %.0f s, from ", dry.0) + clock(dry.1))
                lines.append("  minute        " + Self.row(minutes) { "\($0)" } value: { _ in nil })
                lines.append("  free cells    " + Self.row(minutes) { _ in "" } value: { $0.free })
                lines.append("  loose things  " + Self.row(minutes) { _ in "" } value: { $0.loose })
                lines.append("  families      " + Self.row(minutes) { _ in "" } value: { $0.families })
                lines.append("  open merges   " + Self.row(minutes) { _ in "" } value: { $0.pairs })
            }
            if !stutters.isEmpty { lines.append(String(format: "  Stutters: %d, the worst %.0f ms", stutters.count, stutters.max()!)) }
            played += session.length
        }

        lines.append("")
        lines.append(String(format: "TOGETHER  %d sessions, %.1f min", sessions.count, played / 60))
        if !done.isEmpty { lines.append("  Finished, in minutes of play: " + done.map { String(format: "%@ %.1f", $0.0, $0.1 / 60) }.joined(separator: " · ")) }
        if !refused.isEmpty { lines.append("  Refused: " + refused.sorted { $0.value > $1.value }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")) }
        lines.append("  Opened: " + (opened.isEmpty ? "nothing" : opened.sorted { $0.value > $1.value }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")))
        let never = features.filter { opened[$0] == nil }
        if !never.isEmpty { lines.append("  Never opened: " + never.joined(separator: ", ")) }
        lines.append("  Scenes at home: " + (scenes.isEmpty ? "none in the diary" : scenes.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")))
        if !notes.isEmpty { lines += ["", "NOTES"] + notes }
    }

    private static func look(_ engine: Engine) -> Minute {
        var m = Minute(free: engine.freeSpots.count, pairs: engine.pairs.count), families: Set<ChainID> = []
        for cell in engine.state.cells where cell.shows {
            guard let piece = cell.piece, !piece.isBubble else { continue }
            let item = engine.book[piece.item]
            if cell.cover == .open, !item.isProducer { m.loose += 1; families.insert(item.chain) }
        }
        m.families = families.count
        return m
    }

    /// At most twelve columns, spread over the session.
    private static func row(_ minutes: [Int: Minute], _ title: (Int) -> String, value: (Minute) -> Int?) -> String {
        guard let last = minutes.keys.max() else { return "" }
        let step = max(1, (last + 12) / 12)
        var known = Minute(), text = ""
        for i in 0...last {
            known = minutes[i] ?? known
            guard i.isMultiple(of: step) else { continue }
            let s = value(known).map(String.init) ?? title(i)
            text += String(repeating: " ", count: max(0, 5 - s.count)) + s
        }
        return text
    }
}
