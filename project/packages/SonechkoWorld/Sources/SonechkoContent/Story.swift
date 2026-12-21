import Foundation
import HearthCore

/// One spoken line. `{a}`, `{b}`, `{cat}`, `{child}` and `{gran}` become the names she chose.
/// Lines never use pronouns for the family, so any name and anyone works.
public struct Line: Sendable, Equatable {
    /// Nil for the storyteller.
    public let who: PersonID?
    /// A mood name the art knows.
    public let mood: String
    public let text: String
    public init(_ who: PersonID?, _ mood: String, _ text: String) {
        self.who = who
        self.mood = mood
        self.text = text
    }
}

public struct ProjectStory: Sendable {
    /// Said by the person who wants it, before it's made.
    public let ask: String
    /// Said once it's in place.
    public let done: [Line]
}

public struct ChapterStory: Sendable {
    public let season: String
    public let opening: [Line]
    /// Who arrives at the start and gets created.
    public let arrives: [PersonID]
    /// Said after the newcomer has a name.
    public let welcome: [Line]
    public let finale: [Line]
    /// Written under the picture in the album.
    public let caption: String
    /// What can be noticed at home before this chapter begins. She decides when to open the door.
    public let doorbell: String
}

/// A new trick of the board, told by somebody at home.
public struct Lesson: Sendable {
    public let title: String
    public let line: Line
}

public enum Story {
    private static func a(_ mood: String, _ t: String) -> Line { Line(.a, mood, t) }
    private static func b(_ mood: String, _ t: String) -> Line { Line(.b, mood, t) }
    private static func cat(_ mood: String, _ t: String) -> Line { Line(.cat, mood, t) }
    private static func child(_ mood: String, _ t: String) -> Line { Line(.child, mood, t) }
    private static func gran(_ mood: String, _ t: String) -> Line { Line(.gran, mood, t) }
    private static func tell(_ t: String) -> Line { Line(nil, "calm", t) }

    /// The last note belongs to the finished game. Versions before 1.0.0 end with the party.
    public static func isOpen(note: Int, version: String) -> Bool { note < chapters.count - 1 || (version.split(separator: ".").first.flatMap { Int($0) } ?? 0) >= 1 }

    public static func filled(_ text: String, _ names: [PersonID: String]) -> String {
        names.reduce(text) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
    }

    // MARK: Chapters

    public static let chapters: [ChapterStory] = [
        ChapterStory(
            season: "Early spring",
            opening: [],
            arrives: [.a, .b],
            welcome: [
                a("happy", "Well. This is it."),
                b("surprised", "It's one room."),
                a("proud", "It's one room with a window."),
                b("love", "…It is a very good window."),
                a("happy", "We've got a workbench, a sewing basket and no plan at all."),
                b("happy", "Curtains first. Then a plan."),
            ],
            finale: [
                tell("That evening nobody unpacked anything."),
                b("sleepy", "Listen."),
                a("thinking", "I can't hear anything."),
                b("love", "Exactly. It doesn't echo any more."),
                a("calm", "We live here."),
                b("calm", "We live here."),
            ],
            caption: "The first night that felt like home",
            doorbell: ""
        ),
        ChapterStory(
            season: "Summer",
            opening: [
                a("proud", "I measured the garden side. There's room for a kitchen."),
                b("surprised", "With a door?"),
                a("happy", "With a door. And a window over the sink."),
                b("love", "Say that again, slowly."),
                tell("Outside, somebody says: mrow."),
            ],
            arrives: [.cat],
            welcome: [
                b("surprised", "{cat} was already in the armchair when I came in."),
                a("thinking", "Whose cat is it?"),
                cat("calm", "Mrow."),
                b("love", "Ours, apparently."),
            ],
            finale: [
                tell("The first real dinner. Soup, bread, two kinds of jam."),
                a("happy", "To the kitchen."),
                b("happy", "To the kitchen."),
                cat("happy", "Mrow."),
                tell("Under the table somebody small steals a crust. Nobody saw a thing."),
            ],
            caption: "Dinner for three",
            doorbell: "A van is waiting outside, very politely."
        ),
        ChapterStory(
            season: "Autumn",
            opening: [
                b("thinking", "So. We're going to need another room."),
                a("calm", "For the boxes?"),
                b("love", "Not for the boxes."),
                a("surprised", "…"),
                a("love", "Not for the boxes!"),
            ],
            arrives: [.child],
            welcome: [
                a("love", "Hello, {child}. This is the house. You're in charge of it now."),
                child("happy", "Ba."),
                b("love", "{child} says it needs more lamps."),
            ],
            finale: [
                tell("Four in the morning. Rain on the roof."),
                a("sleepy", "Is {child} asleep?"),
                b("sleepy", "{child}'s asleep. {cat}'s asleep."),
                a("sleepy", "Are you asleep?"),
                tell("No answer. At last, everybody is."),
            ],
            caption: "Everyone, finally asleep",
            doorbell: "The hammer is back on the table. That always means something."
        ),
        ChapterStory(
            season: "Winter",
            opening: [
                b("happy", "There's a letter. “Arriving Tuesday. Bringing a few things.”"),
                a("surprised", "It is Tuesday."),
                tell("A van stops outside. Then another one."),
            ],
            arrives: [.gran],
            welcome: [
                gran("happy", "Don't get up! I've brought forty boxes and some soup."),
                child("surprised", "?"),
                gran("love", "And you must be {child}. We'll be handling the important matters, you and I."),
                a("thinking", "There's still the attic."),
                gran("proud", "I know. I've been looking at it from the van."),
            ],
            finale: [
                tell("Snow up to the window sill. Everyone in one room, on purpose."),
                a("thinking", "We have four rooms now, and we're all in this one."),
                b("love", "Naturally."),
                gran("happy", "Somebody pass the biscuits. {cat}, not you."),
                tell("Outside it's very quiet. Inside it isn't."),
            ],
            caption: "Everyone in one room",
            doorbell: "There are footsteps on the roof. It's only the ladder. Probably."
        ),
        ChapterStory(
            season: "Spring, a few years on",
            opening: [
                tell("A few springs later."),
                child("happy", "I'm this tall now! And I can whistle! Nearly!"),
                b("surprised", "When did that happen?"),
                a("thinking", "While we were choosing lamps."),
            ],
            arrives: [.child],
            welcome: [
                child("love", "Can we have a party? In the garden? With everyone?"),
                a("surprised", "Have you seen the garden?"),
                child("proud", "That's why we start now."),
                gran("happy", "I like how {child} thinks."),
            ],
            finale: [
                tell("The lanterns are on. Somebody's laughing by the gate. Upstairs, the clock clears its throat."),
                a("calm", "It used to be one room."),
                b("love", "It's still one home."),
                child("thinking", "Is it over?"),
                gran("love", "No, dear. It's just full."),
            ],
            caption: "Everyone's here",
            doorbell: "The snow is gone. You can see the whole garden from here."
        ),
    ]

    // MARK: Projects

    public static let projects: [ProjectID: ProjectStory] = [
        // One
        "curtains": .init(ask: "The whole street has seen my pyjamas.", done: [b("love", "Look at that. We have privacy."), a("thinking", "And half a cushion left over."), b("happy", "That's called a head start.")]),
        "shelf": .init(ask: "The kettle deserves better than the floor.", done: [a("proud", "Perfectly level."), b("thinking", "It leans a little."), a("calm", "The house leans. The shelf is right."), a("surprised", "And look what was behind the boxes: an old wax pot!")]),
        "jar": .init(ask: "I read the same page twice. It was too dark to notice.", done: [b("happy", "Now it's the good kind of dark."), a("calm", "Read me a bit?"), b("thinking", "It's about soil."), a("love", "Read me a bit.")]),
        "table": .init(ask: "One meal that isn't on a box marked FRAGILE. That's all I ask.", done: [a("proud", "A table. A cloth. Two cups. We're royalty."), b("thinking", "Royalty has more chairs."), a("love", "We have exactly two. It's perfect.")]),
        "bed": .init(ask: "The mattress and I need to talk.", done: [b("sleepy", "Nobody wake me until Thursday."), a("thinking", "It is Thursday."), b("sleepy", "The next one.")]),
        "pictures": .init(ask: "Bare walls echo. I've been testing it.", done: [a("proud", "That's the hill. That's a flower. That's a cat."), b("thinking", "We don't have a cat."), a("thinking", "No. It just felt right.")]),
        "rug": .init(ask: "The floor is cold and I've run out of places to stand.", done: [b("love", "My feet live here now."), a("happy", "I'll bring them dinner.")]),
        "stove": .init(ask: "Spring, they said. There's frost on the daffodils.", done: [a("proud", "Lit on the first try!"), b("thinking", "I counted nine."), a("calm", "The first try that mattered.")]),
        "armchair": .init(ask: "One armchair. For reading. For whoever gets there first.", done: [b("happy", "Mine."), a("surprised", "I carried it!"), b("thinking", "…Mine on weekdays?"), a("love", "Deal.")]),
        // Two
        "sink": .init(ask: "I've carried so much water that I have opinions about buckets.", done: [a("love", "It comes out of the wall."), b("thinking", "You've seen a tap before."), a("proud", "Not ours.")]),
        "cooker": .init(ask: "The little stove is trying its best. It needs a friend.", done: [b("proud", "Four rings and an oven. I could feed a village."), a("happy", "Start with me."), b("surprised", "There's an old oven out in the yard, too. Let's get it going!")]),
        "catbed": .init(ask: "Mrow. (Sits on your foot.)", done: [tell("{cat} inspects the new bed, then sits in the box it came in."), b("thinking", "That's the box, {cat}."), cat("sleepy", "Prrr.")]),
        "dresser": .init(ask: "We own nine cups and nowhere to put them. I checked twice.", done: [a("proud", "Best cups on top, everyday cups below."), b("thinking", "They're the same cups."), a("calm", "The ones on top know.")]),
        "herbs": .init(ask: "I'd like to snip something. Casually. Like in films.", done: [b("happy", "Basil. Thyme. And that one."), a("thinking", "What's that one?"), b("calm", "We'll find out when it's bigger.")]),
        "pendant": .init(ask: "I keep buttering the table by mistake.", done: [a("happy", "Now it looks like a painting."), b("love", "A painting with crumbs.")]),
        "ktable": .init(ask: "What if somebody visits? What if four people visit?", done: [b("proud", "Room for four!"), a("thinking", "There are two of us."), cat("calm", "Mew."), a("happy", "Three."), b("love", "Then that chair's for whoever comes next.")]),
        "teacorner": .init(ask: "A small table, only for tea. It's not a luxury, it's a lifestyle.", done: [b("love", "Tea at four. Every day. It's a rule."), a("happy", "I love this rule."), cat("happy", "(Sits next to the cake. Very close.)")]),
        "larder": .init(ask: "I want to open a door and see jam. Rows of it.", done: [a("proud", "Jam. Bread. More jam."), b("happy", "Winter can come."), a("thinking", "It's July.")]),
        // Three
        "wallpaper": .init(ask: "Anything but beige. {child} deserves a colour.", done: [b("happy", "What do you think, {child}?"), child("happy", "Ba!"), b("proud", "That's a yes."), a("thinking", "That's also what {child} said to the doorknob.")]),
        "cot": .init(ask: "It came with instructions. I won't be needing them.", done: [a("proud", "Done! And only four screws left over."), b("surprised", "Four?"), a("oops", "…I'll get the instructions.")]),
        "mobile": .init(ask: "{child} has been staring at the ceiling. It's not that good a ceiling.", done: [tell("The moon turns, and the little cloud follows."), child("love", "Ooh."), b("love", "Ooh, indeed.")]),
        "rocker": .init(ask: "I've walked eleven kilometres tonight. In this room.", done: [a("sleepy", "I'll just sit here until {child} falls asleep."), b("calm", "{child} has been asleep for an hour."), a("sleepy", "Shh. I'm not done.")]),
        "changing": .init(ask: "We need a surface, a plan, and a peg for the nose.", done: [b("proud", "Everything within reach."), a("thinking", "Where are the clean ones?"), b("oops", "…Downstairs.")]),
        "playmat": .init(ask: "(Lies down exactly where a soft mat should be.)", done: [b("happy", "Soft, washable, and all for {child}."), cat("sleepy", "Prrr."), a("thinking", "All for {cat}.")]),
        "toyshelf": .init(ask: "I stepped on a block. I said a word. {child} liked the word.", done: [a("proud", "A place for everything."), child("happy", "Ba!"), tell("Everything is on the floor again.")]),
        "nightlight": .init(ask: "(Points at the moon. Points at the wall.)", done: [b("calm", "Now the moon lives here too."), child("sleepy", "Mm."), a("surprised", "Don't move. Don't breathe.")]),
        "horse": .init(ask: "Ba! Ba! (Gallops, sitting down.)", done: [child("love", "Baaa!"), a("happy", "Where are we going, {child}?"), tell("Very far, by the sound of it.")]),
        // Four
        "attbed": .init(ask: "I can sleep anywhere, darling. But not on a box marked BOOKS.", done: [gran("love", "Under the roof! I can hear every snowflake."), a("thinking", "Is it warm enough?"), gran("happy", "I have a quilt and a cat. It's a sauna.")]),
        "windowseat": .init(ask: "A window like that and nowhere to sit? Who raised you two?", done: [gran("happy", "From here I can see the whole street. The baker's late."), b("thinking", "You've been here two days."), gran("proud", "I pay attention.")]),
        "bookcase": .init(ask: "Forty boxes of books. They're winning.", done: [a("thinking", "Alphabetical?"), gran("surprised", "Heavens, no."), gran("happy", "By who'd get along.")]),
        "hearth": .init(ask: "There's frost on the inside of the window. Pretty. Also a problem.", done: [b("love", "A fire, snow outside, and nobody has to be anywhere."), gran("calm", "That, darlings, is the whole trick.")]),
        "desk": .init(ask: "I owe eleven letters and one apology.", done: [gran("happy", "Pen, paper, a good lamp."), b("thinking", "Who's the apology for?"), gran("oops", "The postman. Forty boxes.")]),
        "gramophone": .init(ask: "It still plays. It skips a little. So do I.", done: [gran("love", "Well? Who's dancing?"), a("oops", "I don't really…"), tell("{a} is dancing.")]),
        "clock": .init(ask: "Tick! (Points at a box. The box is ticking.)", done: [tell("“Ahem,” says the clock. And then: bong."), child("happy", "Bong!"), gran("proud", "It always clears its throat first. Manners.")]),
        "wingchair": .init(ask: "(Holds up a book. Then another. Then the first one again.)", done: [gran("calm", "Once there was a house with just one room…"), child("thinking", "Mm?"), gran("love", "Oh, it gets bigger. Listen.")]),
        "telescope": .init(ask: "The moon's out, and I refuse to look at it with just my eyes.", done: [gran("happy", "Come here, {child}. See that bright one? That's ours now."), b("thinking", "You can't just claim a star."), gran("proud", "Nobody stopped me.")]),
        // Five
        "gate": .init(ask: "If the whole street's coming, they'll need a way in.", done: [a("proud", "It opens. It closes."), child("happy", "It squeaks!"), a("love", "So we'll always hear who's home.")]),
        "beds": .init(ask: "Weeds are just flowers nobody invited. Let's send invitations.", done: [b("love", "Look at them all."), child("proud", "I named that one."), b("happy", "What's it called?"), child("calm", "Flower.")]),
        "gbench": .init(ask: "A bench for two, for pretending to weed.", done: [a("calm", "Remember when it was one room?"), b("love", "It had a very good window."), a("love", "It still does.")]),
        "birdbath": .init(ask: "(Watches a sparrow with professional interest.)", done: [b("happy", "It's for the birds, {cat}. To bathe."), cat("happy", "Mrrrp."), a("thinking", "That's what worries me.")]),
        "swing": .init(ask: "Higher than the roof! Or medium. Medium's okay.", done: [child("love", "I can see the baker's! I can see the sea!"), gran("thinking", "That's a puddle, dear."), child("love", "I can see the puddle!")]),
        "veg": .init(ask: "Give me one patch of earth and nobody goes home hungry.", done: [gran("proud", "Carrots, cabbages, berries. One pumpkin with ambition."), child("happy", "I'll guard the berries."), gran("thinking", "There were more berries a minute ago.")]),
        "lanterns": .init(ask: "The party can't end just because the sun does.", done: [a("happy", "Ready? Three, two…"), child("surprised", "Whoa."), b("love", "As if the stars came down to have a look.")]),
        "longtable": .init(ask: "How many are coming? Don't count. Let's just make it long.", done: [b("thinking", "Is it long enough?"), a("happy", "It goes from the beans to the road."), b("proud", "Nearly long enough.")]),
        "feast": .init(ask: "Cake. Music. Everyone we know. No pressure.", done: [child("love", "Everyone's here!"), gran("calm", "I know. I wrote to them."), b("surprised", "All of them?"), gran("proud", "Eleven letters, darling.")]),
    ]

    // MARK: The front of the house

    /// Once, at the end of a chapter: what is this house called? It can wait, and nobody minds.
    public static let naming: [Line] = [
        a("proud", "There. A name plate, right over the door. Perfectly level."),
        b("thinking", "There's nothing on it."),
        a("calm", "I only do the screws."),
        b("happy", "Well then. What's this house called?"),
    ]
    public static let named = b("love", "That's us. It's official now.")
    public static let namedLater = a("calm", "No hurry. It isn't going anywhere.")

    /// Under the title, when she comes home. `hour` is 0 by day, 1 in the evening, 2 at night.
    public static func homecoming(_ who: PersonID, hour: Int) -> String {
        let lines = switch who {
        case .a: ["{a} has put the kettle on.", "{a} has lit the lamps.", "{a} is still up."]
        case .b: ["{b} is waving. Both hands.", "{b} has saved you a cushion.", "{b} can't sleep either."]
        case .cat: ["{cat} heard you coming.", "{cat} is expecting supper.", "{cat} has the night shift."]
        case .child: ["{child} saw you first.", "{child} isn't tired. Not at all.", "{child} should be in bed."]
        default: ["{gran} knew you'd be early.", "{gran} has made too much soup.", "{gran} is only resting one eye."]
        }
        return lines[min(max(hour, 0), 2)]
    }

    // MARK: Small talk, when somebody at home is tapped

    public static func chatter(_ who: PersonID, chapter: Int) -> [String] {
        switch who {
        case .a: ["I could fix that.", "It's not crooked. It's handmade.", "Have you seen my pencil? It's behind my ear, isn't it.", "One more screw. Probably.", "I like it here.", "I've drawn up a plan. It's mostly arrows.", "Is something burning? No? Good."]
        case .b: ["What if we moved it a tiny bit to the left?", "I love this corner.", "I'm not rearranging. I'm thinking with my hands.", "Tea?", "It's starting to look like us.", "You can never have too many cushions. I've checked.", "Listen to that. Nothing. Lovely."]
        case .cat: ["Mrow.", "Prrrrr.", "Mrrrp?", "(Blinks, slowly.)", "(Was not on the table.)", "Mew."]
        case .child: chapter >= 4 ? ["Watch this! You're not watching!", "Why is the moon following us?", "I'm not tired.", "I can spell “lantern”. Nearly.", "When I'm big I'll live here too."] : ["Ba!", "(Waves with the whole arm.)", "Da da da.", "(Laughs at the lamp.)", "Mm!"]
        case .gran: ["Sit, sit. You're making me tired.", "I had a hat like that once. The wind has it now.", "This house has good manners.", "Put something warm on, darling.", "I've got a box for that.", "Did I tell you about the goat? Remind me."]
        default: ["…"]
        }
    }

    // MARK: The first minutes

    public enum Coach: String, Sendable, CaseIterable { case merge, wrapped, tap, deliver, warmth, house }
    public static let coaching: [Coach: Line] = [
        .merge: a("happy", "Drag one onto the other. Two of the same make something better."),
        .wrapped: b("happy", "Some things are still wrapped. Match them to open them up."),
        .tap: a("happy", "Tap the workbench or the sewing basket. Each tap takes a little sunshine."),
        .deliver: b("love", "That's exactly what we needed! Tap the green button to hand it over."),
        .warmth: b("thinking", "That parcel likes company. Merge right beside it, and it warms up and opens."),
        .house: b("happy", "Let's make those curtains. Tap Make things."),
    ]

    /// What the moving boxes say that wait for a later room. No room gives itself away.
    public static let boxLabels = ["first things", "kitchen", "something small, careful", "attic", "garden"]

    public static func lesson(_ trick: Trick) -> Lesson {
        switch trick {
        case .catBox: Lesson(title: "Never mind the new bed", line: a("happy", "An empty parcel leaves its box behind. Merge beside it, keep a cell free next to it, and see who moves in."))
        case .train: Lesson(title: "All aboard", line: a("proud", "Warm up the toy train, then tap it. It drives along its row and puts every pair together, a level better than we would."))
        case .passesOn: Lesson(title: "Light travels", line: b("happy", "Put a light between two things. Whatever warmth it gets, it hands on to the others."))
        case .strikes: Lesson(title: "It strikes!", line: gran("surprised", "Keep the tall clock warm, darling. When it strikes, everything on the board hears it and warms up."))
        }
    }

    /// Shown when there's no private note text on this machine.
    public static let missingNote = "There's a note here, but the handwriting is too small to read."
}
