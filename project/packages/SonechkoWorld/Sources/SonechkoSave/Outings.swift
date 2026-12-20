import HearthOuting
import SonechkoArt

/// Her days out. Each place has a field of its own, so an old save finds new ones as if she had never been there.
public struct Outings: Codable, Equatable, Sendable {
    /// The old wall behind the school: the board as she left it, everything she brought home and the postcards.
    public var wall = Outing.State()
    /// Whether the caretaker's card has been taken out of the postbox.
    public var hasReadWallInvitation = false
    /// What the postcards show, one for each of them.
    public var wallPictures: [Snapshot] = []
    public init() {}
}

/// Everybody as they were that day, because children grow, jumpers change and so does the weather.
public struct Snapshot: Codable, Equatable, Sendable {
    public var family: Family
    public var chapter: Int
    public init(family: Family, chapter: Int) {
        self.family = family
        self.chapter = chapter
    }
}

extension Seam {
    /// The same line on a thing in the house, where gold is the colour it was made in.
    public var paint: Int? {
        switch self {
        case .gold: nil
        case .white: 0
        case let .paint(i): i
        }
    }
}

extension Thing {
    /// What it looks like on a shelf.
    public var sprite: Sprite { Relic[item.rawValue] == nil ? .item(item.rawValue) : .wall(.keepsake(item.rawValue, .mended(paint))) }
}
