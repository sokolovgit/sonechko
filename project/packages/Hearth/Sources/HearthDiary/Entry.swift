import Foundation
import HearthCore

/// The first line of a session: what's needed to play it again.
public struct Opening: Codable, Sendable, Equatable {
    public static let format = 1
    public var format = Opening.format
    public let game: String
    public let phone: String
    /// A new day starts by the calendar, so a replay needs the same one.
    public let timeZone: String
    public let time: Date
    public let state: GameState

    public init(game: String, phone: String, timeZone: String = TimeZone.current.identifier, time: Date, state: GameState) {
        self.game = game
        self.phone = phone
        self.timeZone = timeZone
        self.time = time
        self.state = state
    }
}

/// Every other line: a move in the game, something that happened around it, or a note.
public struct Entry: Codable, Sendable, Equatable {
    public enum What: Sendable, Equatable {
        case move(Action)
        case event(String, String?)
        case note(String, picture: String?)
    }
    public let time: Date
    public let what: What

    public init(_ time: Date, _ what: What) {
        self.time = time
        self.what = what
    }

    private enum CodingKeys: String, CodingKey { case time = "t", move = "do", event = "e", detail = "v", note, picture }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        time = try c.decode(Date.self, forKey: .time)
        if let action = try c.decodeIfPresent(Action.self, forKey: .move) {
            what = .move(action)
        } else if let text = try c.decodeIfPresent(String.self, forKey: .note) {
            what = .note(text, picture: try c.decodeIfPresent(String.self, forKey: .picture))
        } else {
            what = .event(try c.decode(String.self, forKey: .event), try c.decodeIfPresent(String.self, forKey: .detail))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(time, forKey: .time)
        switch what {
        case let .move(action): try c.encode(action, forKey: .move)
        case let .event(name, detail):
            try c.encode(name, forKey: .event)
            try c.encodeIfPresent(detail, forKey: .detail)
        case let .note(text, picture):
            try c.encode(text, forKey: .note)
            try c.encodeIfPresent(picture, forKey: .picture)
        }
    }
}
