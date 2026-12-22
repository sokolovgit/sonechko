import Foundation
import HearthCore

/// One sitting, read back from a file.
public struct Session: Sendable {
    public let opening: Opening
    public let entries: [Entry]

    public enum Failure: Error { case empty }

    public init(opening: Opening, entries: [Entry]) {
        self.opening = opening
        self.entries = entries
    }

    /// A crash can cut the last line short, so lines that can't be read are skipped.
    /// A sitting from before a rule was added opens when `fresh`, a new game's state, lends it the fields it doesn't have.
    public init(data: Data, fresh: GameState? = nil) throws {
        let lines = data.split(separator: UInt8(ascii: "\n")), decoder = JSONDecoder()
        guard let first = lines.first else { throw Failure.empty }
        var head = Data(first)
        if let fresh, var json = try JSONSerialization.jsonObject(with: head) as? [String: Any], let state = json["state"] as? [String: Any],
           let new = try JSONSerialization.jsonObject(with: JSONEncoder().encode(fresh)) as? [String: Any] {
            json["state"] = Self.fill(state, from: new)
            head = try JSONSerialization.data(withJSONObject: json)
        }
        opening = try decoder.decode(Opening.self, from: head)
        entries = lines.dropFirst().compactMap { try? decoder.decode(Entry.self, from: Data($0)) }
    }

    /// Adds the fields an old state doesn't have yet. Lists stay as they are.
    private static func fill(_ old: [String: Any], from new: [String: Any]) -> [String: Any] {
        old.merging(new) { mine, fresh in
            if let mine = mine as? [String: Any], let fresh = fresh as? [String: Any] { fill(mine, from: fresh) } else { mine }
        }
    }

    public var end: Date { entries.last?.time ?? opening.time }
    public var length: TimeInterval { end.timeIntervalSince(opening.time) }

    /// Whether the player left on purpose. A crash leaves no goodbye.
    public var saidGoodbye: Bool { if case .event(Session.goodbye, _)? = entries.last?.what { true } else { false } }
    public static let goodbye = "bye"

    /// Plays every move again. The visitor sees the game after each entry.
    @discardableResult
    public func replay(_ book: Rulebook, until stop: Date = .distantFuture, _ visit: (Engine, Entry, [Happening]) -> Void = { _, _, _ in }) -> Engine {
        var engine = Engine(book: book, state: opening.state)
        for entry in entries {
            guard entry.time <= stop else { break }
            let happened = if case let .move(action) = entry.what { engine.perform(action, at: entry.time) } else { [Happening]() }
            visit(engine, entry, happened)
        }
        return engine
    }
}
