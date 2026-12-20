import HearthCore

/// Every chain in the game. Order here is the order in the album.
enum Chains {
    static let all: [Chain] = makeable + producers + special

    // MARK: Things the family wants. Levels above `top` are drawn and named, and wait for rules that lead to them.

    static let makeable: [Chain] = [
        Chain("cloth", "Cloth", top: 8, [
            .init("Button", "Always the last one you need."),
            .init("Thread spool", "Somewhere in there is an end."),
            .init("Fabric scrap", "Too small to use, too nice to throw out."),
            .init("Folded cloth", "Ironed. Once."),
            .init("Cushion", "Karate chop optional."),
            .init("Blanket", "Legally belongs to whoever is under it."),
            .init("Woven rug", "Holds the whole room together."),
            .init("Patchwork quilt", "Every square remembers something."),
            .init("Hammock", "Room for one and a half."),
            .init("Canopy", "A room inside the room."),
            .init("Tapestry", "The whole family, in thread."),
            .init("Story quilt", "Bring it closer, it tells better than it looks."),
        ]),
        Chain("wood", "Wood", top: 9, [
            .init("Wood chip", "Smells like a good weekend."),
            .init("Offcut", "Will definitely be useful one day."),
            .init("Plank", "Measured twice."),
            .init("Stool", "Three legs, no wobble."),
            .init("Chair", "Mostly for clothes."),
            .init("Bed frame", "Assembled with only one argument."),
            .init("Table", "Where everything ends up."),
            .init("Cabinet", "Shuts properly if you lift a little."),
            .init("Wardrobe", "Suspiciously deep."),
            .init("Four-poster bed", "Getting up was never harder."),
            .init("Winding staircase", "Goes up. Takes its time."),
            .init("Tree house", "No adults without a password."),
        ]),
        Chain("light", "Light", top: 8, [
            .init("Wax drop", "Still warm."),
            .init("Candle", "For power cuts and good moods."),
            .init("Jar light", "It used to be jam."),
            .init("Candlestick", "Feels like an old film."),
            .init("Paper lantern", "Light as a breath."),
            .init("Table lamp", "The correct kind of light."),
            .init("Floor lamp", "Stands in the corner, minds its business."),
            .init("Chandelier", "A bit much. Perfect."),
            .init("Lantern tree", "Blooms after dark."),
            .init("Stained-glass window", "Makes the floor colourful."),
            .init("Lighthouse lamp", "Nobody gets lost on the way to the kitchen."),
            .init("The little moon", "On loan. Nobody asked for it back."),
        ]),
        Chain("green", "Green things", top: 8, [
            .init("Seed", "A plant, folded up very small."),
            .init("Sprout", "Two leaves and a lot of hope."),
            .init("Seedling", "Please don't lean."),
            .init("Herb pot", "Smells like dinner."),
            .init("Fern", "Thrives on being ignored."),
            .init("Hanging plant", "Waves when the window's open."),
            .init("Berry bush", "Tap it for berries.", .bundle(drops: DropTable([("berry.1", 75), ("berry.2", 25)]), count: 8, leaves: "green.4")),
            .init("Lemon tree", "Three lemons! Nobody touch them."),
            .init("Topiary cat", "Holds still, unlike the other one."),
            .init("Vine arbour", "Shade you can eat."),
            .init("Winter garden", "July, with a door."),
            .init("Old apple tree", "Somebody planted it and hoped."),
        ]),
        Chain("clay", "Crockery", top: 8, [
            .init("Teaspoon", "There were six."),
            .init("Cup", "The good one."),
            .init("Bowl", "Soup-shaped."),
            .init("Stack of plates", "Do not breathe."),
            .init("Milk jug", "Looks like it has opinions."),
            .init("Teapot", "Short and stout, as advertised."),
            .init("Tea set", "Matching! Finally."),
            .init("Soup tureen", "For when everybody comes."),
            .init("Cake stand", "Three floors, no stairs."),
            .init("Painted vase", "Mallow and swallows, done by hand."),
            .init("Dinner service", "Sixty pieces. Fifty-nine, sorry."),
            .init("Tiled stove", "Every tile is a different story."),
        ]),
        Chain("bake", "Baking", top: 8, [
            .init("Flour", "Now it's on everything."),
            .init("Dough", "Resting. Don't disturb."),
            .init("Bun", "Gone before it cools."),
            .init("Loaf", "The crust belongs to the cook."),
            .init("Plaited bread", "Took three tries."),
            .init("Pie", "The window sill is a trap."),
            .init("Layer cake", "Leaning, but proudly."),
            .init("Party cake", "Make a wish."),
            .init("Gingerbread house", "Already missing a window."),
            .init("Cream-puff tower", "Engineering, but edible."),
            .init("Three-storey cake", "Please mind the step."),
            .init("Korovai", "Braids, birds and the whole village's best wishes."),
        ]),
        Chain("wool", "Wool", top: 7, [
            .init("Fluff", "Possibly the cat's."),
            .init("Yarn ball", "Definitely the cat's."),
            .init("Booties", "Smaller than your thumb."),
            .init("Mittens", "Joined by a string, so there are always two."),
            .init("Scarf", "Got a little carried away."),
            .init("Jumper", "Itchy with love."),
            .init("Knitted throw", "A whole winter of evenings."),
            .init("Knitted cushion", "Hugs back."),
            .init("Cable cardigan", "Pockets for everything small."),
            .init("Matching jumpers", "One pattern for everybody. The cat agreed."),
        ]),
        Chain("toy", "Toys", top: 8, [
            .init("Bead", "Not for eating."),
            .init("Rattle", "You'll hear it in your sleep."),
            .init("Blocks", "Best thrown."),
            .init("Spinning top", "One more time!"),
            .init("Teddy", "Knows all the secrets."),
            .init("Toy train", "Always on time."),
            .init("Rocking horse", "Fastest in the house."),
            .init("Dollhouse", "A tiny family lives there. They want a lamp."),
            .init("Puppet theatre", "Tonight: the sock and the spoon."),
            .init("Toy village", "The train finally has somewhere to go."),
        ]),
        Chain("paper", "Paper", top: 6, [
            .init("Loose page", "Page 47. Of what?"),
            .init("Notebook", "First page neat, the rest honest."),
            .init("Book", "One more chapter."),
            .init("Book stack", "Also a bedside table."),
            .init("Book crate", "Heavier than it looks."),
            .init("Bookcase", "Sorted by feeling."),
            .init("Reading corner", "Sit down for a minute. See you at midnight."),
            .init("Little library", "The ladder is for show. And for the cat."),
        ]),
        Chain("curio", "Curiosities", top: 8, [
            .init("Old key", "Opens something. Probably."),
            .init("Postcard", "'Weather lovely, miss you.'"),
            .init("Pocket watch", "Right twice a day."),
            .init("Camera", "There's still film in it."),
            .init("Music box", "Plays it slightly wrong."),
            .init("Gramophone", "Dust is part of the sound."),
            .init("Tall clock", "Clears its throat before it chimes."),
            .init("Telescope", "The moon is closer than the shop."),
            .init("Globe", "Spin it and pack."),
            .init("Orrery", "All the planets, and they get along."),
        ]),
        Chain("bloom", "Flowers", top: 8, [
            .init("Petal", "She loves me."),
            .init("Daisy", "The friendliest flower."),
            .init("Posy", "Picked on the way home."),
            .init("Bouquet", "For no reason at all."),
            .init("Flower basket", "Please don't count the bees."),
            .init("Rose bush", "Look, don't hug."),
            .init("Flower arch", "Walk through it twice."),
            .init("Flower cart", "The whole market in one go."),
            .init("Flower clock", "Always a little past spring."),
            .init("Rose pavilion", "For tea, secrets and naps."),
        ]),
        Chain("party", "Party things", top: 7, [
            .init("Paper strip", "Humble beginnings."),
            .init("Paper chain", "One link for every guest."),
            .init("Balloon", "Hold on tight."),
            .init("Bunting", "Makes any wall a celebration."),
            .init("Fairy lights", "Untangled! A miracle."),
            .init("Pile of presents", "Shake gently."),
            .init("Little carousel", "Slightly over budget."),
            .init("Little stage", "The curtain sticks. That's part of the show."),
        ]),
        Chain("berry", "Berries", [
            .init("Berry", "One for me."),
            .init("Handful of berries", "None for you."),
            .init("Bowl of berries", "Evidence on every finger."),
            .init("Jar of jam", "Summer, with a lid."),
            .init("Berry tart", "Sharing is suggested."),
        ]),
    ]

    // MARK: Producers. Three loose pieces, then eight looks that work.

    private static func producer(
        _ id: ChainID, _ name: String, pieces: [(String, String)], looks: [(String, String)],
        makes main: ChainID, and second: ChainID? = nil
    ) -> Chain {
        // Weights of tiers 1 to 6 in each look. Every look roughly cuts the cost of big items by a third.
        let odds: [[Double]] = [
            [84, 11], [64, 25, 6], [46, 31, 18], [30, 31, 25, 9], [18, 27, 30, 20], [10, 22, 32, 24, 7], [4, 16, 30, 28, 17], [0, 12, 27, 30, 20, 6],
        ]
        let capacity = [36, 44, 54, 66, 80, 96, 114, 134]
        let rest = [120.0, 140, 160, 180, 200, 220, 240, 260]
        let working: [Chain.Step] = looks.enumerated().map { level, look in
            var drops: [(ItemID, Double)] = []
            for (i, weight) in odds[level].enumerated() where weight > 0 {
                if let second, level > 0 {
                    drops.append((ItemID("\(main).\(i + 1)"), weight * 0.58))
                    drops.append((ItemID("\(second).\(i + 1)"), weight * 0.42))
                } else {
                    drops.append((ItemID("\(main).\(i + 1)"), weight))
                }
            }
            drops.append((ItemID("\(id).1"), 4))
            return .init(look.0, look.1, .producer(drops: DropTable(drops), capacity: capacity[level], rest: rest[level]))
        }
        return Chain(id, name, pieces.map { .init($0.0, $0.1) } + working)
    }

    static let producers: [Chain] = [
        producer("sew", "Sewing basket",
                 pieces: [("Safety pin", "Temporary. Since spring."), ("Tape measure", "Rounds up, out of kindness."), ("Bare basket", "Echoes.")],
                 looks: [("Sewing basket", "Full of buttons and intentions."), ("Lined basket", "Now with pockets."), ("Sewing box", "It folds out. And out."), ("Sewing cabinet", "Organised by someone else."), ("Sewing machine", "Hums when it's happy."), ("Sewing table", "Room for elbows."), ("Tailor's corner", "The dummy is judging you. Kindly."), ("Little atelier", "People ask who made it.")],
                 makes: "cloth", and: "wool"),
        producer("bench", "Workbench",
                 pieces: [("Hand saw", "Goes back and forth about everything."), ("Mallet", "For gentle persuasion."), ("Sawhorse", "Doesn't need feeding.")],
                 looks: [("Workbench", "Every mark is a lesson."), ("Good workbench", "With a vice. The helpful kind."), ("Tool wall", "Everything has an outline."), ("Workshop", "Do not tidy."), ("Master's workshop", "Sawdust of the finest quality."), ("Joiner's shed", "The radio only gets one station."), ("Timber yard", "Smells like a forest with plans."), ("Old sawmill", "The wheel turns, the stream hums.")],
                 makes: "wood", and: "toy"),
        producer("pot", "Wax pot",
                 pieces: [("Wick", "The important bit."), ("Beeswax", "Smells like summer."), ("Little tin", "Dented in a nice way.")],
                 looks: [("Wax pot", "Keep stirring."), ("Copper pot", "Warms evenly."), ("Candle kitchen", "Everything smells of honey."), ("Lamp shop", "Open late."), ("Light workshop", "Never dark in here."), ("Glass studio", "Please don't clap."), ("Lantern house", "Moths write good reviews."), ("The great candle", "You may wish. Please don't blow.")],
                 makes: "light"),
        producer("hutch", "Crockery crate",
                 pieces: [("Straw", "So nothing breaks."), ("Rope handle", "Two knots you can trust."), ("Small crate", "This way up. Or not.")],
                 looks: [("Crockery crate", "Clinks when you walk."), ("Packed crate", "Survived the move."), ("Kitchen hutch", "Smells faintly of tea."), ("Pantry dresser", "Top shelf is for show."), ("Grand dresser", "Dinner for twenty, if needed."), ("Potter's wheel", "Round and round, then suddenly a cup."), ("Pottery", "The kiln is the warmest seat."), ("Porcelain house", "Walk slowly.")],
                 makes: "clay"),
        producer("oven", "Oven",
                 pieces: [("Match", "One spark."), ("Firewood", "Split, stacked, sat on."), ("Brick pile", "Nearly an oven.")],
                 looks: [("Little oven", "Burns the left side."), ("Brick oven", "Burns neither side."), ("Baker's oven", "Up before everyone."), ("Big baker's oven", "The street knows."), ("Village oven", "People bring bowls."), ("Corner bakery", "The bell rings all morning."), ("Bakery with a tower", "You can see the steam from the bus."), ("The good bakery", "There is always a queue. A happy one.")],
                 makes: "bake"),
        producer("can", "Watering can",
                 pieces: [("Sprinkler", "Rain, but polite."), ("Garden tap", "Drips in three-four time."), ("Tin bucket", "Sings when it rains.")],
                 looks: [("Watering can", "Aims for the roots, hits the socks."), ("Painted can", "Has daisies on it."), ("Potting bench", "Earth everywhere."), ("Cold frame", "A very small greenhouse."), ("Greenhouse", "Weather included."), ("Garden shed", "The rake has a name."), ("Nursery garden", "Everything here is somebody's baby."), ("Botanical garden", "Bring a hat.")],
                 makes: "green", and: "bloom"),
        producer("trunk", "Old trunk",
                 pieces: [("Luggage tag", "To: home."), ("Leather strap", "One buckle left."), ("Little suitcase", "Mostly socks.")],
                 looks: [("Old trunk", "Sighs when opened."), ("Travel trunk", "Stickers from everywhere."), ("Cedar chest", "Nothing in here has moths."), ("Collector's chest", "Everything has a label."), ("Captain's chest", "No treasure. Better."), ("Cabinet of wonders", "Ask about the third drawer."), ("Antique shop", "The owner is asleep in the window."), ("Little museum", "You may touch.")],
                 makes: "curio", and: "paper"),
        producer("fun", "Party box",
                 pieces: [("Party hat", "Suits everybody. Even the cat."), ("Party popper", "Close your eyes. Now pull."), ("Craft tin", "Glitter, forever.")],
                 looks: [("Party box", "Something inside is jingling."), ("Striped party box", "Definitely jingling."), ("Party trunk", "Ready for anything."), ("Party cart", "Rolls up to the gate."), ("Festival wagon", "The whole street heard it."), ("Party tent", "The band is tuning."), ("Little fair", "One more round."), ("Grand fair", "Lights as far as the bridge.")],
                 makes: "party"),
    ]

    // MARK: Special

    private static let smallThings: [(ItemID, Double)] = [
        ("?plain.2", 26), ("?plain.3", 16), ("?part.1", 22), ("coin.1", 16), ("sun.1", 12), ("star.1", 8),
    ]
    private static let goodThings: [(ItemID, Double)] = [
        ("?plain.3", 22), ("?plain.4", 12), ("?part.1", 22), ("?part.2", 12), ("coin.2", 12), ("sun.1", 10), ("star.1", 6), ("gem.1", 4),
    ]
    private static let greatThings: [(ItemID, Double)] = [
        ("?plain.4", 22), ("?plain.5", 8), ("?part.2", 24), ("?part.3", 6), ("coin.3", 12), ("sun.2", 12), ("star.2", 8), ("gem.1", 6), ("joker.1", 1.5), ("scissors.1", 1.5),
    ]
    private static let grandThings: [(ItemID, Double)] = [
        ("?plain.5", 22), ("?plain.6", 6), ("?part.2", 20), ("?part.3", 16), ("coin.3", 10), ("sun.3", 8), ("star.3", 6), ("gem.2", 7), ("joker.1", 3), ("scissors.1", 2), ("glass.1", 2),
    ]

    static let special: [Chain] = [
        Chain("coin", "Coins", special: true, [
            .init("Coin", "Tap to pocket it.", .currency(.coins, 2)),
            .init("A few coins", "Tap to pocket them.", .currency(.coins, 6)),
            .init("Coin purse", "Tap to pocket it.", .currency(.coins, 15)),
            .init("Jar of coins", "The holiday jar.", .currency(.coins, 36)),
            .init("Treasure tin", "The big holiday jar.", .currency(.coins, 85)),
        ]),
        Chain("sun", "Sunshine", special: true, [
            .init("Sunbeam", "Tap for sunshine.", .currency(.energy, 5)),
            .init("Sun patch", "The cat was here first.", .currency(.energy, 12)),
            .init("Jar of sunshine", "For a rainy day.", .currency(.energy, 28)),
            .init("Little sun", "Warm all over.", .currency(.energy, 65)),
        ]),
        Chain("gem", "Dewdrops", special: true, [
            .init("Dewdrop", "Tap to keep it.", .currency(.gems, 1)),
            .init("Two dewdrops", "Tap to keep them.", .currency(.gems, 3)),
            .init("Dewy leaf", "Collected before breakfast.", .currency(.gems, 7)),
            .init("Dewdrop crown", "The whole morning in one place.", .currency(.gems, 16)),
        ]),
        Chain("star", "Stars", special: true, [
            .init("Little star", "Tap for experience.", .currency(.xp, 3)),
            .init("Star", "Tap for experience.", .currency(.xp, 8)),
            .init("Bright star", "Tap for experience.", .currency(.xp, 20)),
            .init("Falling star", "Quick, a wish.", .currency(.xp, 50)),
        ]),
        Chain("parcel", "Parcels", special: true, [
            .init("Small parcel", "Tap to start unwrapping.", .parcel(drops: DropTable(smallThings), count: 5, wait: 20)),
            .init("Parcel", "String first, then paper.", .parcel(drops: DropTable(goodThings), count: 7, wait: 120)),
            .init("Big parcel", "It didn't fit through the door.", .parcel(drops: DropTable(greatThings), count: 9, wait: 420)),
            .init("Grand parcel", "The postman stayed to watch.", .parcel(drops: DropTable(grandThings), count: 12, wait: 900)),
        ]),
        Chain("joker", "Rainbow thread", special: true, [.init("Rainbow thread", "Drag it onto any item to raise it a level.", .booster(.joker))]),
        Chain("scissors", "Scissors", special: true, [.init("Scissors", "Drag them onto an item to cut it into two smaller ones.", .booster(.scissors))]),
        Chain("glass", "Hourglass", special: true, [.init("Hourglass", "Tap it: everything that was resting wakes up.", .booster(.hourglass))]),
        Chain("ladybug", "Ladybug jar", special: true, [.init("Ladybug jar", "Tap it for a Lucky Minute.", .booster(.luckyJar))]),
    ]
}
