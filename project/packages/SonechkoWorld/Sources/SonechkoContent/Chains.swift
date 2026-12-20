import HearthCore

/// Every chain in the game. Order here is the order in the album.
enum Chains {
    static let all: [Chain] = makeable + producers + special

    // MARK: Things the family wants

    static let makeable: [Chain] = [
        Chain("cloth", "Cloth", [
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
        Chain("wood", "Wood", [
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
        Chain("light", "Light", [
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
        Chain("green", "Green things", [
            .init("Seed", "A plant, folded up very small."),
            .init("Sprout", "Two leaves and a lot of hope."),
            .init("Seedling", "Please don't lean."),
            .init("Herb pot", "Smells like dinner."),
            .init("Fern", "Thrives on being ignored."),
            .init("Hanging plant", "Waves when the window's open."),
            .init("Berry bush", "Tap it for berries.", .bundle(drops: ["berry.1", "berry.1", "berry.1", "berry.2"], count: 8, leaves: "green.4")),
            .init("Lemon tree", "Three lemons! Nobody touch them."),
            .init("Topiary cat", "Holds still, unlike the other one."),
            .init("Vine arbour", "Shade you can eat."),
            .init("Winter garden", "July, with a door."),
            .init("Old apple tree", "Somebody planted it and hoped."),
        ]),
        Chain("clay", "Crockery", [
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
        Chain("bake", "Baking", [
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
        Chain("wool", "Wool", [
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
        Chain("toy", "Toys", [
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
        Chain("paper", "Paper", [
            .init("Loose page", "Page 47. Of what?"),
            .init("Notebook", "First page neat, the rest honest."),
            .init("Book", "One more chapter."),
            .init("Book stack", "Also a bedside table."),
            .init("Book crate", "Heavier than it looks."),
            .init("Bookcase", "Sorted by feeling."),
            .init("Reading corner", "Sit down for a minute. See you at midnight."),
            .init("Little library", "The ladder is for show. And for the cat."),
        ]),
        Chain("curio", "Curiosities", [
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
        Chain("bloom", "Flowers", [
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
        Chain("party", "Party things", [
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

    // MARK: Producers. Three different pieces, then eight looks that work. Each look needs all three pieces again.

    /// Chance of each level, from 1 up, that a tap gives. Every look is worth about a third more than the one before.
    private static let odds: [[Double]] = [
        [90, 10], [66, 26, 8], [48, 34, 18], [0, 62, 30, 8], [0, 40, 38, 22], [0, 0, 76, 20, 4], [0, 0, 45, 38, 17], [0, 0, 0, 80, 20],
    ]

    private static func producer(_ id: ChainID, _ name: String, makes: [ChainID], pieces: [(String, String)], looks: [(String, String)]) -> Chain {
        Chain(id, name, pieces.enumerated().map { .init($1.0, $1.1, .part($0)) } + looks.enumerated().map { i, look in
            .init(look.0, look.1, .producer(Workshop(makes: makes, odds: odds[i])))
        })
    }

    static let producers: [Chain] = [
        producer("sew", "Sewing basket", makes: ["cloth", "wool"],
                 pieces: [("Safety pin", "Temporary. Since spring."), ("Tape measure", "Rounds up, out of kindness."), ("Bare basket", "Echoes.")],
                 looks: [("Sewing basket", "Full of buttons and intentions."), ("Lined basket", "Now with pockets."), ("Sewing box", "It folds out. And out."), ("Sewing cabinet", "Organised by someone else."), ("Sewing machine", "Hums when it's happy."), ("Sewing table", "Room for elbows."), ("Tailor's corner", "The dummy is judging you. Kindly."), ("Little atelier", "People ask who made it.")]),
        producer("bench", "Workbench", makes: ["wood", "toy"],
                 pieces: [("Hand saw", "Goes back and forth about everything."), ("Mallet", "For gentle persuasion."), ("Sawhorse", "Doesn't need feeding.")],
                 looks: [("Workbench", "Every mark is a lesson."), ("Good workbench", "With a vice. The helpful kind."), ("Tool wall", "Everything has an outline."), ("Workshop", "Do not tidy."), ("Master's workshop", "Sawdust of the finest quality."), ("Joiner's shed", "The radio only gets one station."), ("Timber yard", "Smells like a forest with plans."), ("Old sawmill", "The wheel turns, the stream hums.")]),
        producer("pot", "Wax pot", makes: ["light"],
                 pieces: [("Wick", "The important bit."), ("Beeswax", "Smells like summer."), ("Little tin", "Dented in a nice way.")],
                 looks: [("Wax pot", "Keep stirring."), ("Copper pot", "Warms evenly."), ("Candle kitchen", "Everything smells of honey."), ("Lamp shop", "Open late."), ("Light workshop", "Never dark in here."), ("Glass studio", "Please don't clap."), ("Lantern house", "Moths write good reviews."), ("The great candle", "You may wish. Please don't blow.")]),
        producer("hutch", "Crockery crate", makes: ["clay"],
                 pieces: [("Straw", "So nothing breaks."), ("Rope handle", "Two knots you can trust."), ("Small crate", "This way up. Or not.")],
                 looks: [("Crockery crate", "Clinks when you walk."), ("Packed crate", "Survived the move."), ("Kitchen hutch", "Smells faintly of tea."), ("Pantry dresser", "Top shelf is for show."), ("Grand dresser", "Dinner for twenty, if needed."), ("Potter's wheel", "Round and round, then suddenly a cup."), ("Pottery", "The kiln is the warmest seat."), ("Porcelain house", "Walk slowly.")]),
        producer("oven", "Oven", makes: ["bake"],
                 pieces: [("Match", "One spark."), ("Firewood", "Split, stacked, sat on."), ("Brick pile", "Nearly an oven.")],
                 looks: [("Little oven", "Burns the left side."), ("Brick oven", "Burns neither side."), ("Baker's oven", "Up before everyone."), ("Big baker's oven", "The street knows."), ("Village oven", "People bring bowls."), ("Corner bakery", "The bell rings all morning."), ("Bakery with a tower", "You can see the steam from the bus."), ("The good bakery", "There is always a queue. A happy one.")]),
        producer("can", "Watering can", makes: ["green", "bloom"],
                 pieces: [("Sprinkler", "Rain, but polite."), ("Garden tap", "Drips in three-four time."), ("Tin bucket", "Sings when it rains.")],
                 looks: [("Watering can", "Aims for the roots, hits the socks."), ("Painted can", "Has daisies on it."), ("Potting bench", "Earth everywhere."), ("Cold frame", "A very small greenhouse."), ("Greenhouse", "Weather included."), ("Garden shed", "The rake has a name."), ("Nursery garden", "Everything here is somebody's baby."), ("Botanical garden", "Bring a hat.")]),
        producer("trunk", "Old trunk", makes: ["curio", "paper"],
                 pieces: [("Luggage tag", "To: home."), ("Leather strap", "One buckle left."), ("Little suitcase", "Mostly socks.")],
                 looks: [("Old trunk", "Sighs when opened."), ("Travel trunk", "Stickers from everywhere."), ("Cedar chest", "Nothing in here has moths."), ("Collector's chest", "Everything has a label."), ("Captain's chest", "No treasure. Better."), ("Cabinet of wonders", "Ask about the third drawer."), ("Antique shop", "The owner is asleep in the window."), ("Little museum", "You may touch.")]),
        producer("fun", "Party box", makes: ["party"],
                 pieces: [("Party hat", "Suits everybody. Even the cat."), ("Party popper", "Close your eyes. Now pull."), ("Craft tin", "Glitter, forever.")],
                 looks: [("Party box", "Something inside is jingling."), ("Striped party box", "Definitely jingling."), ("Party trunk", "Ready for anything."), ("Party cart", "Rolls up to the gate."), ("Festival wagon", "The whole street heard it."), ("Party tent", "The band is tuning."), ("Little fair", "One more round."), ("Grand fair", "Lights as far as the bridge.")]),
    ]

    // MARK: Parcels, and what's sewn from a paper pattern

    private static let small = LootTable([
        (.thing("?good.2"), 34), (.thing("?good.3"), 24), (.give(.coins, 4), 16), (.give(.energy, 3), 14), (.give(.xp, 4), 12),
    ])
    private static let medium = LootTable([
        (.thing("?good.3"), 34), (.thing("?good.4"), 18), (.thing("?part"), 7), (.give(.coins, 10), 16), (.give(.energy, 5), 15), (.give(.xp, 8), 10),
    ])
    private static let big = LootTable(sure: [.thing("?part")], [
        (.thing("?good.4"), 34), (.thing("?good.5"), 16), (.give(.coins, 22), 15), (.give(.energy, 8), 16), (.give(.xp, 16), 12), (.booster(.joker), 3), (.booster(.scissors), 2), (.booster(.paws), 2),
    ])
    private static let grand = LootTable(sure: [.thing("?part"), .thing("?part")], [
        (.thing("?good.5"), 32), (.thing("?good.6"), 14), (.give(.coins, 45), 14), (.give(.energy, 15), 16), (.give(.xp, 32), 12), (.booster(.joker), 4), (.booster(.scissors), 2), (.booster(.paws), 4), (.booster(.jar), 2),
    ])

    static let special: [Chain] = [
        Chain("parcel", "Parcels", [
            .init("Small parcel", "It likes company.", .parcel(small, count: 5, ring: 8)),
            .init("Parcel", "String first, then paper.", .parcel(medium, count: 7, ring: 14)),
            .init("Big parcel", "It didn't fit through the door.", .parcel(big, count: 9, ring: 24)),
            .init("Grand parcel", "The postman stayed to watch.", .parcel(grand, count: 12, ring: 40)),
        ]),
        // Crockery for any vessel, depending on where she stops, and three things to put into it.
        Chain("bag", "Shopping", [
            .init("Shopping bag", "Leeks sticking out of the top, as they should.", .parcel(LootTable(
                sure: [.thing("clay.2"), .thing("clay.3"), .thing("clay.2"), .thing("clay.4"), .thing("clay.5")],
                [(.thing("bake.3"), 22), (.thing("bake.4"), 12), (.thing("berry.2"), 22), (.thing("green.3"), 18), (.thing("green.8"), 14), (.thing("bloom.3"), 18)]
            ), count: 8, ring: 6)),
        ]),
        Chain("box", "Empty box", [.init("Empty box", "Somebody is already measuring it with whiskers.")]),
        Chain("pattern", "Paper pattern", [
            .init("Paper pattern", "Thin as a whisper. Somebody's next favourite.", .parcel(LootTable(sure: Array(repeating: .thing("cut.1"), count: 8)), count: 8, ring: 10)),
        ]),
        Chain("cut", "Cut pieces", [
            .init("Cut piece", "Mind the pins.", .keepsake),
            .init("Pinned seam", "Inside out is correct.", .keepsake),
            .init("Half a garment", "One sleeve ahead.", .keepsake),
            .init("New garment", "Who is it for?", .keepsake),
        ]),
    ]

    /// What the van brings for each part of a later chapter.
    static let boxes = LootTable([
        (.thing("?good.3"), 20), (.thing("?good.4"), 24), (.thing("?good.5"), 20), (.thing("?good.6"), 12), (.thing("?good.7"), 4), (.thing("parcel.1"), 7), (.thing("parcel.2"), 5), (.give(.coins, 0), 8),
    ])
}
