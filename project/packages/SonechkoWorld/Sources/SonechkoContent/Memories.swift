import HearthCore

/// Something she did that people at home talk about afterwards.
public struct Memory: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        case given, eaten, worn, nextDoor, painted, floor, restyled, moved, cooked, drawn, dug

        /// The rarer it is, the sooner it's worth mentioning.
        var rarity: Int {
            switch self {
            case .given, .nextDoor: 0
            case .eaten, .worn, .restyled: 1
            case .moved, .cooked: 2
            case .painted, .floor, .drawn, .dug: 3
            }
        }
    }

    public let kind: Kind
    /// Whoever got it, if somebody did.
    public let person: PersonID?
    /// What it was: an item, a piece of furniture or a dish, ready for a sentence.
    public let about: String
    public var told = 0

    public init(_ kind: Kind, _ about: String = "", for person: PersonID? = nil) {
        self.kind = kind
        self.about = about
        self.person = person
    }

    /// A memory is mentioned twice at most, and the house keeps the last forty.
    public static let tellings = 2, kept = 40
}

public enum Remembering {
    /// "The little moon" becomes "little moon", because the lines bring their own article.
    public static func inSentence(_ name: String) -> String {
        let words = name.hasPrefix("The ") ? String(name.dropFirst(4)) : name
        return words.prefix(1).lowercased() + words.dropFirst()
    }

    /// The index of what's best to talk about: rare things first, then the newest.
    public static func pick(_ memories: [Memory], for who: PersonID, isBaby: Bool) -> Int? {
        memories.indices.filter { memories[$0].told < Memory.tellings && !lines(memories[$0], for: who, isBaby: isBaby).isEmpty }
            .max { (memories[$0].kind.rarity - memories[$0].told * 2, $0) < (memories[$1].kind.rarity - memories[$1].told * 2, $1) }
    }

    /// What somebody could say about it. `{it}` is what it was about, `{name}` whoever got it. `{it}` is never the subject, so one thing and many things both fit.
    public static func lines(_ m: Memory, for who: PersonID, isBaby: Bool = false) -> [String] {
        let mine = m.person == who
        switch who {
        case .cat:
            return switch m.kind {
            case .given: ["(Sits next to the {it}. Owns it all now.)", "(Sniffs at the {it}. Approved.)", "(Is warming the {it}.)"]
            case .eaten: ["(Still looking for crumbs of the {it}.)", "(Knows nothing about the {it}.)"]
            case .worn: ["(Has left some hair on the {it}. A present.)"]
            case .nextDoor: ["(Watched the {it} leave. Blinked once.)"]
            case .painted: ["(Smells of paint. Looks proud.)", "(Leans on the new wall. Looks good there.)"]
            case .floor: ["(Slides across the new floor. On purpose.)"]
            case .restyled: ["(Has slept on the {it}. Twice, to be sure.)"]
            case .moved: ["(Sits where the {it} used to be.)"]
            case .cooked: ["(Was under the table all evening.)"]
            case .drawn: ["(Sits in front of the new picture. Head to one side.)", "(Is sure the picture shows a cat.)"]
            case .dug: ["(Shakes a paw. Earth falls out.)", "(Has brought some of the old wall home. It's on your pillow.)"]
            }
        case .child where isBaby:
            return switch m.kind {
            case .given: ["(Points at the {it}.) Da!", "Ba! (That means the {it}.)"]
            case .eaten: ["(Has some of the {it} behind one ear.)"]
            case .painted: ["(Pats the wall. Very gently.)"]
            case .moved: ["(Looks for the {it} in the old place. Laughs.)"]
            case .cooked: ["Mm! Mm!"]
            case .drawn: ["(Waves at the new picture.)"]
            case .dug: ["(Rubs the table with one thumb. Waits for something to appear.)"]
            default: []
            }
        case .child:
            return switch m.kind {
            case .given: mine ? ["The {it} can sleep in my bed tonight.", "I showed the {it} to everybody at school."] : ["Can I have a turn with the {it}?", "{name} let me hold the {it}. With both hands."]
            case .eaten: ["I had three pieces of the {it}. Don't count.", "When I'm big I'll live on nothing but the {it}."]
            case .worn: mine ? ["I'm never taking off the {it}."] : ["I look like {name} in the {it}. Only shorter."]
            case .nextDoor: ["I waved to the {it} all the way to the corner."]
            case .painted: ["I helped with the wall. Look at my sleeves.", "You can't see my handprint. But it's there."]
            case .floor: ["In socks you can get all the way to the door."]
            case .restyled: ["I was there when the {it} changed. I didn't even blink."]
            case .moved: ["You can hide behind the {it} now. I checked."]
            case .cooked: ["Can we have {it} again tomorrow? And then again?"]
            case .drawn: ["I can draw that too. Only bigger. And with a dragon.", "Can my picture hang next to yours?"]
            case .dug: ["It WAS a castle. Just a small one, with a kitchen.", "I dug in our garden too. I found a worm and half a biscuit."]
            }
        case .gran:
            return switch m.kind {
            case .given: mine ? ["I've told the whole street about the {it}.", "Sit with me and the {it}, darling. It's good company."] : ["I had something like the {it} once. The goat ate it.", "{name} polishes the {it} when nobody's looking."]
            case .eaten: ["I only came to look at the {it}. One thing led to another.", "The best part of the {it} was the second helping."]
            case .worn: mine ? ["I danced in the {it} this morning. Slowly."] : ["{name} looks well in the {it}. Warm ears, warm heart."]
            case .nextDoor: ["Next door they've moved the sofa for the {it}. Quite right."]
            case .painted: ["I sat and looked at that wall until my tea was cold.", "A wall like that makes a person stand up straight."]
            case .floor: ["This floor and I will be dancing on Sunday."]
            case .restyled: ["You've put a new coat on the {it}. I should do the same."]
            case .moved: ["I walked straight into the {it} this morning. My fault. It's better there."]
            case .cooked: ["I had two helpings of {it}. They were small. They were not small."]
            case .drawn: ["I've seen a museum or two. They could use a picture like that.", "I said good night to your picture. It seemed polite."]
            case .dug: ["My knees are still behind the school. The rest of me had a lovely time.", "They cooked for everybody in there, without one single plug. I take my hat off."]
            }
        default:
            let first = who == .a
            switch m.kind {
            case .given:
                if mine {
                    return first
                        ? ["I put the {it} where I can see it from everywhere.", "You made the {it} for me. I've told everybody. Twice.", "If we ever move, I'm carrying the {it} myself.", "I dusted around the {it}. It didn't need dusting."]
                        : ["I said good morning to the {it} today. Don't tell anybody.", "I keep finding reasons to walk past the {it}.", "The whole corner looks different with the {it} in it.", "I moved my chair a little, so I can look at the {it}."]
                }
                return first
                    ? ["{name} won't let anybody else dust the {it}.", "I asked {name} if I could borrow the {it}. We're still negotiating."]
                    : ["{name} talks to the {it}. I've heard it.", "I caught {name} smiling at the {it} again."]
            case .eaten:
                return first
                    ? ["About the {it}. There's nothing left to discuss.", "I saved you a piece of the {it}. Then I ate the piece."]
                    : ["The {it}? What {it}?", "Somebody finished the {it}. I'm looking at {cat}. {cat} is looking at me."]
            case .worn:
                if mine { return first ? ["I'm wearing the {it} until somebody stops me."] : ["The weather can try. I've got the {it}."] }
                return first ? ["{name} sleeps in the {it}. Don't say I said so."] : ["I borrowed the {it} from {name}. {name} doesn't know yet."]
            case .nextDoor:
                return first ? ["I helped to carry the {it} next door. I can't feel my arms. Worth it."] : ["The baker waved at me this morning. I think it was about the {it}."]
            case .painted:
                return first
                    ? ["I keep walking past that wall. On purpose.", "Did you do the wall with your finger? I can tell. I like it."]
                    : ["The new wall makes my tea taste better. Explain that.", "I leaned on the wall too early. Now we match."]
            case .floor:
                return first ? ["The floor squeaks in a new key. I'm getting fond of it."] : ["I walked across the new floor in socks. Very fast. Very far."]
            case .restyled:
                return first ? ["I like what you did to the {it}. I liked it before, too. I'm easy."] : ["I sat down and looked at the {it} for a while. Good choice."]
            case .moved:
                return first ? ["You moved the {it}. I approve.", "Since you moved the {it}, I can open my arms in here. Look."] : ["You moved the {it}! I had the same thought and then a nap."]
            case .cooked:
                return first ? ["{it}. Again soon, please?", "Nobody left anything of the {it}. Not even {cat}."] : ["I woke up thinking about {it}.", "I tried to make {it} myself. We don't talk about it."]
            case .drawn:
                return first ? ["I straightened your picture. It was straight. I wanted to touch it.", "That picture is the first thing I look at in the morning."] : ["Did you draw that? I'd like to live in it.", "I told {cat} what's in the picture. {cat} disagrees."]
            case .dug:
                return first ? ["There's earth in the washing machine. I'm not sorry.", "I keep thinking about that old kitchen. I hope they had good soup."] : ["I found a bit of the old wall in my shoe. It lives on the shelf now.", "We should go digging again. The wall won't do it by itself."]
            }
        }
    }

    public static func line(_ m: Memory, for who: PersonID, isBaby: Bool, names: [PersonID: String], roll: Int) -> String? {
        let all = lines(m, for: who, isBaby: isBaby)
        guard !all.isEmpty else { return nil }
        let text = all[roll % all.count].replacingOccurrences(of: "{it}", with: m.about).replacingOccurrences(of: "{name}", with: m.person.flatMap { names[$0] } ?? "somebody")
        let filled = Story.filled(text, names)
        return filled.prefix(1).uppercased() + filled.dropFirst()
    }
}
