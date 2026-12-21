import Foundation
import HearthCore

public enum World {
    public static let book = book(with: balance)

    /// The same world with other numbers, for trying things out.
    public static func book(with balance: Balance) -> Rulebook {
        Rulebook(
            chains: Chains.all, chapters: Chapters.all, tastes: tastes, offers: offers, start: start, balance: balance,
            runGifts: LootTable([(.give(.coins, 6), 34), (.give(.energy, 3), 38), (.give(.xp, 8), 24)]),
            boxes: Chains.boxes, post: post, kitchen: kitchen
        )
    }

    static let balance: Balance = {
        var b = Balance()
        // The last two rows open when the story is over.
        b.rowsByChapter = [5, 6, 6, 7, 7, 9]
        b.boxRings = [0, 4, 9, 15, 22]
        b.boxesByPart = [20, 20, 20]
        b.roomKept = 12
        b.energyCap = 300
        b.wishSunshine = [2, 4, 4, 8]
        b.wishGap = 3
        b.wishesAtFirst = [2, 3]
        b.thanksBelow = 1
        b.slotPrices = [40, 60, 90, 130, 190, 270, 380, 530, 700, 900]
        b.ribbons = [.thing("?part"), .booster(.joker), .thing("parcel.3"), .thing("?part"), .booster(.paws), .thing("parcel.3"), .thing("?part"), .booster(.scissors)]
        // Quick first levels, then about 8% more for each.
        b.levels = [10, 20, 40, 70, 110, 160, 220, 290, 370] + (0..<41).map { Int(450 * pow(1.075, Double($0))) }
        b.levelRewards = b.levels.indices.map { reward(for: $0 + 2) }
        return b
    }()

    /// Every stone on the road of levels has something on it.
    private static func reward(for level: Int) -> Reward {
        var r = Reward(coins: 10 + level * 3, energy: 25)
        r.items = switch level {
        case ..<5: ["parcel.1"]
        case let n where n.isMultiple(of: 10): ["parcel.4"]
        case let n where n.isMultiple(of: 5): ["parcel.3"]
        default: ["parcel.2"]
        }
        switch level {
        case 3: r.boosters = [.joker]
        case 4: r.boosters = [.scissors]
        case let n where n.isMultiple(of: 6): r.boosters = [.paws]
        case let n where n.isMultiple(of: 4): r.boosters = [.joker]
        case let n where n.isMultiple(of: 7): r.boosters = [.jar]
        case let n where n.isMultiple(of: 9): r.boosters = [.scissors]
        default: break
        }
        // When the story has run out of parts, the road goes on bringing something to sew.
        if level >= 36, level.isMultiple(of: 3) { r.items.append("pattern.1") }
        return r
    }

    static let tastes: [Taste] = [
        Taste(.a, from: 0, likes: ["wood", "light", "clay", "paper", "berry", "party"], lines: [
            "I have a plan. I need a thing.", "Trust me on this one.", "It's for a project.", "I measured. Mostly.", "You'll see when it's done.",
            "I promised the neighbours.", "Before it gets dark?", "I'll swap you a hug for it.",
        ]),
        Taste(.b, from: 0, likes: ["cloth", "light", "green", "bake", "bloom", "clay"], lines: [
            "It would look so nice there.", "I had a dream about this.", "Please, please, please.", "The corner looks lonely.", "I saw one in a window today.",
            "Just a little one.", "It's the last thing. Today.", "Something is missing here.",
        ]),
        Taste(.cat, from: 1, likes: ["cloth", "wood", "clay", "wool", "berry"], lines: [
            "Mrow.", "Mrrrp?", "(Stares at you.)", "(Stares at the empty spot.)", "Mew. (Urgent.)", "(Knocks something over.)", "Prrr. (A bribe.)",
        ]),
        Taste(.child, from: 2, until: 4, likes: ["toy", "wool", "bake", "party", "light"], lines: [
            "Ba!", "(Points. Firmly.)", "Again!", "(Claps.)", "Da da da.", "(Offers you a wet block.)",
        ]),
        Taste(.child, from: 4, likes: ["toy", "wool", "bake", "party", "light", "bloom"], lines: [
            "I can carry it myself!", "Is it ready? Is it ready now?", "It's for my hideout. Don't tell.", "I drew one. Now I need a real one.",
            "The cat wants it too. I asked.", "Pleeease. I'll tidy up. Later.", "When I'm big I'll make two.",
        ]),
        Taste(.gran, from: 3, likes: ["curio", "paper", "wool", "bake", "green", "clay"], lines: [
            "In my day we had two of these.", "Only if it's no trouble.", "I know exactly where it goes.", "Humour me, darling.", "I'm not cold. But.",
            "I'll tell you a story for it.", "It's good for the soul.",
        ]),
    ]

    static let offers: [Offer] = [
        Offer("hug", "Pocket of sunshine", "Warm, slightly crumpled.", for: "hug", gives: Reward(energy: 60), perDay: 4),
        Offer("compliment", "Coin purse", "Found behind the sofa.", for: "compliment", gives: Reward(coins: 60), perDay: 1),
        Offer("kiss", "Rainbow thread", "Fresh this morning.", for: "kiss", gives: Reward(boosters: [.joker]), perDay: 1),
        Offer("dance", "Ladybug in a jar", "She agreed to it.", for: "kitchen dance", gives: Reward(boosters: [.jar]), perDay: 1),
        Offer("massage", "The Big Parcel", "Best value! (Says the seller.)", for: "shoulder rub", gives: Reward(coins: 80, items: ["parcel.3"], boosters: [.paws]), perDay: 1),
        Offer("breakfast", "Absolutely Everything", "Limited edition. Comes back tomorrow.", for: "breakfast in bed", gives: Reward(coins: 200, energy: 100, items: ["parcel.4"], boosters: [.jar, .paws, .scissors]), perDay: 1),
    ]

    /// A neighbour sends something for every finished piece of furniture.
    static let post: [Reward] = [
        Reward(coins: 20, items: ["parcel.1"]), Reward(energy: 20), Reward(coins: 40), Reward(items: ["parcel.2"]), Reward(energy: 15, boosters: [.scissors]),
        Reward(coins: 60), Reward(items: ["parcel.2"]), Reward(boosters: [.joker]), Reward(coins: 30, energy: 20),
    ]

    // MARK: Supper

    static let kitchen = Kitchen(
        vessels: [["clay.2"], ["clay.3"], ["clay.4"], ["clay.5"], ["clay.6", "clay.7", "clay.8"]],
        tastes: [
            (3...9).map { ItemID("bake.\($0)") },
            (1...5).map { ItemID("berry.\($0)") },
            (2...7).map { ItemID("green.\($0)") },
            (8...12).map { ItemID("green.\($0)") },
            (1...6).map { ItemID("bloom.\($0)") },
        ],
        table: "ktable", bag: "bag.1", pause: 300, sunshine: 30, sunshineForNew: 40
    )

    /// Cup, bowl, plates, jug and teapot with bread, berries, herbs, lemon and flowers.
    public static let dishes = [
        "Tea with a dunked bun", "Berry tea", "Mint tea", "Hot lemon", "Chamomile tea",
        "Bread soup", "Cold berry soup", "Green borsch", "Lemon broth", "Rose-petal jam",
        "Very tall sandwiches", "Berry varenyky", "Deruny with herbs", "Lemon pancakes", "A salad with petals in it",
        "Honey milk and a bun", "Uzvar", "Cucumber water", "Lemonade", "Elderflower water",
        "Tea and the good buns", "Raspberry-leaf tea", "Mountain-herb tea", "The big lemon tea", "Linden tea",
    ]

    // MARK: Wallpapers and floors

    public static let wallNames = ["Warm plaster", "Little sprigs", "Wide stripes", "Polka dots", "Meadow", "Night sky", "Gingham"]
    public static let floorNames = ["Honey boards", "Dark oak", "Checkered tiles", "Herringbone", "Painted boards", "Terracotta"]

    // MARK: The starting board

    /// `.` free, `name` a free item, `(name)` wrapped, `[name]` in a box, `[]` an empty box. The upper rows belong to rooms that come later.
    static let start: [StartCell] = layout("""
    [wood.8]  [bloom.6] []        [green.7] [parcel.3] [bloom.5] [party.5]
    [toy.5]   []        [wool.5]  [parcel.2] [light.6] [toy.4]  [cloth.6]
    [paper.5] [wool.6]  [curio.5] []        [cloth.7] [parcel.2] [wood.7]
    [clay.4]  [wood.6]  [parcel.1] [clay.5] [light.5] []        [clay.3]
    [wood.4]  [cloth.5] [parcel.1] [cloth.4] [wood.5] []        [cloth.4]
    [cloth.4] (wood.3)  (cloth.2) cloth.1   (wood.2)  (cloth.3) [wood.4]
    [wood.4]  (wood.1)  sew.4     .         bench.4   (cloth.1) [parcel.1]
    []        (cloth.2) .         .         .         (wood.2)  [cloth.4]
    [parcel.1] [wood.3] (wood.2)  wood.1    (cloth.2) [cloth.3] []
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
