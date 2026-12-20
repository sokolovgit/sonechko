import HearthCore

public extension PersonID {
    static let a: PersonID = "a"
    static let b: PersonID = "b"
    static let cat: PersonID = "cat"
    static let child: PersonID = "child"
    static let gran: PersonID = "gran"
}

/// Three parts of three projects each. A part names the families that are out; all others rest.
enum Chapters {
    private static func p(
        _ id: ProjectID, _ title: String, _ who: PersonID, _ needs: [ItemID], after: [ProjectID] = [],
        coins: Int, xp: Int, _ items: [ItemID] = [], teaches: Trick? = nil
    ) -> Project {
        Project(id, title, by: who, needs: needs, after: after, reward: Reward(coins: coins, xp: xp, items: items), teaches: teaches)
    }

    static let all: [Chapter] = [
        Chapter("one", "The One Room", reward: Reward(coins: 150, energy: 100, items: ["parcel.3"], boosters: [.paws]), parts: [
            Part(["cloth", "wood"], [
                p("curtains", "Curtains, urgently", .b, ["cloth.3"], coins: 10, xp: 8, ["parcel.1"], teaches: .sunnyColumn),
                p("shelf", "A shelf for the kettle", .a, ["wood.4"], after: ["curtains"], coins: 12, xp: 10, ["?part.1"]),
                p("table", "Not eating off a box", .a, ["wood.5", "cloth.5"], after: ["shelf"], coins: 25, xp: 22, ["parcel.1"]),
            ]),
            Part(["cloth", "wood", "light"], arrives: ["pot.4"], [
                p("jar", "Something to read by", .b, ["light.4"], coins: 15, xp: 14, ["parcel.1"], teaches: .passesOn("light", from: 4)),
                p("bed", "A real bed", .b, ["wood.6", "cloth.7"], after: ["jar"], coins: 45, xp: 42, ["parcel.2"]),
                p("rug", "Warm toes", .b, ["cloth.7"], after: ["jar"], coins: 35, xp: 32, ["?part.1"]),
            ]),
            Part(["cloth", "wood", "light"], [
                p("pictures", "The picture wall", .a, ["wood.6", "light.5"], coins: 30, xp: 28, ["parcel.1"]),
                p("stove", "The little stove", .a, ["light.7", "wood.6"], coins: 50, xp: 45, ["parcel.2"]),
                p("armchair", "The armchair", .b, ["cloth.7", "wood.7", "light.6"], after: ["pictures", "stove"], coins: 80, xp: 70, ["parcel.2"]),
            ]),
        ]),
        Chapter("two", "The Kitchen", reward: Reward(coins: 250, energy: 100, items: ["parcel.3"], boosters: [.paws]), parts: [
            Part(["clay", "wood", "light", "cloth"], arrives: ["hutch.4"], [
                p("sink", "Water, indoors!", .a, ["clay.7", "wood.7"], coins: 40, xp: 40, ["parcel.1"]),
                p("cooker", "The big cooker", .b, ["wood.8", "light.8"], after: ["sink"], coins: 50, xp: 48, ["parcel.2"], teaches: .rises("bake", beside: "oven")),
                p("catbed", "Somebody moved in", .cat, ["cloth.8", "wood.7"], after: ["sink"], coins: 45, xp: 45, ["parcel.2"], teaches: .catNap("cloth", from: 5)),
            ]),
            Part(["wood", "clay", "green", "light", "bake"], arrives: ["oven.4", "can.4"], [
                p("herbs", "Herbs on the sill", .b, ["green.6", "clay.7"], coins: 45, xp: 45, ["parcel.2"], teaches: .growsInLight("green")),
                p("dresser", "Cupboard for the cups", .a, ["wood.9", "clay.7"], coins: 75, xp: 70, ["parcel.2"]),
                p("pendant", "Light over the table", .a, ["light.9", "clay.7"], after: ["dresser"], coins: 65, xp: 62, ["parcel.2"]),
            ]),
            Part(["wood", "cloth", "bake", "clay", "green"], [
                p("ktable", "Room for four", .b, ["wood.8", "wood.7", "cloth.8", "bake.7"], coins: 90, xp: 85, ["parcel.2"]),
                p("teacorner", "The tea corner", .b, ["clay.9", "bake.8"], coins: 85, xp: 80, ["parcel.2"]),
                p("larder", "Full shelves", .a, ["bake.9", "green.8", "wood.8", "clay.8"], after: ["ktable", "teacorner"], coins: 130, xp: 120, ["parcel.3"]),
            ]),
        ]),
        Chapter("three", "The Nursery", reward: Reward(coins: 400, energy: 100, items: ["parcel.4"], boosters: [.paws]), parts: [
            Part(["cloth", "wool", "wood", "toy", "light"], arrives: ["sew.6", "bench.6"], [
                p("wallpaper", "Not beige", .b, ["cloth.9", "wool.6"], coins: 70, xp: 75, ["parcel.2"]),
                p("cot", "The cot", .a, ["wood.9", "wool.8"], after: ["wallpaper"], coins: 95, xp: 100, ["parcel.2"]),
                p("mobile", "Something to look at", .b, ["toy.6", "light.9", "wool.5"], after: ["wallpaper"], coins: 70, xp: 75, ["parcel.2"]),
            ]),
            Part(["wood", "wool", "cloth", "toy"], [
                p("rocker", "The rocking chair", .a, ["wood.9", "wool.7"], coins: 110, xp: 115, ["parcel.2"]),
                p("changing", "Operations table", .b, ["wood.8", "cloth.9"], coins: 110, xp: 115, ["parcel.2"]),
                p("playmat", "A soft landing", .cat, ["wool.8", "cloth.8", "toy.6"], after: ["rocker"], coins: 115, xp: 120, ["parcel.2"], teaches: .train("toy.6", becomes: "toy.4")),
            ]),
            Part(["toy", "wood", "light", "wool"], [
                p("toyshelf", "Home for the toys", .a, ["toy.8", "wood.9"], coins: 150, xp: 155, ["parcel.3"]),
                p("nightlight", "The moon lamp", .child, ["light.9", "toy.8"], coins: 130, xp: 135, ["parcel.2"]),
                p("horse", "The fastest horse", .child, ["toy.7", "toy.9", "wool.8"], after: ["toyshelf", "nightlight"], coins: 230, xp: 230, ["parcel.3"]),
            ]),
        ]),
        Chapter("four", "The Attic", reward: Reward(coins: 600, energy: 100, items: ["parcel.4"], boosters: [.paws]), parts: [
            Part(["wood", "cloth", "wool", "paper"], arrives: ["trunk.6"], [
                p("attbed", "Under the roof", .gran, ["wood.9", "cloth.9", "wool.8"], coins: 160, xp: 170, ["parcel.2"], teaches: .fuel("wool")),
                p("windowseat", "Best seat in the house", .gran, ["wood.9", "cloth.10"], after: ["attbed"], coins: 170, xp: 180, ["parcel.2"]),
                p("bookcase", "Forty boxes of books", .a, ["paper.6", "paper.7", "wood.9"], after: ["attbed"], coins: 180, xp: 190, ["parcel.3"]),
            ]),
            Part(["light", "curio", "wood", "paper"], [
                p("hearth", "A fire upstairs", .b, ["light.10", "curio.5", "wood.8"], coins: 160, xp: 170, ["parcel.2"]),
                p("desk", "The letter desk", .gran, ["paper.7", "light.8", "wood.9"], coins: 190, xp: 200, ["parcel.2"]),
                p("gramophone", "Dancing, obviously", .gran, ["curio.6", "curio.8", "wood.10"], after: ["hearth"], coins: 210, xp: 220, ["parcel.3"]),
            ]),
            Part(["curio", "wood", "paper", "wool", "clay"], [
                p("clock", "The clock that coughs", .child, ["curio.7", "clay.10"], coins: 260, xp: 270, ["parcel.3"], teaches: .strikes("curio.7")),
                p("wingchair", "The story chair", .child, ["wool.9", "wood.9", "paper.6"], coins: 250, xp: 260, ["parcel.3"]),
                p("telescope", "Closer to the moon", .gran, ["curio.8", "curio.9", "paper.7"], after: ["clock", "wingchair"], coins: 360, xp: 380, ["parcel.4"]),
            ]),
        ]),
        Chapter("five", "The Garden", reward: Reward(coins: 1000, energy: 200, items: ["parcel.4", "parcel.4"], boosters: [.paws, .jar]), parts: [
            Part(["wood", "bloom", "green", "party"], arrives: ["fun.7"], [
                p("gate", "A gate that closes", .a, ["wood.10", "bloom.7"], coins: 190, xp: 200, ["parcel.2"]),
                p("beds", "Flower beds", .b, ["bloom.8", "green.9"], after: ["gate"], coins: 190, xp: 200, ["parcel.2"], teaches: .butterflies("bloom", from: 5)),
                p("gbench", "A bench for two", .b, ["wood.10", "bloom.8"], after: ["gate"], coins: 210, xp: 220, ["parcel.3"]),
            ]),
            Part(["bloom", "green", "berry", "wood", "party"], [
                p("birdbath", "Guests with wings", .cat, ["bloom.8", "berry.3", "wood.8"], coins: 200, xp: 210, ["parcel.2"]),
                p("swing", "Higher!", .child, ["wood.9", "wood.8", "party.7"], coins: 240, xp: 250, ["parcel.3"]),
                p("veg", "The vegetable patch", .gran, ["green.9", "green.8", "berry.4"], after: ["birdbath"], coins: 280, xp: 290, ["parcel.3"]),
            ]),
            Part(["light", "party", "wood", "clay", "bake"], [
                p("lanterns", "Lights in the trees", .a, ["light.9", "light.10", "party.5"], coins: 300, xp: 310, ["parcel.3"]),
                p("longtable", "The long table", .b, ["wood.10", "clay.10"], coins: 420, xp: 440, ["parcel.4"]),
                p("feast", "Everyone's here", .a, ["bake.10", "bake.8", "party.7", "clay.9"], after: ["lanterns", "longtable"], coins: 600, xp: 600, ["parcel.4"]),
            ]),
        ]),
    ]
}
