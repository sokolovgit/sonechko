import HearthCore

public extension PersonID {
    static let a: PersonID = "a"
    static let b: PersonID = "b"
    static let cat: PersonID = "cat"
    static let child: PersonID = "child"
    static let gran: PersonID = "gran"
}

/// Three parts of three projects each. A chapter has its own six families at most. They may join one part later, but none leaves before the chapter ends.
enum Chapters {
    private static func p(
        _ id: ProjectID, _ title: String, _ who: PersonID, _ needs: [ItemID], after: [ProjectID] = [],
        coins: Int, xp: Int, _ items: [ItemID] = [], teaches: Trick? = nil
    ) -> Project {
        Project(id, title, by: who, needs: needs, after: after, reward: Reward(coins: coins, xp: xp, items: items), teaches: teaches)
    }

    /// From the last part of the kitchen on, every part brings something to sew.
    private static let paper: [ItemID] = ["pattern.1"]
    private static let kitchen: [ChainID] = ["cloth", "wood", "light", "clay", "green", "bake"]
    private static let nursery: [ChainID] = ["cloth", "wool", "wood", "toy", "light"]
    private static let attic: [ChainID] = ["cloth", "wool", "wood", "light", "curio", "paper"]
    private static let garden: [ChainID] = ["wood", "green", "berry", "bloom", "bake", "party"]

    static let all: [Chapter] = [
        Chapter("one", "The One Room", reward: Reward(coins: 150, energy: 100, items: ["parcel.3"], boosters: [.paws]), parts: [
            Part(["cloth", "wood"], [
                p("curtains", "Curtains, urgently", .b, ["cloth.3"], coins: 10, xp: 8, ["parcel.1"]),
                p("shelf", "A shelf for the kettle", .a, ["wood.4"], after: ["curtains"], coins: 12, xp: 10, ["?part"]),
                p("table", "Not eating off a box", .a, ["wood.5", "cloth.5"], after: ["shelf"], coins: 25, xp: 22, ["parcel.1"]),
            ]),
            Part(["cloth", "wood", "light"], arrives: ["pot.4"], [
                p("jar", "Something to read by", .b, ["light.4"], coins: 15, xp: 14, ["parcel.1"]),
                p("bed", "A real bed", .b, ["wood.6", "cloth.7"], after: ["jar"], coins: 45, xp: 42, ["parcel.2"]),
                p("rug", "Warm toes", .b, ["cloth.7"], after: ["jar"], coins: 35, xp: 32, ["?part"]),
            ]),
            Part(["cloth", "wood", "light"], [
                p("pictures", "The picture wall", .a, ["wood.6", "light.5"], coins: 30, xp: 28, ["?part"]),
                p("stove", "The little stove", .a, ["light.7", "wood.6"], coins: 50, xp: 45, ["parcel.2"]),
                p("armchair", "The armchair", .b, ["cloth.7", "wood.7", "light.6"], after: ["pictures", "stove"], coins: 80, xp: 70, ["parcel.2"]),
            ]),
        ]),
        Chapter("two", "The Kitchen", reward: Reward(coins: 250, energy: 100, items: ["parcel.3"], boosters: [.paws]), parts: [
            Part(["cloth", "wood", "light", "clay"], arrives: ["hutch.4"], [
                p("sink", "Water, indoors!", .a, ["clay.7", "wood.7"], coins: 40, xp: 40, ["parcel.1"]),
                p("cooker", "The big cooker", .b, ["wood.8", "light.8", "clay.6"], after: ["sink"], coins: 50, xp: 48, ["parcel.2"]),
                p("catbed", "Somebody moved in", .cat, ["cloth.8", "wood.7"], after: ["sink"], coins: 45, xp: 45, ["parcel.2"], teaches: .catBox("box.1")),
            ]),
            Part(kitchen, arrives: ["oven.4", "can.4"], [
                p("herbs", "Herbs on the sill", .b, ["green.6", "clay.7", "wood.7"], coins: 45, xp: 45, ["parcel.2"]),
                p("dresser", "Cupboard for the cups", .a, ["wood.9", "clay.7", "clay.6"], coins: 75, xp: 70, ["parcel.2"]),
                p("pendant", "Light over the table", .a, ["light.9", "clay.7"], after: ["dresser"], coins: 65, xp: 62, ["parcel.2"]),
            ]),
            Part(kitchen, brings: paper, [
                p("ktable", "Room for four", .b, ["wood.8", "wood.7", "cloth.8", "bake.7"], coins: 90, xp: 85, ["parcel.2"]),
                p("teacorner", "The tea corner", .b, ["clay.8", "bake.8", "green.7"], coins: 85, xp: 80, ["parcel.2"]),
                p("larder", "Full shelves", .a, ["bake.9", "green.7", "wood.9", "clay.8"], after: ["ktable", "teacorner"], coins: 130, xp: 120, ["parcel.3"]),
            ]),
        ]),
        Chapter("three", "The Nursery", reward: Reward(coins: 400, energy: 100, items: ["parcel.4"], boosters: [.paws]), parts: [
            Part(nursery, arrives: ["sew.6", "bench.6"], brings: paper, [
                p("wallpaper", "Not beige", .b, ["cloth.9", "light.8", "wood.7"], coins: 70, xp: 75, ["parcel.2"]),
                p("cot", "The cot", .a, ["wood.10", "wool.7", "cloth.8"], after: ["wallpaper"], coins: 95, xp: 100, ["parcel.2"]),
                p("mobile", "Something to look at", .b, ["toy.7", "light.9", "wool.6"], after: ["wallpaper"], coins: 70, xp: 75, ["parcel.2"]),
            ]),
            Part(nursery, brings: paper, [
                p("rocker", "The rocking chair", .a, ["wood.10", "wool.8", "cloth.8"], coins: 110, xp: 115, ["parcel.2"]),
                p("changing", "Operations table", .b, ["wood.9", "cloth.10", "toy.6"], coins: 110, xp: 115, ["parcel.2"]),
                p("playmat", "A soft landing", .cat, ["wool.9", "cloth.9", "toy.6"], after: ["rocker"], coins: 115, xp: 120, ["parcel.2"], teaches: .train("toy.6")),
            ]),
            Part(nursery, brings: paper, [
                p("toyshelf", "Home for the toys", .a, ["toy.8", "wood.10", "wool.7"], coins: 150, xp: 155, ["parcel.3"]),
                p("nightlight", "The moon lamp", .child, ["light.10", "toy.7", "cloth.9"], coins: 130, xp: 135, ["parcel.2"], teaches: .passesOn("light", from: 4)),
                p("horse", "The fastest horse", .child, ["wood.10", "toy.8", "toy.9", "wool.9"], after: ["toyshelf", "nightlight"], coins: 230, xp: 230, ["parcel.3"]),
            ]),
        ]),
        Chapter("four", "The Attic", reward: Reward(coins: 600, energy: 100, items: ["parcel.4"], boosters: [.paws]), parts: [
            Part(attic, arrives: ["trunk.6"], brings: paper, [
                p("attbed", "Under the roof", .gran, ["wood.10", "cloth.10", "wool.8", "light.8"], coins: 160, xp: 170, ["parcel.2"]),
                p("windowseat", "Best seat in the house", .gran, ["wood.10", "cloth.11", "wool.8"], after: ["attbed"], coins: 170, xp: 180, ["parcel.2"]),
                p("bookcase", "Forty boxes of books", .a, ["wood.11", "paper.6", "paper.7"], after: ["attbed"], coins: 180, xp: 190, ["parcel.3"]),
            ]),
            Part(attic, brings: paper, [
                p("hearth", "A fire upstairs", .b, ["light.10", "curio.7", "wood.10"], coins: 160, xp: 170, ["parcel.2"]),
                p("desk", "The letter desk", .gran, ["wood.10", "paper.7", "light.9", "curio.6"], coins: 190, xp: 200, ["parcel.2"]),
                p("gramophone", "Dancing, obviously", .gran, ["curio.7", "curio.8", "wood.10", "cloth.10"], after: ["hearth"], coins: 210, xp: 220, ["parcel.3"]),
            ]),
            Part(attic, brings: paper, [
                p("clock", "The clock that coughs", .child, ["curio.9", "wood.11"], coins: 260, xp: 270, ["parcel.3"], teaches: .strikes("curio.7")),
                p("wingchair", "The story chair", .child, ["wool.9", "cloth.11", "paper.7"], coins: 250, xp: 260, ["parcel.3"]),
                p("telescope", "Closer to the moon", .gran, ["curio.8", "curio.9", "light.11", "paper.7"], after: ["clock", "wingchair"], coins: 360, xp: 380, ["parcel.4"]),
            ]),
        ]),
        Chapter("five", "The Garden", reward: Reward(coins: 1000, energy: 200, items: ["parcel.4", "parcel.4"], boosters: [.paws, .jar]), parts: [
            Part(garden, arrives: ["fun.7", "can.7", "oven.6"], brings: paper, [
                p("gate", "A gate that closes", .a, ["wood.11", "bloom.8"], coins: 190, xp: 200, ["parcel.2"]),
                p("beds", "Flower beds", .b, ["bloom.9", "green.10", "wood.9"], after: ["gate"], coins: 190, xp: 200, ["parcel.2"]),
                p("gbench", "A bench for two", .b, ["wood.11", "bloom.8", "party.6"], after: ["gate"], coins: 210, xp: 220, ["parcel.3"]),
            ]),
            Part(garden, brings: paper, [
                p("birdbath", "Guests with wings", .cat, ["bloom.9", "green.9", "berry.4"], coins: 200, xp: 210, ["parcel.2"]),
                p("swing", "Higher!", .child, ["wood.10", "wood.9", "party.7", "bloom.8"], coins: 240, xp: 250, ["parcel.3"]),
                p("veg", "The vegetable patch", .gran, ["green.11", "berry.4", "wood.10"], after: ["birdbath"], coins: 280, xp: 290, ["parcel.3"]),
            ]),
            Part(garden, brings: paper, [
                p("lanterns", "Lights in the trees", .a, ["party.6", "party.7", "bloom.9", "green.10"], coins: 300, xp: 310, ["parcel.3"]),
                p("longtable", "The long table", .b, ["wood.11", "wood.10", "bake.10", "green.9"], coins: 420, xp: 440, ["parcel.4"]),
                p("feast", "Everyone's here", .a, ["bake.11", "bloom.9", "party.7", "berry.4"], after: ["lanterns", "longtable"], coins: 600, xp: 600, ["parcel.4"]),
            ]),
        ]),
    ]
}
