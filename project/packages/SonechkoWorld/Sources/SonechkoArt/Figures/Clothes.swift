import HearthFigure
import HearthInk

/// One piece of clothing somebody has: which one, and the cloth it's made of.
public struct Clothes: Codable, Hashable, Sendable {
    public var garment: String, cloth: Cloth

    public init(_ garment: String, _ cloth: Cloth) {
        self.garment = garment
        self.cloth = cloth
    }

    /// Ready to be put on. Nil if there's no such garment any more.
    public var made: Garment? {
        guard var g = Garment.all[garment] else { return nil }
        g.fabric = cloth.fabric
        return g
    }
}

extension Garment {
    /// Everything there is, by the name it has in the save file. These names must never change.
    public static let all: [String: Garment] = basic.merging(sewn) { a, _ in a }.merging(knitted) { a, _ in a }

    /// Hangs in every wardrobe from the start.
    public static let basic: [String: Garment] = [
        "trousers": .trousers, "boots": .boots, "shoes": .shoes, "jumper": .jumper, "dungarees": .dungarees, "dress": .dress, "cardigan": .cardigan, "stripes": .stripes, "hoodie": .hoodie,
        "blouse": .blouse, "skirt": .pleatedSkirt, "scarf": .scarf, "beanie": .beanie,
    ]
    /// Made from a paper pattern.
    public static let sewn: [String: Garment] = ["raincoat": .raincoat]
    /// Knitted on the board and given to somebody.
    public static let knitted: [String: Garment] = [:]

    public static let trousers = Garment("Trousers", .bottom, leg: Tube(wide: V2(6.8, 6.5)))
    public static let boots = Garment("Boots", .shoes, shoe: Hue.walnut)
    public static let shoes = Garment("Shoes", .shoes, shoe: Hue.brick)
}
