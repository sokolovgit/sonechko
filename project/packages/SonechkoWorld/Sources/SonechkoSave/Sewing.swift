import HearthCore
import SonechkoArt

/// What comes out of a paper pattern, and what's knitted on the board.
public enum Sewing {
    public static let garment: ItemID = "cut.4"

    /// Where a garment goes on at once. Everything else is for every day.
    static let occasions: [String: Occasion] = [
        "raincoat": .out, "strawhat": .out, "cape": .out, "jacket": .out, "wellies": .out, "satchel": .out, "dressinggown": .bed, "nightgown": .bed, "slippers": .bed,
        "embroidered": .best, "partydress": .best, "bowtie": .best, "wreath": .best, "waistcoat": .best, "mittens": .out, "longscarf": .out,
    ]
    public static func occasion(_ garment: String) -> Occasion { occasions[garment] ?? .home }

    /// Wool that somebody asked for is worn, and this is what it becomes.
    static let knitted: [ItemID: String] = ["wool.3": "booties", "wool.4": "mittens", "wool.5": "longscarf", "wool.6": "cablejumper", "wool.9": "cablecardigan", "wool.10": "matching"]
    public static func knitted(from item: ItemID) -> String? { knitted[item].flatMap { Garment.all[$0] == nil ? nil : $0 } }
    /// The last one is for everybody.
    public static let forAll = "matching"
    /// The colours wool has on the board.
    public static let wool = Cloth(.knit, 22, 0)

    /// Three garments from the next page of the pattern book. What somebody has already is left out while there's something new.
    public static func page(_ number: Int, for wardrobe: Wardrobe) -> [String] {
        let all = Garment.sewn.map(\.id), new = all.filter { !wardrobe.made.contains($0) }, book = new.count >= 3 ? new : all
        return (0..<min(3, book.count)).map { book[(number * 3 + $0) % book.count] }
    }
}

extension Family {
    /// Hangs it in somebody's wardrobe and puts it on them for the right occasion.
    public mutating func dress(_ who: PersonID, in clothes: Clothes) {
        var m = self[who]
        if !m.wardrobe.made.contains(clothes.garment), !Garment.basic.contains(where: { $0.id == clothes.garment }) { m.wardrobe.made.append(clothes.garment) }
        let when = Sewing.occasion(clothes.garment)
        m.wardrobe.outfits[when] = Clothes.putOn(clothes, over: m.clothes(when))
        self[who] = m
    }
}
