import HearthCore
import HearthOuting

public extension PersonID {
    /// The school caretaker. Not one of the family, but there whenever somebody digs.
    static let caretaker: PersonID = "caretaker"
}

/// An afternoon behind the school, where the children found a wall. Everybody hopes for a castle. It's a very old kitchen.
public enum OldWall {
    public static let book = OutingBook(chains: chains, sources: [35: "roll.1", 41: "sieve.1"], buries: "sherd", visits: [
        Visit([
            Pit("By the wall", earth: [1, 1, 2, 2], finds: Array(finds[0..<2]), requests: requests("bucket", "fit", "spade", "half")),
            Pit("Where it's black", earth: [2, 3, 3, 4], finds: Array(finds[2..<4]), requests: requests("seaside", "barrow", "bowl", "broken")),
            Pit("The pantry", earth: [2, 4, 5, 5], finds: Array(finds[4..<7]), requests: requests("heap", "washing", "table", "jar")),
        ], present: Reward(items: ["parcel.4"])),
        Visit([
            Pit("Under the floor", earth: [2, 3, 4, 4], finds: Array(finds[7..<9]), requests: requests("turns", "halves", "runaway", "soup")),
            Pit("The cellar", earth: [3, 3, 4, 5], finds: Array(finds[9..<12]), requests: requests("echo", "set", "lunch", "tall")),
        ], present: Reward(items: ["parcel.4"])),
        // For fun, as often as she likes. What's buried and who asks for what changes every time.
        Visit([
            Pit("The children's corner", earth: [2, 3, 3, 4], finds: Array(tins[0..<3]), hides: 2, requests: requests("bucket", "fit", "spade", "half", "seaside", "barrow", "turns", "halves"), asks: 4),
            Pit("The far end", earth: [2, 3, 4, 5], finds: Array(tins[3..<7]), hides: 3, requests: requests("bowl", "broken", "heap", "washing", "runaway", "soup", "echo", "set", "table"), asks: 4),
        ], present: Reward(items: ["parcel.2"])),
    ])

    private static func requests(_ ids: RequestID...) -> [Request] { ids.map { asks[$0]!.request } }

    // MARK: Things

    private static let chains = [
        Chain("tool", "Tools", [
            .init("Old toothbrush", "Retired from teeth. Loves the new job."),
            .init("Trowel", "A spoon with ambitions."),
            .init("Bucket", "Goes out light, comes back proud."),
            .init("Spade", "Patient, and slightly bent."),
            .init("Wheelbarrow", "Turns left, whatever you say."),
            .init("Finds table", "First the finds, then the sandwiches."),
            .init("Big tent", "Up on the third try. Nobody talks about the second."),
        ]),
        Chain("sherd", "Sherds", [
            .init("Crumb of clay", "Small, old, and already in your shoe."),
            .init("Sherd", "Part of something. Who isn't?"),
            .init("Two that fit", "Click. That's the whole job, really."),
            .init("Half a cup", "Enough for half a tea."),
            .init("Mended bowl", "Back to soup, after a longer break."),
            .init("Tall pot", "It leans. So would you."),
            .init("Great jar", "Room for a whole winter of cucumbers."),
        ]),
        Chain("roll", "Tool roll", [.init("Tool roll", "There's always one more in there.", .producer(Workshop(makes: ["tool"], odds: odds)))]),
        Chain("sieve", "Sieve", [.init("Sieve", "Earth falls through. The good bits stay.", .producer(Workshop(makes: ["sherd"], odds: odds)))]),
    ]
    /// Level 1, and now and then level 2.
    private static let odds = [0.65, 0.35]

    // MARK: Finds

    /// Seven for the first afternoon, five for the second. They were made for eating, drinking and playing, and that's all there is to know about them.
    private static let finds = [
        Find("find.1", "Cup with two ears", 2, 1, note: "One handle for each hand. Cold mornings, probably.",
             story: "Milk went in, or soup, or whatever was hot. With both hands on the cup nobody could do anything else, so breakfast took as long as it should."),
        Find("find.2", "Long spoon", 3, 1, note: "Reaches the bottom of any pot and the far end of any table.",
             story: "It stirred the big pot. It also tasted, pointed, and tapped on the lid when the soup was ready. Every kitchen has one thing that does most of the talking."),
        Find("find.3", "Honey jar", 2, 2, note: "Licked clean. Thoroughly, and long ago.",
             story: "The honey went in at the end of summer and was meant to last till spring. It never did. The rim is worn smooth on one side, just where a finger fits.", isBroken: true),
        Find("find.4", "Whistling bird", 2, 1, note: "It still works. Sorry, everybody.",
             story: "A clay bird from the market. You blew into its tail, and it sang. One was enough to wake a street, and no child ever went home with just one."),

        Find("find.5", "Poppy-seed bowl", 3, 2, note: "Rough inside, so the poppy seeds can't run away.",
             story: "You sat on the floor, held it between your feet and rubbed the seeds with a stick until they turned to milk. It took all morning. Whoever held the bowl got to lick the stick.", isBroken: true),
        Find("find.6", "Lid without a pot", 3, 1, note: "It fits nothing. We've tried everything.",
             story: "A good lid: round, heavy, with a knob like a button. There was a pot that went with it, once. Every kitchen has one of these, and nobody ever throws it out."),
        Find("find.7", "Toy dish", 2, 1, note: "Big enough for one pea.",
             story: "The potter had a bit of clay left over, so the children got a dish of their own. Dinner for dolls was at six, right beside dinner."),

        Find("find.8", "Ring jug", 2, 2, note: "A jug with a hole in it. On purpose.",
             story: "You put your arm through it like a sleeve and had both hands free for the bread. It went to every wedding, and it was always lighter on the way home.", isBroken: true),
        Find("find.9", "Pan with three legs", 3, 1, note: "It stood in the fire and never complained.",
             story: "There was no stove yet, so the pan brought its own legs. It stood over the embers with six eggs in it. The handle is long, because embers are hot and cooks aren't silly."),

        Find("find.10", "Smoke-black jug", 2, 3, note: "Black all over, and very pleased about it.",
             story: "It was baked in smoke until it shone like a wet crow. Milk stayed cold in it all day, if anybody left it alone that long.", isBroken: true),
        Find("find.11", "Colander", 2, 2, note: "Mostly holes. The rest is excellent.",
             story: "First it was a good bowl. Then it got forty holes, each one made with a straw. The curds stayed in, the water ran out. On a small head it was also a helmet."),
        Find("find.12", "Twin pots", 2, 1, note: "Two pots, one handle, no mixing.",
             story: "This is how lunch walked out to the fields. Soup in one, porridge in the other, the handle in the middle. You didn't run."),
    ]

    /// What the children bury once the old things have run out.
    private static let tins = [
        Find("tin.1", "Flat tin", 2, 1, note: "It rattles. That's the best kind.", gift: Reward(coins: 30)),
        Find("tin.2", "Square tin", 2, 2, note: "There's a parcel in the tin. They're thorough.", gift: Reward(items: ["parcel.1"])),
        Find("tin.3", "Pencil tin", 3, 1, note: "No pencils. Only sunshine, neatly packed.", gift: Reward(energy: 25)),
        Find("tin.4", "Tea tin", 2, 1, note: "Smells of tea and, a little, of frog.", gift: Reward(energy: 20)),
        Find("tin.5", "Biscuit tin", 2, 2, note: "No biscuits. One crumb, as an apology.", gift: Reward(coins: 45)),
        Find("tin.6", "Thread tin", 3, 1, note: "Rainbow thread, wound up by somebody very patient.", gift: Reward(boosters: [.joker])),
        Find("tin.7", "Toffee tin", 2, 1, note: "Two toffees, together for life. And some coins.", gift: Reward(coins: 25)),
    ]

    // MARK: The invitation

    /// It comes by post with the third piece of furniture for the kitchen, and waits.
    public static let invitation = Card(
        from: "The school caretaker",
        text: "The children found a wall behind the school. It's on no map, so it's a castle. Come and dig, and bring two people who don't mind earth. No hurry. It has waited this long."
    )
    public static func isInvited(_ state: GameState) -> Bool { World.book.chapters[1].projects.count { state.placed.contains($0.id) } >= 3 }

    public static let title = "The old wall"

    /// Printed under the postcard of a visit, counted from 0.
    public static func caption(_ visit: Int) -> String { visit < 2 ? ["The day it wasn't a castle", "The day we found the cellar"][visit] : later[visit % later.count] }
    private static let later = ["Earth everywhere, as planned", "Same hole, other shoes", "Found them all. Probably", "Tired, muddy, very pleased"]

    // MARK: Who says what

    /// The same moment in everybody's own words, because she chooses who comes along.
    private struct Voices<Words: Sendable>: Sendable {
        let a, b, cat, baby, child, gran: Words
        func of(_ who: PersonID, _ chapter: Int) -> Words {
            switch who {
            case .b: b
            case .cat: cat
            case .child: chapter >= 4 ? child : baby
            case .gran: gran
            default: a
            }
        }
    }

    private struct Ask: Sendable {
        let request: Request
        /// What the caretaker says, or what any of the family would.
        let host: String, guests: Voices<String>?
        init(_ request: Request, _ host: String) { (self.request, self.host, guests) = (request, host, nil) }
        init(_ request: Request, a: String, b: String, cat: String, baby: String, child: String, gran: String) {
            (self.request, host, guests) = (request, "", Voices(a: a, b: b, cat: cat, baby: baby, child: child, gran: gran))
        }
    }

    private enum Say: Sendable {
        case teller(String)
        case caretaker(String, String)
        case guest(Int, Voices<(String, String)>)
    }

    /// What comes with a request. `who` is nil for the caretaker.
    public static func line(_ request: Request, by who: PersonID?, chapter: Int) -> String {
        guard let ask = asks[request.id] else { return "" }
        return who.flatMap { ask.guests?.of($0, chapter) } ?? ask.host
    }

    /// What's said on a visit: stage 0 on arriving, then one stage for each finished pit. The last of them is the goodbye, while everybody is still there.
    public static func talk(visit: Int, stage: Int, with guests: [PersonID], chapter: Int) -> [Line] {
        guard talks.indices.contains(visit), talks[visit].indices.contains(stage) else { return [] }
        return talks[visit][stage].compactMap { say in
            switch say {
            case let .teller(text): return Line(nil, "calm", text)
            case let .caretaker(mood, text): return Line(.caretaker, mood, text)
            case let .guest(i, voices):
                guard guests.indices.contains(i) else { return nil }
                let (mood, text) = voices.of(guests[i], chapter)
                return Line(guests[i], mood, text)
            }
        }
    }

    // MARK: Requests

    private static let asks: [RequestID: Ask] = Dictionary(uniqueKeysWithValues: [
        // By the wall
        Ask(Request("bucket", .guest(0), "tool.3"),
            a: "Where does all the earth go? I've been using my hat.",
            b: "I need a bucket. Or deeper pockets.",
            cat: "(Sits where a bucket should be.)",
            baby: "(Fills your shoe with earth. Looks for something bigger.)",
            child: "I want to carry the earth! All of it!",
            gran: "A bucket, darling. This handbag has been through enough."),
        Ask(Request("fit", .guest(1), "sherd.3"),
            a: "These two nearly fit. I've tried it eleven ways.",
            b: "Two pieces that belong together. Is that too much to ask?",
            cat: "(Pushes one sherd next to another. Waits.)",
            baby: "(Bangs two sherds together. The wrong two.)",
            child: "It's a puzzle, and nobody has the box with the picture!",
            gran: "Find me two that fit. It's like pairing socks, only older."),
        Ask(Request("spade", .host, "tool.4"), "One spade for eleven children. You see my problem."),
        Ask(Request("half", .guest(0), "sherd.4", "tool.3"),
            a: "Half a cup would prove my theory. The bucket is for the other theories.",
            b: "If there's half a cup, the other half can't be far. Bring the bucket.",
            cat: "(Looks into the bucket. Looks at you. Looks into the bucket.)",
            baby: "(Points at the cup. Points at the bucket. Sits down in the mud.)",
            child: "Half a cup is enough for me. I'm half a grown-up!",
            gran: "I only ever drink half a cup anyway. The bucket's for sitting on."),

        // Where it's black
        Ask(Request("seaside", .guest(1), "tool.4", "tool.3"),
            a: "Bucket and spade. I've been training for this since I was four.",
            b: "Bucket and spade! It's nearly the seaside.",
            cat: "(Has never seen a litter tray this size.)",
            baby: "(Has seen a bucket. Has seen a spade. Wants both.)",
            child: "With a bucket AND a spade I can dig to the other side!",
            gran: "Bucket and spade, please. All I need now is an ice cream."),
        Ask(Request("barrow", .guest(0), "tool.5"),
            a: "I'm not saying we dug too much. I'm saying we need a wheelbarrow.",
            b: "My arms have stopped. Could something with a wheel take over?",
            cat: "(Would like to be driven.)",
            baby: "(Holds up both arms. Means: wheels.)",
            child: "Can I ride in it? Before the earth? After the earth? ON the earth?",
            gran: "I've pushed worse things up steeper hills. Bring me a wheelbarrow."),
        Ask(Request("bowl", .guest(1), "sherd.5"),
            a: "It's round, it's deep, it's in nine pieces. I believe in it.",
            b: "There's a whole bowl in there. It just isn't in one piece.",
            cat: "(Would like a bowl. With something in it.)",
            baby: "(Puts a sherd on your head. It's a hat now.)",
            child: "If we mend the bowl, can I eat crisps out of it?",
            gran: "A good bowl, and somebody dropped it. Well. We've all dropped one."),
        Ask(Request("broken", .host, "tool.4", "sherd.4"), "They've broken the spade. And a cup. They say the cup was like that before."),

        // The pantry
        Ask(Request("heap", .guest(0), "tool.5", "tool.4"),
            a: "The heap is higher than the wall now. That's progress, or the opposite.",
            b: "The heap has a better view than we have. It should move.",
            cat: "(Is in charge of the heap now.)",
            baby: "(Climbs the heap. Slides down. Climbs the heap.)",
            child: "The heap is MY castle now! But it has to move a bit.",
            gran: "Somebody should take that heap away before we get fond of it."),
        Ask(Request("washing", .guest(1), "tool.3", "tool.1"),
            a: "Everything needs a wash. I've got a system. It starts with a toothbrush.",
            b: "I'd like to wash that bowl. Gently. With a lot of looking at it.",
            cat: "(Keeps well away from the water.)",
            baby: "(Splashes. Everybody's clean now. Nobody asked.)",
            child: "I'll wash them! With a TOOTHBRUSH! I'm never allowed to do that at home!",
            gran: "All that time in the ground, and it still comes down to washing-up."),
        Ask(Request("table", .guest(0), "tool.6"),
            a: "Everything's laid out on my jacket. My jacket is full.",
            b: "They deserve a table. With a cloth. And flowers, later.",
            cat: "(Lies on the finds. A table would be higher.)",
            baby: "(Has put everything in one pile. It's a very good pile.)",
            child: "I've sorted them! By how funny they are!",
            gran: "On the ground it's rubbish, on a table it's a museum. Trust me."),
        Ask(Request("jar", .host, "sherd.7"), "The great jar. One person dropped it. It'll take all of us to mend it."),

        // Under the floor
        Ask(Request("turns", .guest(0), "tool.4", "tool.2"),
            a: "One for the big jobs, one for the small jobs. I'll do the medium jobs.",
            b: "First the big one, then the little one. It's like icing a cake, backwards.",
            cat: "(Digs without any tools. Shows off.)",
            baby: "(Eats with the trowel. Digs with the spoon.)",
            child: "The little one's mine. No, the big one. No. Both.",
            gran: "The spade's for you, the trowel's for me. I also do the talking."),
        Ask(Request("halves", .guest(1), "sherd.4", "sherd.4"),
            a: "Two halves, one cup. I've done the sums.",
            b: "What if the two halves are from different cups? What if they like each other?",
            cat: "(Drinks from both halves. Nothing stays in.)",
            baby: "(One half in each hand. Very happy. Very muddy.)",
            child: "One half for me and one half for {cat}!",
            gran: "One half for the tea, one half for the biscuit."),
        Ask(Request("runaway", .host, "tool.5", "sherd.3"), "The wheelbarrow has gone down the hole by itself. I need another. And two that fit, for my nerves."),
        Ask(Request("soup", .guest(0), "sherd.5", "tool.2"),
            a: "I've invented digging soup. It needs a bowl, and something to stir with.",
            b: "Lunch out of something old. Just once. Very carefully.",
            cat: "(Has smelled soup. There is no soup. Keeps looking.)",
            baby: "(Stirs the mud with great care. It's ready.)",
            child: "I made mud soup! It needs a real bowl! You don't have to eat it. You do have to try it.",
            gran: "Give me a bowl and a trowel, and I'll show you how butter was made. Roughly."),

        // The cellar
        Ask(Request("echo", .guest(1), "tool.5", "tool.2"),
            a: "It's a long way up from here. A wheelbarrow would help. A lift would help more.",
            b: "It's lovely and cool down here. It's also mostly earth down here.",
            cat: "(Won't come up. It's cool, and nobody vacuums.)",
            baby: "(Says “Ooh” into the hole. The hole says “Ooh”.)",
            child: "There's an echo! HELLO! It said hello first!",
            gran: "A proper cellar! You could keep a whole winter in here. Once the earth's out."),
        Ask(Request("set", .guest(0), "sherd.4", "sherd.3"),
            a: "One more cup and we've got a set. Of one and a half.",
            b: "I can't leave with just one cup. It would be lonely.",
            cat: "(One cup for water. One cup for pushing off the table.)",
            baby: "(Stacks the cups. They fall. Stacks the cups.)",
            child: "Let's mend enough cups for everyone! Even for the worms!",
            gran: "You can never have too many cups. Too few cupboards, yes."),
        Ask(Request("lunch", .host, "tool.6"), "The children have had lunch on the finds table. I need a cleaner one."),
        Ask(Request("tall", .guest(1), "sherd.6"),
            a: "It's tall and it leans. It reminds me of our first shelf.",
            b: "A tall pot, for tall flowers. I already know which corner.",
            cat: "(Would fit into a tall pot. Is ready to prove it.)",
            baby: "(Drops in a pebble. Listens. Drops in your keys.)",
            child: "If we put it together, I can hide in it! Don't tell!",
            gran: "We kept cucumbers in one of those. And once, briefly, a goose."),
    ].map { ($0.request.id, $0) })

    // MARK: Arriving, going on and going home

    private static let talks: [[[Say]]] = [
        // The first time
        [
            [
                .teller("Behind the school, past the bicycles: a hole, a wall, and a lot of children who all say castle."),
                .caretaker("calm", "Tools are in the roll. Whatever looks old goes through the sieve. Lunch is when I say so."),
                .guest(0, Voices(
                    a: ("proud", "I've drawn a plan of the castle. Here's the tower. Here's the other tower."),
                    b: ("love", "Whatever it is, it has lovely corners."),
                    cat: ("calm", "(Is already in the hole.)"),
                    baby: ("happy", "Ba! (Tastes the earth. Approves.)"),
                    child: ("surprised", "I can see a tower! No. It's a bin."),
                    gran: ("proud", "If there's a throne, darlings, I'm sitting on it. It was a long walk.")
                )),
                .guest(1, Voices(
                    a: ("happy", "I've brought my own trowel. It's the cake slice. Nobody tell {b}."),
                    b: ("happy", "If there's a ballroom, I'm measuring it for curtains."),
                    cat: ("sleepy", "(Lies down on the tool roll. It's softer than it looks.)"),
                    baby: ("calm", "(Waves at the wall. Waits.)"),
                    child: ("happy", "If there's a dragon, can we keep it?"),
                    gran: ("thinking", "Show me a castle and I'll show you a draught.")
                )),
                .caretaker("thinking", "No running by the wall. That goes for the tall ones, too."),
            ],
            [
                .caretaker("thinking", "A cup and a spoon. Hm."),
                .guest(1, Voices(
                    a: ("thinking", "Castles have spoons. I'm nearly sure they do."),
                    b: ("happy", "So there was soup here. I like it already."),
                    cat: ("thinking", "(Sniffs the cup. The milk is gone. Long gone.)"),
                    baby: ("happy", "(Bangs the spoon on the cup. It's a bell now.)"),
                    child: ("proud", "Kings eat soup too! With a HUGE spoon!"),
                    gran: ("calm", "That's no treasure, dears. That's breakfast.")
                )),
                .caretaker("calm", "The next bit is deeper, and the wall there is all black. Mind your knees."),
            ],
            [
                .guest(0, Voices(
                    a: ("thinking", "Soot on the wall and honey in the jar. I may have to redraw the plan."),
                    b: ("surprised", "It's a kitchen! I knew it from the corners."),
                    cat: ("oops", "(Found the honey. Is now attached to a leaf.)"),
                    baby: ("surprised", "(Blows into the bird. Is more surprised than anybody.)"),
                    child: ("thinking", "Is it still a castle if it smells of onions?"),
                    gran: ("happy", "I know a kitchen when I kneel in one.")
                )),
                .caretaker("proud", "There's a great jar over there, in rather a lot of pieces. Save your sherds for it."),
            ],
            [
                .teller("No towers and no dragon. It was a kitchen, a very old one. Long ago somebody here ran out of clean cups, too."),
                .guest(0, Voices(
                    a: ("happy", "New plan. This one has a sink in it."),
                    b: ("love", "I like it better than a castle. Castles are draughty."),
                    cat: ("sleepy", "(Asleep in the great jar.)"),
                    baby: ("sleepy", "(Asleep, holding the spoon.)"),
                    child: ("love", "It's the best castle ever. It's got a kitchen!"),
                    gran: ("proud", "Somebody always has to do the cooking, castle or not.")
                )),
                .guest(1, Voices(
                    a: ("oops", "My knees would like to go home. The rest of me will follow."),
                    b: ("happy", "There's earth in my pockets. I'm keeping it."),
                    cat: ("proud", "(Carries something home. It's a worm.)"),
                    baby: ("calm", "(Waves to the hole. Waits for it to wave back.)"),
                    child: ("happy", "Can we come back tomorrow? Or now?"),
                    gran: ("love", "I haven't been this muddy since I was this tall.")
                )),
                .caretaker("happy", "A parcel, for your trouble. It's mostly string."),
                .caretaker("calm", "And the kitchen goes on, deeper down. Come back when your knees have forgiven you."),
            ],
        ],
        // The second time
        [
            [
                .caretaker("happy", "Back again? Good. There's a floor under the floor."),
                .guest(0, Voices(
                    a: ("proud", "This time I've brought the good gloves. And the other good gloves."),
                    b: ("love", "I've missed this hole. Is that strange?"),
                    cat: ("calm", "(Checks the hole. It's still there.)"),
                    baby: ("happy", "Ba! (Remembers the earth. Fondly.)"),
                    child: ("proud", "I told everybody it's a castle for cooks."),
                    gran: ("happy", "I've put on proper shoes this time. They're {a}'s.")
                )),
                .guest(1, Voices(
                    a: ("thinking", "The deeper you go, the older it gets. Mind your head, it's about to be very old."),
                    b: ("happy", "I only came to look. Hand me that brush."),
                    cat: ("surprised", "(Jumps in. Jumps out. Jumps in.)"),
                    baby: ("proud", "(Throws in the first pebble. We may begin.)"),
                    child: ("proud", "I'm the smallest, so I go first! That's science!"),
                    gran: ("calm", "Let me down slowly, and send the biscuits after me.")
                )),
            ],
            [
                .guest(1, Voices(
                    a: ("thinking", "A jug with a hole in it. I could fix that."),
                    b: ("love", "You wear it on your arm! It's a handbag for drinks."),
                    cat: ("happy", "(Walks through the jug. Twice.)"),
                    baby: ("happy", "(Looks at you through the jug. Laughs.)"),
                    child: ("surprised", "I can see you through it! Can you see me? HELLO!"),
                    gran: ("happy", "There was one at every wedding. It never stood still, and neither did I.")
                )),
                .caretaker("surprised", "And a pan with legs. That explains how it got here."),
                .caretaker("calm", "One more step down. It's cold, so that'll be the cellar."),
            ],
            [
                .teller("Twelve good things from one kitchen. It must have smelled wonderful in here."),
                .guest(0, Voices(
                    a: ("proud", "I'll build a shelf for all this. A level one, this time."),
                    b: ("love", "They belong where somebody cooks. So, with us."),
                    cat: ("proud", "(Counts the finds. Sits on the best one.)"),
                    baby: ("love", "(Kisses the smallest pot goodnight.)"),
                    child: ("happy", "When I'm big I'll find a bathroom."),
                    gran: ("calm", "A good kitchen is never finished, darling. You just stop for the night.")
                )),
                .guest(1, Voices(
                    a: ("calm", "We came for a castle, and we're going home with a colander. I'm not complaining."),
                    b: ("sleepy", "I'm going to have a bath. Then I'm going to have another one."),
                    cat: ("sleepy", "(Is carried home. Planned it that way.)"),
                    baby: ("sleepy", "(Snores in the wheelbarrow.)"),
                    child: ("love", "Next time I want a mammoth. A small one."),
                    gran: ("happy", "Forget the castle. You can't strain noodles with a castle.")
                )),
                .caretaker("happy", "Your parcel. Even more string."),
                .caretaker("thinking", "That's the bottom now. Come anyway, if you like digging. The children have ideas."),
            ],
        ],
        // And every time after that
        [
            [
                .caretaker("thinking", "We've run out of old things. So the children have buried some new ones. They've forgotten where."),
                .guest(0, Voices(
                    a: ("happy", "I asked them for a map. They drew me a horse."),
                    b: ("happy", "Fresh air, nice people and a hole. What more do you want?"),
                    cat: ("proud", "(Knows where. Isn't saying.)"),
                    baby: ("happy", "(Knows where. Says “Ba”.)"),
                    child: ("proud", "I know where ONE is. I'm not telling. It's there."),
                    gran: ("happy", "I've brought a cushion for my knees and biscuits for the rest of me.")
                )),
                .guest(1, Voices(
                    a: ("proud", "I've sharpened the toothbrush."),
                    b: ("love", "I've packed a picnic. It's mostly cake."),
                    cat: ("calm", "(Sits on the exact spot. Nobody notices.)"),
                    baby: ("surprised", "(Finds a tin. It's yesterday's lunch.)"),
                    child: ("happy", "Whoever finds the most gets to carry everything!"),
                    gran: ("thinking", "In my day we buried things properly. I'm still looking for my good scissors.")
                )),
            ],
            [
                .caretaker("calm", "That's some of them. The children say there are more. They always say that."),
            ],
            [
                .guest(0, Voices(
                    a: ("happy", "I could do this every week. Not the bending. The finding."),
                    b: ("happy", "Look at us. We're mostly earth."),
                    cat: ("oops", "(Shakes. Now everybody's brown.)"),
                    baby: ("calm", "(Buries a biscuit. For next time.)"),
                    child: ("proud", "Next time I'M hiding them!"),
                    gran: ("love", "Home, everybody. Shoes off at the gate.")
                )),
                .guest(1, Voices(
                    a: ("sleepy", "I'm aching in places I hadn't planned for."),
                    b: ("calm", "Did anybody count the spoons? We came with spoons."),
                    cat: ("sleepy", "(Asleep in the sieve. Nothing falls through.)"),
                    baby: ("love", "(Won't let go of the tin. Fair enough.)"),
                    child: ("thinking", "I think there's one left. I can feel it in my feet."),
                    gran: ("happy", "That's enough fresh air until Thursday.")
                )),
                .caretaker("happy", "Same hole, any time. Bring the shoes you like least."),
            ],
        ],
    ]
}
