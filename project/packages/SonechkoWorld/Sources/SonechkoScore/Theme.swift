import Foundation
import HearthSound

/// What counts as a beat. In 6/8 lengths are written in eighths.
package enum Metre: Sendable {
    case three, four, sixEight

    package var beats: Int { self == .three ? 3 : self == .four ? 4 : 6 }
    /// Beats that carry weight.
    package var strong: [Double] { self == .three ? [0] : self == .four ? [0, 2] : [0, 3] }
    /// Written beats in one beat of the tempo.
    package var division: Double { self == .sixEight ? 3 : 1 }
}

/// A small pattern for the accompaniment. Each text is one bar, split evenly into steps: `0` to `3` are the notes of the chord
/// from low to high, `r` is its bass, `f` the fifth next to it, `o` an octave up, `a` a step towards the next bass, `'` lifts by an octave,
/// `x` is a tap and `.` is nothing.
/// The last bar is kept for the ends of phrases.
struct Figure: Sendable {
    let instrument: Instrument
    let bars: [String]
    var gain = 0.5, pan = 0.0, room = 0.35
    /// Seconds between notes played together, like a thumb going over strings.
    var roll = 0.0

    init(_ instrument: Instrument, _ bars: [String], gain: Double = 0.5, pan: Double = 0, room: Double = 0.35, roll: Double = 0) {
        self.instrument = instrument
        self.bars = bars
        self.gain = gain
        self.pan = pan
        self.room = room
        self.roll = roll
    }
}

/// Who plays the tune, and how.
package struct Lead: Sendable {
    package let instrument: Instrument
    /// Octaves up or down from what's written.
    package var octave = 0
    /// A second voice below, in thirds and sixths.
    var below: Instrument?
    /// Leaves out some of the light notes.
    var airy = false
    var gain = 1.0

    init(_ instrument: Instrument, _ octave: Int = 0, below: Instrument? = nil, airy: Bool = false, gain: Double = 1) {
        self.instrument = instrument
        self.octave = octave
        self.below = below
        self.airy = airy
        self.gain = gain
    }
}

/// A stretch of a piece: some chords, the figures over them, and sometimes a tune.
package struct Part: Sendable {
    /// Nil for silence.
    package let chords: String?
    package let figures: [String]
    package var tune: String?
    package var lead: Lead?
    var bars = 0

    static func bed(_ chords: String, _ figures: String) -> Part { Part(chords: chords, figures: figures.split(separator: " ").map(String.init)) }
    static func sing(_ tune: String, _ lead: Lead, _ figures: String) -> Part { Part(chords: tune, figures: figures.split(separator: " ").map(String.init), tune: tune, lead: lead) }
    static func rest(_ bars: Int) -> Part { Part(chords: nil, figures: [], bars: bars) }
}

/// One way through a theme.
package struct Form: Sendable {
    package let tempo: Double
    package let parts: [Part]
    init(_ tempo: Double, _ parts: [Part]) {
        self.tempo = tempo
        self.parts = parts
    }
}

/// Where a theme is at home. Chapters count from 0.
package enum Place: Equatable, Sendable { case house, board, chapter(Int), evening, night }

/// A place, a season or an hour, as music: chords and tunes written by hand, and four ways to play them. The last way has no tune.
public struct Theme: Sendable {
    public let name: String
    package let place: Place
    package let metre: Metre
    /// Where the off-beat falls: 0.5 is straight, more is swung.
    var swing = 0.5
    /// The middle of the accompaniment, in semitones from middle C.
    var centre = 4.0
    /// How bright the room is: decibels on top.
    package var light = 4.0
    /// Progressions and tunes share names: the tune `A` goes over the chords `A`. `hook` is the two bars that say it all.
    package let chords: [String: String]
    package let tunes: [String: String]
    let figures: [String: Figure]
    package let forms: [Form]

    /// The chord everything comes back to.
    var home: Chord { Notation.chords(chords["I"]!, beats: Double(metre.beats))[0] }
}
