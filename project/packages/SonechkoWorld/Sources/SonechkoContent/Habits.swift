import HearthCore

/// What somebody does when nobody's looking. She picks one for each of them, and they do it for good.
public struct Habit: Sendable, Identifiable, Equatable {
    public let id: String
    /// Goes on after "When nobody's looking, Robin…".
    public let text: String
    /// Names of `PersonAct` or `CatAct`. The first is how it's shown.
    public let acts: [String]
    /// What they say about it.
    public let lines: [String]
    init(_ id: String, _ text: String, _ acts: [String], _ lines: [String]) { (self.id, self.text, self.acts, self.lines) = (id, text, acts, lines) }

    public static let all: [PersonID: [Habit]] = [
        .a: [
            .init("dances", "dances", ["dance"], ["I wasn't dancing. The floor was uneven.", "There's a song in the floorboards. I only follow it.", "If you clap, I'll stop. If you join in, I won't."]),
            .init("mends", "mends things that aren't broken", ["hammer", "sweep"], ["It worked before. Now it works more.", "I've made the wobble quieter.", "Don't sit there yet. Or there."]),
            .init("lastpage", "reads the last page first", ["read"], ["I know how it ends. Now I want to know why.", "Everybody's happy on the last page. I checked.", "Shh. I'm at the beginning, finally."]),
        ],
        .b: [
            .init("tea", "makes tea and forgets where it is", ["tea", "carry"], ["Have you seen a cup? Blue. Warm. Full, I hope.", "This one's for you. I think. Somebody's, anyway.", "I've found yesterday's tea. It's had a quiet night."]),
            .init("plants", "talks to the plants", ["water"], ["The fern and I agree on most things.", "I told the plants about you. Only good things.", "You have to say hello first. Otherwise they lean away."]),
            .init("waves", "waves at everybody who goes past", ["wave"], ["I don't know who that was. Lovely, though.", "The bus driver waved back with both hands. I worried a little.", "If you wave first, it's never awkward for long."]),
        ],
        .gran: [
            .init("knits", "knits without looking", ["knit"], ["I don't count rows. Rows count me.", "It's a sleeve. Of what, we'll see.", "Hold out your arms, darling. Wider. It's wool, not a hug."]),
            .init("rests", "rests with both eyes closed", ["sleep", "sit"], ["I wasn't asleep. I was listening with my eyes shut.", "I heard every word. Say the last ones again?", "Somebody has to keep the bed warm."]),
            .init("sweeps", "sweeps when there's something to think about", ["sweep"], ["The floor's clean. The thought isn't finished.", "A good broom knows when to stop.", "I swept the same spot twice. It was a big thought."]),
        ],
        .child: [
            .init("runs", "runs. To bed, too", [runs, "cheer"], ["I'm not running. I'm walking very often.", "Watch how fast I can stand still!", "I was here AND there. Nearly."]),
            .init("readscat", "reads to the cat", ["read"], ["{cat} likes the bit with the fish.", "I do all the voices. Even the door.", "We're on page four. Again."]),
            .init("twirls", "turns round until the room does", ["dance"], ["The room's still going. Wait.", "I can make the ceiling spin.", "One more turn, and then I'll be dizzy on purpose."]),
        ],
        .cat: [
            .init("loaf", "is a loaf of bread", ["loaf"], ["(Has no legs at the moment.)", "(Is rising. Please don't open the oven.)", "Mrr."]),
            .init("pushes", "moves small things to the floor, one by one", ["bat"], ["(Looks at the cup. Looks at you. Looks at the cup.)", "(It was like that already.)", "Mrow?"]),
            .init("bakes", "bakes on every cushion", ["knead"], ["(Busy. Come back in an hour.)", "(Your jumper is nearly done.)", "Prrrrr."]),
        ],
    ]
    /// Not a pose but a pace.
    public static let runs = "run"
    public static func of(_ who: PersonID, _ id: String?) -> Habit? { all[who]?.first { $0.id == id } }
}
