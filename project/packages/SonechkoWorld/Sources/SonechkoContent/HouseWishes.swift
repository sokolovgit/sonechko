import HearthCore

/// Now and then somebody at home would like something new for the house itself: another wall, another floor, or one of her drawings on the wall.
/// Whatever she picks is right, so nobody ever names a colour, a style or a piece.
public enum HouseWishes {
    public enum Kind: String, Codable, Sendable, CaseIterable { case wall, floor, drawing }

    /// The rooms that can be asked for. Never the garden.
    public static let rooms = 0...3
    /// What the one who asked gives for it.
    public static let coins = 25

    /// "wall.0": what was asked for, and where.
    public static func id(_ kind: Kind, _ room: Int) -> String { "\(kind.rawValue).\(room)" }

    /// Who would like it in each room. Somebody who lives there by then, and never the baby.
    public static func asker(_ kind: Kind, in room: Int) -> PersonID {
        switch kind {
        case .wall, .drawing: room == 3 ? .gran : .b
        case .floor: room == 1 ? .cat : .a
        }
    }

    public static func asks(_ kind: Kind, by who: PersonID) -> [Line] { lines[kind]?[who]?.asks ?? [] }
    public static func thanks(_ kind: Kind, by who: PersonID) -> [Line] { lines[kind]?[who]?.thanks ?? [] }
    public static var allLines: [Line] { lines.values.flatMap { $0.values.flatMap { $0.asks + $0.thanks } } }

    private static func a(_ mood: String, _ t: String) -> Line { Line(.a, mood, t) }
    private static func b(_ mood: String, _ t: String) -> Line { Line(.b, mood, t) }
    private static func cat(_ mood: String, _ t: String) -> Line { Line(.cat, mood, t) }
    private static func gran(_ mood: String, _ t: String) -> Line { Line(.gran, mood, t) }

    private static let lines: [Kind: [PersonID: (asks: [Line], thanks: [Line])]] = [
        .wall: [
            .b: ([
                b("thinking", "This wall has looked at us long enough. Any colour you like."),
                b("happy", "I've moved everything a little to the left. It's not the furniture. It's the wall."),
                b("love", "What would this wall wear, if it could choose? You choose."),
            ], [
                b("love", "Look at it! I'm never moving anything again."),
                b("happy", "Same room, new room. How do you do that?"),
                b("proud", "I've leaned on it twice already. It holds up beautifully."),
            ]),
            .gran: ([
                gran("thinking", "These walls have seen enough of themselves, darling. Surprise them."),
                gran("happy", "A wall ought to be worth waking up to. Do as you please with this one."),
            ], [
                gran("love", "Now that's a wall worth waking up to."),
                gran("proud", "Splendid, darling. The whole attic sits up straighter."),
            ]),
        ],
        .floor: [
            .a: ([
                a("happy", "Something new underfoot? I'll move everything. Probably."),
                a("proud", "I measured the floor. Twice. It's exactly the right size for something new."),
            ], [
                a("proud", "I'll put everything back tomorrow. Tonight I'm just walking on it."),
                a("happy", "New floor, same old feet. They're delighted."),
            ]),
            .cat: ([
                cat("thinking", "(Sits in the middle of the floor. Looks at it. Looks at you.)"),
                cat("calm", "(Pats the floorboards with one paw. Very meaningfully.)"),
            ], [
                cat("happy", "(Lies down in the very middle of the new floor. Approved.)"),
                cat("love", "(Flops down on the new floor. Plans to stay.)"),
            ]),
        ],
        .drawing: [
            .b: ([
                b("happy", "Draw something for this wall? A cup, a cat, a squiggle. I'll find the nail."),
                b("love", "There's a bare bit of wall in here just the size of one of your drawings."),
            ], [
                b("love", "It's ours. It's so very ours."),
                b("happy", "Now the wall has something to say. I agree with all of it."),
            ]),
            .gran: ([
                gran("proud", "A bare wall is a wasted wall, darling. Hang something of yours."),
                gran("happy", "I've told the whole street we have an artist. Now they want proof."),
            ], [
                gran("love", "Now the attic has an artist of its own."),
                gran("proud", "Hung straight and everything. My knees say the stairs were worth it."),
            ]),
        ],
    ]
}
