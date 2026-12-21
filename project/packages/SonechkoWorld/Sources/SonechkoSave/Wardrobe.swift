import SonechkoArt

/// When something is worn. The house knows, so nobody has to be changed by hand.
public enum Occasion: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    /// `out` is the garden, and wherever an outing goes.
    case home, best, bed, out
}

/// What somebody has and wears.
public struct Wardrobe: Codable, Equatable, Sendable {
    /// Sewn or knitted for them, in the order it came. The basic things hang there from the start.
    public var made: [String] = []
    /// What she chose. Until she does, everybody dresses themselves.
    public var outfits: [Occasion: [Clothes]] = [:]
    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        made = try c.decodeIfPresent([String].self, forKey: .made) ?? []
        outfits = try c.decodeIfPresent([Occasion: [Clothes]].self, forKey: .outfits) ?? [:]
    }

    /// Everything that can be put on.
    public var all: [String] { Garment.basic.map(\.id) + made }
}

extension Family.Member {
    /// What they wear. Until she chooses something, that's what they arrived in.
    public func clothes(_ occasion: Occasion) -> [Clothes] { wardrobe.outfits[occasion] ?? usual(occasion) }

    /// The cloth a garment comes in when nobody has chosen one.
    public func firstCloth(_ garment: String) -> Cloth {
        let mine = look.topPaint
        return switch garment {
        case "trousers": Cloth(.plain, look.legsPaint)
        case "boots": Cloth(.plain, 25)
        case "blouse": Cloth(.plain, 0)
        case "pyjamas": Cloth(.stripes, mine, 0)
        case "coat": Cloth(.herringbone, mine, 0)
        case "shorts", "satchel": Cloth(.plain, 17)
        case "nightgown": Cloth(.dots, mine, 0)
        case "slippers": Cloth(.plain, 12)
        case "beads", "wreath", "headscarf": Cloth(.plain, 27)
        default: Cloth(.plain, mine)
        }
    }

    /// Somebody else had a go at the wardrobe. It always matches, because there are never more than three colours.
    public func surprise(_ patterns: Set<Cloth.Pattern>) -> [Clothes] {
        func any(_ slot: Garment.Slot) -> String? { wardrobe.all.filter { Garment.all[$0]?.slot == slot }.randomElement() }
        func chance(_ k: Double) -> Bool { Double.random(in: 0...1) < k }
        let one = Int.random(in: 8..<24), two = Int.random(in: 0..<8), dark = Int.random(in: 16..<32), print = patterns.filter { $0 != .plain }.randomElement() ?? .dots
        let whole = chance(0.3), clothes: [(String?, Cloth)] = [
            (any(.bottom), Cloth(.plain, dark)), (any(.shoes), Cloth(.plain, dark)), (whole ? nil : any(.top), chance(0.6) ? Cloth(print, one, two) : Cloth(.plain, one)),
            (whole ? "dress" : nil, Cloth(print, one, two)), (chance(0.35) ? any(.coat) : nil, Cloth(.plain, two)), (chance(0.25) ? any(.hat) : nil, Cloth(.plain, dark)),
            (chance(0.3) ? any(.accessory) : nil, Cloth(.plain, two)),
        ]
        return clothes.reduce(into: []) { all, c in if let g = c.0 { all = Clothes.putOn(Clothes(g, c.1), over: all) } }
    }

    private func usual(_ occasion: Occasion) -> [Clothes] {
        let mine = look.topPaint, plain = Cloth(.plain, mine), dark = Cloth(.plain, look.legsPaint), boots = Clothes("boots", Cloth(.plain, 25))
        // A dress and dungarees have no trousers under them.
        let home = [[1, 2].contains(look.outfit) ? nil : Clothes("trousers", dark), look.outfit == 2 ? Clothes("shoes", Cloth(.plain, 27)) : boots, Clothes(["jumper", "dungarees", "dress", "cardigan", "stripes", "hoodie"][look.outfit % 6], plain)].compactMap { $0 }
        return switch occasion {
        case .home: home
        case .best: look.outfit == 2
            ? [Clothes("shoes", plain), Clothes("dress", Cloth(.flowers, mine, 0))]
            : [Clothes("trousers", dark), Clothes("shoes", Cloth(.plain, 25)), Clothes("blouse", Cloth(.plain, 0)), Clothes("cardigan", Cloth(.gingham, mine, 0))]
        case .bed: [Clothes("trousers", Cloth(.stripes, mine, 0)), Clothes("pyjamas", Cloth(.stripes, mine, 0))]
        case .out: home + [Clothes("scarf", Cloth(.plain, 19))]
        }
    }
}
