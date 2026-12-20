import HearthSound

/// Eight themes, written out by hand. No two share an opening, or a metre and a tempo.
public extension Theme {
    static let all = [firstRoom, worktable, lamplight, kitchen, nursery, attic, garden, smallHours]

    /// Two people, a few boxes and a very good window. The tune opens like a door, three steps and a look around.
    internal static let firstRoom = Theme(
        name: "first-room", place: .house, metre: .four, centre: 6, light: 5,
        chords: [
            "I": "Fadd9 | Bbadd9 | Fadd9 | Bb/C",
            "A": "Fadd9 | C/E | Dm7 | Bbadd9 | F/A | Gm7 | Bb/C | Fadd9",
            "A2": "Fadd9 | C/E | Dm7 | Bbadd9 | F/A | Bbadd9 | Gm7 C9 | Fadd9",
            "B": "Bbadd9 | C6 | Am7 | Dm7 | Gm7 | Csus | F/A | Bb/C",
            "hook": "Bbmaj7 | F/A",
        ],
        tunes: [
            "A": "A4 C5 F5:1.5 E5:.5 | D5 C5:2 - | A4 C5 D5:1.5 C5:.5 | A4:.5 G4:.5 F4:2 - | A4 C5 F5 A5 | G5:1.5 A5:.5 F5:2 | C5 D5:.5 C5:.5 A4 G4 | F4:3 -",
            "A2": "C5 A4 F5:1.5 E5:.5 | G5 E5 C5:2 | - A4:.5 C5:.5 D5 F5 | D5:3 - | C5 F5 A5:1.5 G5:.5 | F5 D5 Bb4:2 | C5:.5 D5:.5 F5 G5 E5 | F5:3 -",
            "B": "A4:.5 C5:.5 || D5:1.5 F5:.5 A5:2 | G5 E5 C5:2 | C5:1.5 E5:.5 G5:2 | F5 D5 A4:2 | Bb4:.5 C5:.5 D5 F5:2 | E5:.5 F5:.5 G5 C5:2 | A4 C5:.5 D5:.5 C5:2 | -:4",
            "hook": "A4 C5 F5:1.5 G5:.5 | A5:3 -",
        ],
        figures: [
            "strum": Figure(.string, ["0 2 1 3 2 1 3 2", "0 2 1 3 0 2 3 1", "0 1 2 3 2 1 2 1", "0 2 1 3 2 . 1 ."], gain: 0.5, pan: -0.1),
            "few": Figure(.string, ["0 . 2 . 3 . 1 .", "0 . 1 . 2 . 3 .", "0 . 2 . . 3 . .", "0 . 2 . 1 . . ."], gain: 0.5, pan: -0.1, room: 0.45),
            "keys": Figure(.felt, ["0 . 2 . 3 . 2 .", "0 . 12 . . 3 . .", "0 . 2 3 . . 1 .", "0 . 12 . . . 2 ."], gain: 0.36, pan: 0.1, room: 0.45),
            "bass": Figure(.bass, ["r . . . . . . .", "r . . . . f . .", "r . . . . . f .", "r . . . . . . ."], gain: 0.5, room: 0.1),
            "pad": Figure(.pad, ["012"], gain: 0.26, room: 0.8),
            "drops": Figure(.kalimba, [". . . . . 3' . .", ". . . . . . . .", ". . . 2' . . . .", ". . . . . . 1' ."], gain: 0.16, pan: 0.5, room: 0.9),
            "birds": Figure(.bird, [". . . . . x . .", ". . . . . . . .", ". . . . . . . .", ". . . . . . . ."], gain: 0.07, pan: 0.7, room: 1),
        ],
        forms: [
            Form(72, [.bed("I", "few pad"), .sing("A", Lead(.felt), "strum bass"), .bed("B", "few bass pad"), .rest(2), .sing("A2", Lead(.felt, gain: 1.2), "strum bass pad"), .bed("I", "strum bass birds"), .bed("I", "keys pad")]),
            Form(69, [.bed("I", "keys pad"), .sing("hook", Lead(.string, -1), "keys pad"), .bed("A", "strum bass"), .rest(2), .sing("B", Lead(.string, -1, gain: 0.7), "keys bass pad"), .bed("I", "strum bass drops"), .sing("hook", Lead(.string, -1), "keys bass pad"), .bed("I", "few pad")]),
            Form(75, [.bed("A", "few bass pad"), .sing("A2", Lead(.felt, -1, below: .string, gain: 1.4), "few bass"), .bed("I", "strum bass pad"), .rest(2), .sing("A", Lead(.string, -1, gain: 0.7), "keys bass pad"), .bed("I", "strum bass drops"), .bed("I", "keys bass")]),
            Form(66, [.bed("I", "few pad"), .bed("A", "keys bass pad"), .rest(2), .bed("B", "few bass pad drops"), .bed("A2", "strum bass"), .bed("I", "keys pad drops")]),
        ]
    )

    /// Humming over something half made: a hop up, a step back, and a little further each time.
    internal static let worktable = Theme(
        name: "worktable", place: .board, metre: .four, centre: 6,
        chords: [
            "I": "Cadd9 | Fmaj7 | Cadd9 | Fmaj7",
            "A": "Cadd9 | Am7 | Fmaj7 | Gsus | Cadd9 | Em7 | Fmaj7 Gsus | Cadd9",
            "A2": "Am7 | Dm7 | Dm7 | C/E | Fmaj7 | Em7 | Dm7 Gsus | Cadd9",
            "B": "Fmaj7 | Em7 | Dm7 | Cadd9 | Fmaj7 | Em7 | Dm7 | Gsus",
            "hook": "Cadd9 | Cadd9",
        ],
        tunes: [
            "A": "C4:.5 E4 D4:.5 G4:2 | A4:.5 G4 E4:.5 D4 - | C4:.5 E4 D4:.5 A4:2 | G4:1.5 E4:.5 D4 - | C4:.5 E4 D4:.5 G4 C5 | B4:1.5 A4:.5 G4:2 | A4:.5 G4 F4:.5 E4 D4 | C4:3 -",
            "A2": "A4:.5 G4 E4:.5 G4:2 | F4 E4:.5 D4:.5 C4 - | D4:.5 F4 E4:.5 A4:2 | G4:1.5 F4:.5 E4 - | E4:.5 G4 F4:.5 C5:2 | B4 A4:.5 G4:.5 E4:2 | D4:.5 E4:.5 F4 D4 B3 | C4:3 -",
            "B": "A4:3 G4 | G4:1.5 E4:.5 D4:2 | F4:3 E4 | E4:1.5 D4:.5 C4:2 | A3 C4 E4 G4 | B4:2 G4:2 | A4:1.5 G4:.5 F4 D4 | -:4",
            "hook": "C4:.5 E4 D4:.5 G4 B4 | C5:3 -",
        ],
        figures: [
            "bounce": Figure(.string, ["0 2 . 1 3 2 . 1", "0 2 . 1 3 . 2 .", "0 . 2 1 . 3 2 .", "0 2 . 3 2 . 1 ."], gain: 0.5, pan: -0.1, room: 0.3),
            "chords": Figure(.felt, [". . 12 . . . 23 .", ". . 12 . . 12 . .", "0 . . 2 . . 13 .", ". . 12 . . . 1 ."], gain: 0.36, pan: 0.1),
            "few": Figure(.string, ["0 . . 2 . . 3 .", "0 . 2 . . 1 . .", "0 . . 3 . . 2 .", "0 . . 2 . . 1 ."], gain: 0.54, pan: -0.1, room: 0.4),
            "bass": Figure(.bass, ["r . . . . f . .", "r . . f . . r .", "r . . . . . f .", "r . . . . . . ."], gain: 0.48, room: 0.1),
            "shaker": Figure(.shaker, [". . x . . . x .", ". . x . . x x .", ". x x . . . x .", ". . x . . . . ."], gain: 0.1, pan: 0.45, room: 0.2),
            "pad": Figure(.pad, ["012"], gain: 0.22, room: 0.8),
        ],
        forms: [
            Form(82, [.bed("I", "bounce bass"), .sing("A", Lead(.string, gain: 0.48), "chords bass"), .bed("I", "bounce bass shaker"), .bed("B", "few bass pad"), .rest(2), .sing("A2", Lead(.string, gain: 0.45), "chords bass shaker"), .bed("I", "bounce bass"), .bed("I", "few pad")]),
            Form(79, [.bed("B", "few bass pad"), .sing("hook", Lead(.felt, gain: 1.3), "few bass"), .bed("I", "bounce bass"), .sing("B", Lead(.felt, gain: 1.15), "bounce bass"), .rest(2), .bed("A", "chords bass shaker"), .bed("I", "bounce bass"), .sing("hook", Lead(.felt, gain: 1.3), "bounce bass"), .bed("I", "few bass")]),
            Form(85, [.bed("I", "chords bass"), .bed("B", "bounce bass"), .sing("A2", Lead(.bandura, below: .felt, airy: true, gain: 0.8), "few bass"), .rest(2), .bed("I", "chords bass shaker"), .sing("A", Lead(.felt), "bounce bass"), .bed("A2", "few bass"), .bed("I", "bounce bass")]),
            Form(76, [.bed("I", "few bass"), .bed("A2", "bounce bass"), .bed("B", "few bass pad"), .rest(2), .bed("A", "chords bass"), .bed("I", "bounce bass"), .bed("B", "few bass pad")]),
        ]
    )

    /// The lamps are on and somebody has found the squeeze box. A slow waltz: one long note, then a lean.
    internal static let lamplight = Theme(
        name: "lamplight", place: .evening, metre: .three, centre: 6, light: 6.2,
        chords: [
            "I": "Gadd9 | Cadd9 | Gadd9 | Cadd9",
            "A": "Gadd9 | Em7 | Cadd9 | D/F# | Em7 | Cmaj7 | Dsus | D7",
            "A2": "Gadd9 | B7/F# | Em7 | G/B | Am7 | D7 | Gadd9 | Gadd9",
            "B": "Cadd9 | Cm6 | G/B | Em7 | Am7 | D7 | Gadd9 | Dsus",
            "hook": "D7 | Gadd9",
        ],
        tunes: [
            "A": "A4:3 | B4 G4:2 | E4:3 | F#4 D4:2 | G4:2 A4 | B4:1.5 C5:.5 D5 | A4:3 | -:3",
            "A2": "D5:3 | F#5 D#5:2 | E5:2 D5 | B4:1.5 A4:.5 G4 | E4:.5 A4:.5 C5:2 | B4:1.5 A4:.5 F#4 | G4:3 | -:3",
            "B": "D5 || E5:2.5 D5:.5 | Eb5:2.5 D5:.5 | D5:2 B4 | G4:3 | A4 C5 E5 | D5 C5 A4 | B4:3 | -:3",
            "hook": "A4:3 | B4 G4:2",
        ],
        figures: [
            "waltz": Figure(.felt, [". . 12 . 23 .", ". . 12 . 13 .", ". . 123 . . 2", ". . 12 . 1 ."], gain: 0.38, pan: 0.1, room: 0.5),
            "few": Figure(.felt, ["0 . 1 . 2 .", "0 . . 2 . 1", "0 . 2 . 3 .", "0 . 2 . 1 ."], gain: 0.4, pan: 0.1, room: 0.55),
            "pluck": Figure(.string, ["0 1 2 3 2 1", "0 . 2 3 . 1", "0 2 3 . 2 .", "0 1 2 . 1 ."], gain: 0.46, pan: -0.1, room: 0.45),
            "bass": Figure(.bass, ["r . . . . .", "r . . . f .", "r . . . . .", "r . . . . ."], gain: 0.46, room: 0.1),
            "pad": Figure(.strings, ["012"], gain: 0.16, room: 0.8),
            "drops": Figure(.musicBox, [". . . . 3' .", ". . . . . .", ". . 2' . . .", ". . . . . ."], gain: 0.13, pan: 0.5, room: 0.9),
        ],
        forms: [
            Form(76, [.bed("I", "few bass"), .sing("A", Lead(.reed), "waltz bass"), .sing("A2", Lead(.reed), "waltz bass"), .rest(3), .bed("B", "pluck bass pad"), .bed("I", "waltz bass"), .sing("hook", Lead(.reed), "waltz bass"), .bed("A2", "pluck bass"), .bed("I", "few bass")]),
            Form(73, [.bed("A", "pluck bass"), .sing("B", Lead(.bandura, -1, gain: 0.85), "waltz bass"), .bed("I", "few bass drops"), .rest(3), .sing("hook", Lead(.bandura, -1, gain: 1.3), "waltz bass pad"), .bed("A2", "waltz bass pad"), .bed("I", "pluck bass"), .sing("hook", Lead(.bandura, -1, gain: 1.3), "few bass pad"), .bed("B", "few bass pad")]),
            Form(79, [.bed("I", "waltz bass"), .bed("B", "pluck bass"), .sing("A", Lead(.felt, below: .felt, gain: 0.85), "waltz bass"), .bed("I", "few bass"), .rest(3), .sing("A2", Lead(.reed, -1, gain: 1.9), "pluck bass"), .bed("B", "waltz bass drops"), .bed("I", "pluck bass"), .bed("I", "few bass")]),
            Form(70, [.bed("I", "few pad"), .bed("A", "few bass pad"), .bed("B", "pluck bass"), .rest(3), .bed("A2", "waltz bass drops"), .bed("I", "pluck bass"), .bed("B", "few bass pad"), .bed("I", "pluck bass")]),
        ]
    )

    /// Soup on the stove, the radio on, and a cat who was never on the table. Swung, with a tune that always comes in late.
    internal static let kitchen = Theme(
        name: "kitchen", place: .chapter(1), metre: .four, swing: 0.62, centre: 6, light: 3,
        chords: [
            "I": "C6 | Am7 | Dm7 | G7",
            "A": "C6 | A7 | Dm7 | G7 | C6 | F6 | Dm7 G7 | C6",
            "A2": "C6 | A7/C# | Dm7 | G7 | C6 | F6 | Dm7 G7 | C6",
            "B": "Fmaj7 | F#dim7 | C/G | A7 | Dm7 | G7 | C6 | G7sus",
            "hook": "C6 | C6",
        ],
        tunes: [
            "A": "-:.5 A4:.5 G4:.5 E4:.5 G4 - | -:.5 A4:.5 G4:.5 E4:.5 C#4 - | D4:.5 F4:.5 A4:1.5 G4:.5 F4 | D4:3 - | -:.5 A4:.5 G4:.5 E4:.5 G4 C5 | A4:1.5 G4:.5 F4:2 | E4:.5 F4:.5 A4 G4:.5 F4:.5 B3 | C4:2 -:2",
            "A2": "-:.5 E4:.5 F4:.5 F#4:.5 G4 - | -:.5 G4:.5 F#4:.5 E4:.5 C#4 - | -:.5 D4:.5 F4:.5 A4:.5 C5 A4 | F4:.5 E4:.5 D4 B3 - | C4:.5 E4:.5 G4 A4 C5 | A4 C5:.5 A4:.5 F4:2 | -:.5 E4:.5 F4:.5 A4:.5 G4 B3 | C4:2 -:2",
            "B": "A4:3 G4 | A4:1.5 B4:.5 C5:2 | G4:3 E4 | C#4:3 - | F4:1.5 E4:.5 D4 A4 | G4:1.5 F4:.5 D4 F4 | E4:3 - | -:4",
            "hook": "-:.5 A4:.5 G4:.5 E4:.5 G4 A4 | C5:2 -:2",
        ],
        figures: [
            "comp": Figure(.string, [". . 123 . . . 123 .", ". . 123 . . 123 . .", ". . 123 . . 2 13 .", ". . 123 . . . 12 ."], gain: 0.3, pan: -0.1, room: 0.2, roll: 0.012),
            "walk": Figure(.bass, ["r . f .", "r . f a", "r f o a", "r . f a"], gain: 0.36, room: 0.1),
            "pick": Figure(.string, ["0 . 2 1 . 3 . 2", "0 . 3 . 1 2 . 1", "0 2 . 1 3 . 2 .", "0 . 2 . 3 . . ."], gain: 0.44, pan: -0.1, room: 0.3),
            "shaker": Figure(.shaker, [". x x . . x x .", ". . x x . . x x", ". x x . . . x .", ". . x . . . x ."], gain: 0.1, pan: 0.45, room: 0.2),
            "keys": Figure(.felt, ["0 . . 2 . . 13 .", ". . 12 . . 3 . 2", "0 . . 12 . . . 3", "0 . . 2 . 1 . ."], gain: 0.36, pan: 0.1, room: 0.35),
            "reeds": Figure(.reed, ["12"], gain: 0.1, pan: 0.3, room: 0.6),
        ],
        forms: [
            Form(96, [.bed("I", "comp walk"), .sing("A", Lead(.bandura, 1, gain: 0.48), "comp walk shaker"), .bed("I", "keys walk"), .rest(3), .bed("B", "keys walk"), .bed("I", "comp walk shaker"), .sing("A2", Lead(.bandura, 1, gain: 0.42), "keys walk shaker"), .bed("A", "comp walk shaker"), .bed("I", "keys walk")]),
            Form(92, [.bed("B", "pick walk"), .sing("hook", Lead(.felt), "comp walk"), .bed("I", "comp walk shaker"), .sing("B", Lead(.reed), "comp walk"), .rest(3), .bed("A2", "comp walk shaker"), .bed("I", "keys walk"), .sing("hook", Lead(.felt), "comp walk"), .bed("I", "pick walk"), .bed("I", "keys walk")]),
            Form(99, [.bed("A", "comp walk shaker"), .bed("I", "pick walk"), .sing("A2", Lead(.felt, gain: 0.8), "comp walk"), .rest(3), .bed("B", "keys walk reeds"), .bed("I", "comp walk shaker"), .sing("A", Lead(.string, below: .string, airy: true, gain: 0.58), "keys walk shaker"), .bed("I", "comp walk"), .bed("A2", "keys walk")]),
            Form(90, [.bed("I", "pick walk"), .bed("B", "comp walk reeds"), .bed("A", "comp walk shaker"), .rest(3), .bed("I", "keys walk"), .bed("A2", "pick walk shaker"), .bed("B", "keys walk"), .bed("I", "comp walk")]),
        ]
    )

    /// Two notes rocking, the way one rocks a cradle, and never more than a hand's width between the highest and the lowest.
    internal static let nursery = Theme(
        name: "nursery", place: .chapter(2), metre: .three, centre: 6, light: 6,
        chords: [
            "I": "F | Bb/F | F | C7sus",
            "A": "F | F/A | Bbadd9 | F/C | Dm7 | Gm7 | C7sus | F",
            "A2": "Dm7 | F/C | Bbadd9 | C7sus | F/A | Gm7 | C7 | F",
            "B": "Dm | Am/C | Bb | F/A | Gm7 | F/A | Bbadd9 | C7sus",
            "hook": "F | Bbadd9",
        ],
        tunes: [
            "A": "C5:2 A4 | C5:2 A4 | Bb4 D5 C5 | A4:3 | F4:.5 G4:.5 A4 C5 | D5:1.5 C5:.5 Bb4 | A4 G4:1.5 F4:.5 | F4:3",
            "A2": "D5:2 A4 | C5:1.5 Bb4:.5 A4 | Bb4:.5 C5:.5 Bb4 A4 | G4:3 | A4:1.5 Bb4:.5 C5 | Bb4 G4:2 | G4:.5 A4:.5 G4 E4 | F4:3",
            "B": "F4:2 A4 | E4:3 | F4:1.5 E4:.5 D4 | C4:3 | D4:.5 F4:.5 G4 Bb4 | A4 G4 F4 | G4 A4:.5 G4:.5 F4 | G4:3",
            "hook": "C5:2 A4 | Bb4:.5 D5:.5 C5:2",
        ],
        figures: [
            "cradle": Figure(.felt, ["0 . 2 . 1 .", "0 . 2 . 3 .", "0 1 2 . 1 .", "0 . 2 . 1 ."], gain: 0.46, pan: 0.1, room: 0.5),
            "few": Figure(.string, ["0 . . 2 . 1", "0 . 2 . 1 .", "0 . 2 . . 3", "0 . 2 . . ."], gain: 0.5, pan: -0.1, room: 0.5),
            "box": Figure(.mutedBox, ["2 . 3 . 2 .", "3 . 2 . 1 .", "2 . 3 2 . .", "2 . 1 . . ."], gain: 0.42, pan: 0.3, room: 0.7),
            "bass": Figure(.bass, ["r . . . . ."], gain: 0.44, room: 0.15),
            "pad": Figure(.pad, ["012"], gain: 0.22, room: 0.8),
        ],
        forms: [
            Form(60, [.bed("I", "cradle pad"), .sing("A", Lead(.mutedBox, 1, gain: 0.65), "cradle bass"), .bed("I", "few bass"), .bed("I", "cradle bass"), .rest(2), .sing("A2", Lead(.mutedBox, 1, gain: 0.6), "cradle bass"), .bed("B", "few bass pad"), .bed("I", "few pad")]),
            Form(57, [.bed("I", "few pad"), .sing("B", Lead(.felt, gain: 0.7), "box bass"), .bed("A", "cradle bass"), .rest(2), .sing("hook", Lead(.felt, gain: 1.2), "few bass"), .bed("I", "box bass"), .sing("hook", Lead(.felt, -1, gain: 2), "few bass"), .bed("A2", "cradle bass pad")]),
            Form(63, [.bed("B", "cradle bass"), .sing("A2", Lead(.reed, -1, gain: 1.4), "cradle bass"), .bed("I", "box bass"), .bed("I", "few bass pad"), .rest(2), .sing("A", Lead(.string, below: .string, gain: 0.45), "box bass"), .bed("B", "few bass"), .bed("I", "box pad")]),
            Form(56, [.bed("I", "few pad"), .bed("A", "box bass pad"), .rest(2), .bed("B", "cradle bass"), .bed("I", "box bass"), .bed("A2", "few bass pad"), .bed("I", "cradle pad")]),
        ]
    )

    /// Snow on the roof and forty boxes with a story each. It bends down to look into one, and finds something. Dorian, with the raised fourth of an old bandura song in passing.
    internal static let attic = Theme(
        name: "attic", place: .chapter(3), metre: .four, centre: 5, light: 3,
        chords: [
            "I": "Dm | G/D | Dm | Am7",
            "A": "Dm7 | Dm7/C | G7/B | Am7 | Fmaj7 | G | C | Dm7",
            "A2": "Dm7 | G/D | Dm7/F | G/B | Am7 | Em7 | F C | Dm7",
            "B": "Dm | G/D | C | Dm7 | Fmaj7 | G | C | Dm",
            "hook": "Dm | Dm",
        ],
        tunes: [
            "A": "A4:3 G4 | F4:.5 G4:.5 E4:2 - | D4 F4:.5 G4:.5 B4:2 | A4:3 - | C5:2 B4 A4 | B4:1.5 A4:.5 G4:2 | E4 G4:.5 F4:.5 E4 C4 | D4:4",
            "A2": "A4:3 C5 | B4:.5 A4:.5 G4:2 - | D4 F4:.5 G4:.5 C5:2 | B4:3 - | C5:2 B4 A4 | B4 G4 E4:2 | F4:1.5 E4:.5 D4 C4 | D4:4",
            "B": "A4:2 G#4:.5 A4:1.5 | G4:1.5 F4:.5 E4 D4 | G4:3 E4 | F4:1.5 E4:.5 D4:2 | A4:2 B4 C5 | D5:2 B4 G4 | A4:1.5 G4:.5 E4 C4 | D4:4",
            "hook": "D4 F4:.5 G4:.5 B4:2 | A4:4",
        ],
        figures: [
            "roll": Figure(.bandura, ["0123 . . . 2 . 1 .", "0123 . . . 1 . 3 .", "0123 . . 2 . . 1 2", "0123 . . . 2 . . ."], gain: 0.32, pan: -0.1, room: 0.5, roll: 0.06),
            "run": Figure(.bandura, ["0 1 2 3 2 1 2 1", "0 1 2 3 . 2 1 .", "0 2 1 2 3 . 2 .", "0 1 2 3 . 2 . ."], gain: 0.38, pan: -0.1, room: 0.45),
            "few": Figure(.felt, ["0 . 1 . 2 . . .", "0 . . 1 . . 2 .", "0 . 2 . 1 . 3 .", "0 . . 2 . . 1 ."], gain: 0.42, pan: 0.1, room: 0.5),
            "bass": Figure(.bass, ["r . . . . . . .", "r . . . f . . .", "r . . . . . . ."], gain: 0.46, room: 0.15),
            "pad": Figure(.strings, ["012"], gain: 0.17, room: 0.8),
        ],
        forms: [
            Form(66, [.bed("I", "roll pad"), .sing("A", Lead(.lowFelt, gain: 0.85), "roll bass"), .bed("B", "few pad bass"), .rest(2), .sing("hook", Lead(.lowFelt, gain: 0.7), "roll pad"), .bed("I", "run bass"), .sing("A2", Lead(.lowFelt), "roll bass pad"), .bed("I", "roll pad")]),
            Form(63, [.bed("B", "run bass"), .sing("hook", Lead(.lowFelt, gain: 0.7), "roll pad"), .bed("A", "few bass pad"), .rest(2), .sing("B", Lead(.lowFelt), "run bass"), .bed("I", "roll bass pad"), .bed("I", "few pad")]),
            Form(69, [.bed("I", "few bass pad"), .bed("B", "roll bass"), .sing("A2", Lead(.bandura, below: .lowFelt, gain: 0.85), "few bass pad"), .rest(2), .bed("I", "run bass"), .sing("A", Lead(.strings), "roll bass"), .bed("I", "roll pad")]),
            Form(61, [.bed("I", "roll pad"), .bed("B", "few bass pad"), .bed("A", "roll bass pad"), .rest(2), .bed("I", "run bass"), .bed("A2", "few bass pad"), .bed("I", "roll pad")]),
        ]
    )

    /// Lanterns in the trees and the whole street at one table. Two skips on one note, a hop up to the branch, and it swings there.
    internal static let garden = Theme(
        name: "garden", place: .chapter(4), metre: .sixEight, centre: 6,
        chords: [
            "I": "G | F/G | C/G | G | Em7 | C | G/D | D7sus",
            "A": "G | Em7 | Am7 | D | C | G/B | Am7 | D7sus | G | G/B | C | Am7 | G/D | D7 | G | G",
            "A2": "C | Em7 | D/F# | G | G/B | C | Am7 | D7 | Em7 | G/D | C | Am7 | C | D7 | G | G",
            "B": "C | G/B | Em7 | Am7 | C | D | Am7 | D7sus | C | G/B | Am7 | D | C | D7 | G | G",
            "hook": "G | G",
        ],
        tunes: [
            "A": "G4 G4 B4 E5:2 D5 | B4:5 - | A4 A4 C5 F#5:2 E5 | D5:5 - | G5:3 E5:2 C5 | D5:2 B4 G4:3 | E5:2 D5 C5 B4 C5 | A4:5 - | G4 G4 B4 E5:2 D5 | G5:3 D5:2 E5 | C5:5 - | A4:2 C5 E5:3 | D5:3 B4:2 G4 | A4:2 C5 B4 A4 F#4 | G4:5 - | -:6",
            "A2": "E4 E4 G4 C5:2 B4 | G4:5 - | F#4 F#4 A4 D5:2 C5 | B4:5 - | B4 B4 D5 G5:2 F#5 | E5:3 C5:3 | A4:2 C5 E5:2 C5 | D5:5 - | E5:3 D5:2 B4 | D5:5 - | C5 B4 A4 G4:3 | A4:5 - | G4:2 B4 C5:2 E5 | D5:2 B4 A4:3 | G4:5 - | -:6",
            "B": "A4 C5 || E5:5 D5 | B4:5 - | G4 A4 B4 D5:3 | C5:5 - | E5:5 G5 | F#5:3 D5:3 | C5:3 A4:2 G4 | A4:5 - | G5:5 E5 | D5:3 B4:3 | A4:2 B4 C5:2 E5 | D5:5 - | E5:3 C5:2 B4 | A4:2 C5 F#4:3 | G4:5 - | -:6",
            "hook": "G4 G4 B4 E5:2 D5 | G5:6",
        ],
        figures: [
            "lilt": Figure(.bandura, ["0 2 3 1 3 2", "0 2 3 1 . 2", "0 . 2 1 . 3", "0 2 . 1 . 2"], gain: 0.4, pan: -0.1),
            "few": Figure(.string, ["0 . 2 . . 1", "0 . . 2 . 3", "0 . 2 3 . .", "0 . 2 . . ."], gain: 0.56, pan: -0.1, room: 0.4),
            "oom": Figure(.felt, [". . 12 . . 12", ". . 12 . . 23", ". . 12 . 1 2", ". . 12 . . 1"], gain: 0.36, pan: 0.1),
            "bass": Figure(.bass, ["r . . f . .", "r . . . . .", "r . . f . r", "r . . . . ."], gain: 0.46, room: 0.1),
            "pad": Figure(.pad, ["012"], gain: 0.2, room: 0.8),
            "birds": Figure(.bird, [". . . . . .", ". . x . . .", ". . . . . .", ". . . . . .", ". . . . . ."], gain: 0.07, pan: 0.7, room: 1),
        ],
        forms: [
            Form(84, [.bed("I", "few bass"), .sing("A", Lead(.kalimba), "lilt bass"), .bed("B", "few bass pad"), .rest(4), .bed("I", "lilt bass birds"), .sing("A2", Lead(.whistle, gain: 1.15), "oom bass"), .bed("I", "lilt bass"), .bed("I", "few bass birds")]),
            Form(81, [.bed("I", "lilt bass"), .sing("A2", Lead(.string, -1, gain: 0.6), "oom bass"), .bed("I", "few bass pad"), .rest(4), .bed("I", "oom bass"), .sing("B", Lead(.string, -1, gain: 0.65), "oom bass"), .bed("A", "lilt bass"), .bed("I", "few bass")]),
            Form(87, [.bed("B", "oom bass"), .sing("A", Lead(.reed, -1, gain: 2.4), "few bass"), .bed("I", "lilt bass"), .rest(4), .bed("I", "oom bass birds"), .sing("B", Lead(.bandura, -1, gain: 1.2), "few bass"), .bed("A2", "lilt bass"), .bed("I", "oom bass")]),
            Form(78, [.bed("I", "few pad"), .bed("A", "lilt bass"), .bed("I", "oom bass birds"), .rest(4), .bed("B", "few bass pad"), .bed("A2", "lilt bass"), .bed("I", "oom bass"), .bed("I", "few bass pad")]),
        ]
    )

    /// Everybody's asleep. A note, and a long time later another one. There's hardly a tune, so every form goes its own way through the chords.
    internal static let smallHours = Theme(
        name: "small-hours", place: .night, metre: .four, centre: 7, light: 1.5,
        chords: [
            "I": "Am9 | Fmaj7 | Am9 | Fmaj7",
            "I2": "Cadd9 | Em7 | Cadd9 | Em7",
            "I3": "Dm9 | Am9/C | Dm9 | Em7",
            "I4": "Fmaj7 | G | Am9 | G/B",
            "A": "Am9 | Am9/G | Fmaj7 | C/E | Dm9 | Fmaj7 | Am9 | Am9",
            "A2": "Fmaj7 | Fmaj7 | Em7 | Em7 | Dm9 | Dm9 | Am9 | Am9",
            "B": "Dm9 | Dm9 | Am9 | Am9 | F6 | C/E | Am9/C | Em7",
            "wheel": "Dm9 | G | Cadd9 | Fmaj7 | Dm9 | Em7 | Am9 | Am9",
            "river": "Am9 | Am9 | C/G | C/G | Fmaj7 | Fmaj7 | G | Em7",
            "bridge": "Dm9 | Fmaj7/C | G/B | Em7 | Am9 | Fmaj7 | Dm9 | Em7",
            "lantern": "Fmaj7 | G | Em7 | Am9 | Dm9 | G | Cadd9 | Cadd9",
            "stairs": "Cadd9 | G/B | Am9 | Em7/G | Fmaj7 | C/E | Dm9 | Em7",
            "moon": "Dm9 | Dm9 | G | G | Cadd9 | Cadd9 | Fmaj7 | Em7",
            "hook": "Am9 | Fmaj7",
        ],
        tunes: [
            "A": "E4:4 | -:2 B4:2 | A4:4 | -:2 G4:2 | A4:4 | -:2 C5:2 | B4:4 | -:4",
            "A2": "C5:4 | -:2 A4:2 | B4:4 | -:2 G4:2 | F4:4 | -:2 E4:2 | A4:4 | -:4",
            "B": "D4:4 | -:2 A4:2 | G4:4 | -:2 E4:2 | F4:4 | -:2 G4:2 | E4:4 | -:4",
            "hook": "E4:2 B4:2 | A4:2 C5:2",
        ],
        figures: [
            "pad": Figure(.pad, ["0123"], gain: 0.44, room: 0.9),
            "wide": Figure(.pad, ["021'3'"], gain: 0.42, room: 0.9),
            "warm": Figure(.strings, ["0123"], gain: 0.37, room: 0.9),
            "silk": Figure(.strings, ["021'3'"], gain: 0.32, room: 0.9),
            "low": Figure(.bass, ["r"], gain: 0.3, room: 0.3),
            "far": Figure(.lowFelt, [". . . . . . 3 .", ". . . . 2 . . .", ". . 1' . . . . .", "0' . . . . . . ."], gain: 0.4, pan: 0.1, room: 0.9),
            "stars": Figure(.musicBox, [". . . . 2' . . .", ". . . . . . 3' .", ". . 1' . . . . .", ". . 2' . . . . ."], gain: 0.08, pan: 0.4, room: 0.95),
            "string": Figure(.bandura, ["0 . . . 2 . . .", "0 . 3 . . . . .", ". . 1 . . . 2 .", "0 . . . . . 1 ."], gain: 0.26, pan: -0.2, room: 0.8),
        ],
        forms: [
            Form(56, [.bed("I", "pad far"), .sing("A", Lead(.felt, gain: 1.5), "pad low"), .bed("I", "wide far"), .rest(2), .bed("wheel", "warm far"), .bed("I", "pad stars")]),
            Form(54, [.bed("river", "warm stars low"), .sing("A2", Lead(.lowFelt, gain: 1.15), "warm low"), .rest(2), .bed("I2", "silk stars"), .bed("bridge", "warm far low")]),
            Form(58, [.bed("I3", "wide string"), .sing("B", Lead(.bandura, gain: 1.4), "pad low"), .bed("lantern", "pad string"), .rest(2), .bed("I3", "wide far low"), .bed("I3", "pad string")]),
            Form(52, [.bed("I4", "silk far"), .bed("stairs", "wide stars low"), .rest(2), .bed("moon", "warm far"), .bed("I4", "silk stars")]),
        ]
    )
}
