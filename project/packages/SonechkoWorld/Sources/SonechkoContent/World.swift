import Foundation
import HearthCore

public enum World {
    public static let book = Rulebook(
        chains: Chains.all, chapters: Chapters.all, tastes: tastes, offers: offers, decor: decor, start: start,
        balance: balance,
        runGifts: DropTable([("coin.2", 30), ("sun.1", 34), ("star.1", 20), ("gem.1", 10), ("?part.1", 20)]),
        dailyGifts: [
            Reward(coins: 30, items: ["parcel.1"]),
            Reward(items: ["sun.2", "parcel.1"]),
            Reward(gems: 5, items: ["?part.2"]),
            Reward(items: ["parcel.2"]),
            Reward(coins: 60, items: ["scissors.1"]),
            Reward(gems: 5, items: ["sun.3"]),
            Reward(items: ["parcel.3", "ladybug.1"]),
        ]
    )

    static let balance: Balance = {
        var b = Balance()
        b.slotPrices = [.coins(40), .coins(60), .coins(90), .coins(130), .coins(190), .coins(270), .coins(380), .coins(530), .gems(20), .gems(30), .gems(40), .gems(50), .gems(60), .gems(70), .gems(80)]
        b.feeding = [4: 14, 5: 50, 6: 150, 7: 380, 8: 850, 9: 1700, 10: 3100]
        // Quick first levels, then about 8% more for each.
        b.levels = [10, 20, 40, 70, 110, 160, 220, 290, 370] + (0..<41).map { Int(450 * pow(1.075, Double($0))) }
        b.levelRewards = b.levels.indices.map { i in
            let level = i + 2
            var r = Reward(coins: 20 + level * 4, gems: level.isMultiple(of: 5) ? 10 : 2, energy: 30)
            r.items = switch level {
            case 2: ["parcel.1", "?part.1"]
            case 3: ["joker.1", "sun.1"]
            case 4: ["parcel.1", "scissors.1"]
            case 5: ["parcel.2", "ladybug.1"]
            case let n where n.isMultiple(of: 10): ["parcel.4", "ladybug.1", "?part.3"]
            case let n where n.isMultiple(of: 5): ["parcel.3", "ladybug.1"]
            case let n where n.isMultiple(of: 4): ["parcel.2", "joker.1"]
            case let n where n.isMultiple(of: 3): ["parcel.2", "scissors.1"]
            case let n where n.isMultiple(of: 7): ["parcel.2", "glass.1"]
            default: ["parcel.2", "?part.2"]
            }
            return r
        }
        return b
    }()

    static let tastes: [Taste] = [
        Taste(.a, from: 0, likes: ["wood", "light", "clay", "paper", "berry"], lines: [
            "I have a plan. I need a thing.", "Trust me on this one.", "It's for a project.", "I measured. Mostly.", "You'll see when it's done.",
            "I promised the neighbours.", "Before it gets dark?", "I'll swap you a hug for it.",
        ]),
        Taste(.b, from: 0, likes: ["cloth", "light", "green", "bake", "bloom"], lines: [
            "It would look so nice there.", "I had a dream about this.", "Please, please, please.", "The corner looks lonely.", "I saw one in a window today.",
            "Just a little one.", "It's the last thing. Today.", "Something is missing here.",
        ]),
        Taste(.cat, from: 1, likes: ["cloth", "wood", "clay", "wool", "berry"], lines: [
            "Mrow.", "Mrrrp?", "(Stares at you.)", "(Stares at the empty spot.)", "Mew. (Urgent.)", "(Knocks something over.)", "Prrr. (A bribe.)",
        ]),
        Taste(.child, from: 2, likes: ["toy", "wool", "bake", "party", "light"], lines: [
            "Ba!", "(Points. Firmly.)", "Again!", "(Claps.)", "Da da da.", "(Offers you a wet block.)",
        ]),
        Taste(.gran, from: 3, likes: ["curio", "paper", "wool", "bake", "green", "clay"], lines: [
            "In my day we had two of these.", "Only if it's no trouble.", "I know exactly where it goes.", "Humour me, darling.", "I'm not cold. But.",
            "I'll tell you a story for it.", "It's good for the soul.",
        ]),
    ]

    static let offers: [Offer] = [
        Offer("hug", "Pocket of sunshine", "Warm, slightly crumpled.", price: .promise("hug"), gives: Reward(energy: 60), perDay: 2),
        Offer("compliment", "Coin purse", "Found behind the sofa.", price: .promise("compliment"), gives: Reward(coins: 60), perDay: 1),
        Offer("kiss", "Dewdrop bundle", "Fresh this morning.", price: .promise("kiss"), gives: Reward(gems: 12), perDay: 1),
        Offer("dance", "Ladybug in a jar", "She agreed to it.", price: .promise("kitchen dance"), gives: Reward(items: ["ladybug.1"]), perDay: 1),
        Offer("massage", "The Big Parcel", "Best value! (Says the seller.)", price: .promise("shoulder rub"), gives: Reward(coins: 80, items: ["parcel.3", "joker.1"]), perDay: 1),
        Offer("breakfast", "Absolutely Everything", "Limited edition. Comes back tomorrow.", price: .promise("breakfast in bed"), gives: Reward(coins: 200, gems: 30, energy: 100, items: ["parcel.4", "ladybug.1", "scissors.1"]), perDay: 1),
    ]

    // MARK: Wallpapers and floors. The first of each is free.

    public static let wallNames = ["Warm plaster", "Little sprigs", "Wide stripes", "Polka dots", "Meadow", "Night sky", "Gingham"]
    public static let floorNames = ["Honey boards", "Dark oak", "Checkered tiles", "Herringbone", "Painted boards", "Terracotta"]

    static let decor: [Decor] = {
        let rooms = [("one", 0), ("two", 1), ("three", 2), ("four", 3)]
        let wallPrices = [0, 150, 220, 300, 450, 650, 350], floorPrices = [0, 160, 280, 400, 500, 360]
        return rooms.flatMap { room, chapter -> [Decor] in
            let factor = 1 + Double(chapter) * 0.45
            func price(_ p: Int) -> Int { Int((Double(p) * factor / 10).rounded()) * 10 }
            return wallNames.enumerated().map { Decor("wall.\(room)", $0.offset, $0.element, coins: price(wallPrices[$0.offset]), from: chapter) }
                + floorNames.enumerated().map { Decor("floor.\(room)", $0.offset, $0.element, coins: price(floorPrices[$0.offset]), from: chapter) }
        }
    }()

    // MARK: The starting board

    /// `.` free, `name` a free item, `(name)` wrapped, `[name]` hidden, `[]` hidden and empty.
    static let start: [StartCell] = layout("""
    [curio.5] [toy.6]   [wool.5]  [gem.3]   [bake.6]  [bloom.5] [paper.4]
    [clay.5]  [bake.4]  [green.5] [parcel.3] [clay.4] [wool.4]  [toy.4]
    [green.3] [light.6] [sun.3]   [wood.7]  [pot.3]   [bake.3]  [clay.3]
    [wood.5]  [cloth.5] [light.3] [sew.2]   [light.2] [wood.4]  [cloth.6]
    [coin.3]  (wood.3)  (cloth.2) cloth.1   (wood.2)  (cloth.3) [sun.2]
    [bench.2] (wood.1)  sew.4     .         bench.4   (cloth.1) [sew.2]
    [cloth.4] (cloth.2) .         .         .         (wood.2)  [bench.2]
    [light.4] [wood.3]  (wood.2)  wood.1    (cloth.2) [cloth.4] [wood.5]
    [parcel.2] [sew.3]  [coin.2]  [cloth.3] [wood.4]  [bench.3] [gem.2]
    """)

    static func layout(_ text: String) -> [StartCell] {
        text.split(whereSeparator: \.isWhitespace).map { token in
            let name = token.trimmingCharacters(in: ["(", ")", "[", "]"])
            return switch token.first {
            case ".": .empty
            case "(": .wrapped(ItemID(name))
            case "[": .covered(name.isEmpty ? nil : ItemID(name))
            default: .item(ItemID(name))
            }
        }
    }
}
