import HearthCore

public extension PersonID {
    static let a: PersonID = "a"
    static let b: PersonID = "b"
    static let cat: PersonID = "cat"
    static let child: PersonID = "child"
    static let gran: PersonID = "gran"
}

enum Chapters {
    private static func p(
        _ id: ProjectID, _ title: String, _ who: PersonID, _ needs: [ItemID], after: [ProjectID] = [],
        coins: Int, xp: Int, gems: Int = 0, _ items: [ItemID] = []
    ) -> Project {
        Project(id, title, by: who, needs: needs, after: after, reward: Reward(coins: coins, gems: gems, xp: xp, items: items))
    }

    static let all: [Chapter] = [
        Chapter("one", "The One Room", arrives: [], reward: Reward(coins: 150, gems: 15, energy: 100, items: ["parcel.3", "ladybug.1"]), projects: [
            p("curtains", "Curtains, urgently", .b, ["cloth.3"], coins: 10, xp: 8, ["parcel.1"]),
            p("shelf", "A shelf for the kettle", .a, ["wood.4"], after: ["curtains"], coins: 12, xp: 10, ["pot.4"]),
            p("jar", "Something to read by", .b, ["light.4"], after: ["shelf"], coins: 15, xp: 14, ["parcel.1"]),
            p("table", "Not eating off a box", .a, ["wood.5", "cloth.5"], after: ["shelf"], coins: 25, xp: 22, ["sun.2"]),
            p("bed", "A real bed", .b, ["wood.6", "cloth.7"], after: ["table"], coins: 45, xp: 42, gems: 2, ["parcel.2"]),
            p("pictures", "The picture wall", .a, ["wood.6", "light.5"], after: ["jar"], coins: 30, xp: 28, ["?part.2"]),
            p("rug", "Warm toes", .b, ["cloth.7"], after: ["jar"], coins: 35, xp: 32, ["sun.2"]),
            p("stove", "The little stove", .a, ["light.7", "wood.6"], after: ["pictures", "rug"], coins: 50, xp: 45, gems: 2, ["parcel.2"]),
            p("armchair", "The armchair", .b, ["cloth.7", "wood.7", "light.6"], after: ["bed", "stove"], coins: 80, xp: 70, gems: 4, ["parcel.2"]),
        ]),
        Chapter("two", "The Kitchen", arrives: ["hutch.4", "can.4"], reward: Reward(coins: 250, gems: 20, energy: 100, items: ["parcel.3", "ladybug.1"]), projects: [
            p("sink", "Water, indoors!", .a, ["clay.7", "wood.7"], coins: 40, xp: 40, ["parcel.1"]),
            p("cooker", "The big cooker", .b, ["wood.8", "light.8"], after: ["sink"], coins: 50, xp: 48, ["oven.4"]),
            p("catbed", "Somebody moved in", .cat, ["cloth.8", "wood.6"], after: ["sink"], coins: 45, xp: 45, ["sun.2"]),
            p("dresser", "Cupboard for the cups", .a, ["wood.9", "clay.7"], after: ["cooker"], coins: 75, xp: 70, gems: 2, ["parcel.2"]),
            p("herbs", "Herbs on the sill", .b, ["green.6", "clay.6"], after: ["cooker"], coins: 45, xp: 45, ["?part.2"]),
            p("pendant", "Light over the table", .a, ["light.8", "clay.7"], after: ["dresser"], coins: 65, xp: 62, ["sun.2"]),
            p("ktable", "Room for four", .b, ["wood.8", "wood.6", "cloth.7", "bake.7"], after: ["dresser", "catbed"], coins: 90, xp: 85, gems: 2, ["parcel.2"]),
            p("teacorner", "The tea corner", .b, ["clay.8", "bake.7"], after: ["herbs"], coins: 85, xp: 80, gems: 2, ["scissors.1"]),
            p("larder", "Full shelves", .a, ["bake.8", "green.6", "wood.8", "clay.8"], after: ["ktable", "teacorner", "pendant"], coins: 130, xp: 120, gems: 5, ["parcel.3"]),
        ]),
        Chapter("three", "The Nursery", arrives: ["sew.5", "bench.5"], reward: Reward(coins: 400, gems: 25, energy: 100, items: ["parcel.4", "ladybug.1"]), projects: [
            p("wallpaper", "Not beige", .b, ["cloth.8", "green.6"], coins: 70, xp: 75, ["parcel.2"]),
            p("cot", "The cot", .a, ["wood.9", "wool.6"], after: ["wallpaper"], coins: 95, xp: 100, gems: 2, ["sun.3"]),
            p("mobile", "Something to look at", .b, ["toy.6", "light.8", "wool.5"], after: ["wallpaper"], coins: 70, xp: 75, ["?part.2"]),
            p("rocker", "The rocking chair", .a, ["wood.9", "wool.6", "cloth.7"], after: ["cot"], coins: 110, xp: 115, gems: 2, ["parcel.2"]),
            p("changing", "Operations table", .b, ["wood.9", "clay.8", "cloth.8"], after: ["cot"], coins: 110, xp: 115, ["glass.1"]),
            p("playmat", "A soft landing", .cat, ["wool.7", "cloth.8"], after: ["mobile"], coins: 115, xp: 120, gems: 2, ["parcel.2"]),
            p("toyshelf", "Home for the toys", .a, ["toy.7", "wood.9"], after: ["rocker", "playmat"], coins: 150, xp: 155, gems: 3, ["joker.1"]),
            p("nightlight", "The moon lamp", .child, ["light.8", "toy.7"], after: ["changing", "playmat"], coins: 130, xp: 135, gems: 2, ["sun.3"]),
            p("horse", "The fastest horse", .child, ["toy.8", "wool.7", "wood.9"], after: ["toyshelf", "nightlight"], coins: 230, xp: 230, gems: 6, ["parcel.3"]),
        ]),
        Chapter("four", "The Attic", arrives: ["trunk.5"], reward: Reward(coins: 600, gems: 30, energy: 100, items: ["parcel.4", "ladybug.1"]), projects: [
            p("attbed", "Under the roof", .gran, ["wood.9", "cloth.8", "wool.7"], coins: 160, xp: 170, gems: 2, ["parcel.2"]),
            p("windowseat", "Best seat in the house", .gran, ["wood.9", "cloth.8", "cloth.8"], after: ["attbed"], coins: 170, xp: 180, ["sun.3"]),
            p("bookcase", "Forty boxes of books", .a, ["paper.6", "paper.6", "wood.9"], after: ["attbed"], coins: 180, xp: 190, gems: 3, ["parcel.3"]),
            p("hearth", "A fire upstairs", .b, ["light.8", "curio.7", "wood.9"], after: ["windowseat"], coins: 160, xp: 170, gems: 2, ["?part.3"]),
            p("desk", "The letter desk", .gran, ["paper.6", "paper.5", "wood.9"], after: ["bookcase"], coins: 190, xp: 200, gems: 2, ["sun.3"]),
            p("gramophone", "Dancing, obviously", .gran, ["curio.8", "wood.9"], after: ["hearth"], coins: 210, xp: 220, gems: 3, ["parcel.3"]),
            p("clock", "The clock that coughs", .child, ["curio.8", "curio.7", "clay.8"], after: ["gramophone", "desk"], coins: 260, xp: 270, gems: 3, ["joker.1"]),
            p("wingchair", "The story chair", .child, ["wool.7", "wood.9", "toy.8"], after: ["desk", "hearth"], coins: 250, xp: 260, gems: 3, ["parcel.3"]),
            p("telescope", "Closer to the moon", .gran, ["curio.8", "curio.8", "paper.6"], after: ["clock", "wingchair"], coins: 360, xp: 380, gems: 8, ["parcel.4"]),
        ]),
        Chapter("five", "The Garden", arrives: ["can.6", "fun.4"], reward: Reward(coins: 1000, gems: 60, energy: 200, items: ["parcel.4", "parcel.4", "ladybug.1"]), projects: [
            p("gate", "A gate that closes", .a, ["wood.9", "bloom.7"], coins: 190, xp: 200, gems: 2, ["parcel.2"]),
            p("beds", "Flower beds", .b, ["bloom.8", "green.6", "green.6"], after: ["gate"], coins: 190, xp: 200, ["sun.3"]),
            p("gbench", "A bench for two", .b, ["wood.9", "cloth.8", "bloom.6"], after: ["gate"], coins: 210, xp: 220, gems: 3, ["parcel.3"]),
            p("birdbath", "Guests with wings", .cat, ["clay.8", "clay.8", "bloom.7"], after: ["beds"], coins: 200, xp: 210, gems: 2, ["?part.3"]),
            p("swing", "Higher!", .child, ["wood.9", "toy.8", "party.6"], after: ["gbench"], coins: 240, xp: 250, gems: 3, ["parcel.3"]),
            p("veg", "The vegetable patch", .gran, ["green.8", "berry.5", "wood.8"], after: ["beds"], coins: 280, xp: 290, gems: 3, ["sun.4"]),
            p("lanterns", "Lights in the trees", .a, ["light.8", "light.8", "party.7"], after: ["birdbath", "swing"], coins: 300, xp: 310, gems: 4, ["parcel.3"]),
            p("longtable", "The long table", .b, ["wood.9", "wood.9", "clay.8", "cloth.8"], after: ["veg", "swing"], coins: 420, xp: 440, gems: 6, ["parcel.4"]),
            p("feast", "Everyone's here", .a, ["bake.8", "bake.8", "party.7", "bloom.8"], after: ["lanterns", "longtable"], coins: 600, xp: 600, gems: 15, ["parcel.4"]),
        ]),
    ]
}
