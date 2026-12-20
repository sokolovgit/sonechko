import Foundation
import HearthSound

/// One way through a theme, worked out down to every single note.
public struct Arrangement {
    package enum Voice { case tune, second, others }
    package struct Sound {
        package let instrument: Instrument, pitch: Int
        package let at: Double
        package var hold: Double
        package let gain: Double, pan: Double, room: Double
        package var part = Voice.others
    }
    /// A part as it ended up in time.
    package struct Section {
        package let part: Part
        package let bars: Range<Int>
        package let chords: [Chord]
        package let tune: Tune?

        /// What the singer holds at a beat of this part.
        func pitch(at beat: Double) -> Int? {
            tune?.notes.last { $0.at <= beat + 0.01 && $0.at + $0.length > beat + 0.01 }.map { $0.pitch + (part.lead?.octave ?? 0) * 12 }
        }
        /// And the long notes over a stretch of it.
        func sung(from start: Double, to end: Double) -> [Int] {
            tune?.notes.filter { $0.length >= 1 && $0.at < end && $0.at + $0.length > start }.map { $0.pitch + (part.lead?.octave ?? 0) * 12 } ?? []
        }
    }

    /// Beats to seconds: swung if the theme swings, and a little slower where a tune or the whole piece comes to its end.
    private struct Clock {
        private(set) var starts = [0.0]
        private let beats: Double, swing: Double

        init(_ theme: Theme, _ form: Form, _ sections: [Section]) {
            beats = Double(theme.metre.beats)
            swing = theme.swing
            let bars = sections.last!.bars.upperBound, length = 60 / form.tempo / theme.metre.division * beats
            var stretch = [Double](repeating: 1, count: bars + 1)
            for section in sections where section.tune != nil { stretch[section.bars.upperBound - 1] += 0.025 }
            // The last bars slow down, and one more is there for the final chord.
            for (i, more) in [0.3, 0.12, 0.06, 0.02].enumerated() { stretch[bars - i] += more }
            for s in stretch { starts.append(starts.last! + length * s) }
        }

        func callAsFunction(_ beat: Double) -> Double {
            let bar = Int(beat / beats), inside = beat - Double(bar) * beats, whole = inside.rounded(.down), part = inside - whole
            let swung = part < 0.5 ? part * 2 * swing : swing + (part - 0.5) * 2 * (1 - swing)
            return starts[bar] + (whole + swung) / beats * (starts[bar + 1] - starts[bar])
        }
    }

    public let sheet: LeadSheet
    /// Seconds, with the last note ringing out.
    public let length: Double
    package let theme: Theme, form: Form
    package private(set) var sounds: [Sound] = []
    package private(set) var sections: [Section] = []
    private let clock: Clock
    private var dice: Noise

    public init(_ theme: Theme, form number: Int) {
        let form = theme.forms[number - 1], beats = Double(theme.metre.beats)
        var sections: [Section] = [], bar = 0
        for part in form.parts {
            let chords = part.chords.map { Notation.chords(theme.chords[$0]!, beats: beats) } ?? []
            let count = chords.last.map { Int(($0.at + $0.length) / beats + 0.01) } ?? part.bars
            sections.append(Section(part: part, bars: bar..<bar + count, chords: chords, tune: part.tune.map { Notation.tune(theme.tunes[$0]!) }))
            bar += count
        }
        let clock = Clock(theme, form, sections), last = sections.last { $0.tune != nil }?.part.tune ?? "A"
        var chords: [LeadSheet.Chord] = []
        for section in sections {
            let start = Double(section.bars.lowerBound) * beats
            if section.chords.isEmpty { chords.append(.init(at: Self.milliseconds(clock(start)), tones: [])) }
            for chord in section.chords { chords.append(.init(at: Self.milliseconds(clock(start + chord.at)), tones: chord.tones.sorted())) }
        }
        chords.append(.init(at: Self.milliseconds(clock.starts[bar]), tones: theme.home.tones.sorted()))
        sheet = LeadSheet(bars: clock.starts.dropLast().map(Self.milliseconds), chords: chords, tune: Self.forMerges(Notation.tune(theme.tunes[last]!).notes).map(\.pitch), hook: Self.hook(of: theme))
        length = max(clock.starts[bar] + 3, clock.starts[bar + 1]) + 3
        dice = Noise(UInt64(number) &* 977 &+ theme.name.utf8.reduce(7) { $0 &* 31 &+ UInt64($1) })
        self.theme = theme
        self.form = form
        self.sections = sections
        self.clock = clock

        for (i, section) in sections.enumerated() where !section.chords.isEmpty { play(section, isReturn: i > 0 && sections[i - 1].chords.isEmpty) }
        end(after: bar)
    }

    /// When nothing plays, in seconds.
    package var rests: [Range<Double>] { sections.filter(\.chords.isEmpty).map { clock.starts[$0.bars.lowerBound]..<clock.starts[$0.bars.upperBound] } }

    private static func milliseconds(_ t: Double) -> Double { (t * 1000).rounded() / 1000 }

    // MARK: For the game

    /// Moves a tune by octaves to where merges play.
    private static func forMerges(_ notes: [Note]) -> [Note] {
        let middle = Double(notes.reduce(0) { $0 + $1.pitch }) / Double(notes.count), up = Int(((16 - middle) / 12).rounded()) * 12
        return notes.map { Note(at: $0.at, length: $0.length, pitch: $0.pitch + up) }
    }

    /// Everything merges and wishes may need to play a theme. A wish bends a note down where it would clash.
    static func pitches(of theme: Theme) -> [Int] {
        theme.tunes.values.flatMap { forMerges(Notation.tune($0).notes).map(\.pitch) } + hook(of: theme).flatMap { [$0.pitch, $0.pitch - 1] }
    }

    static func hook(of theme: Theme) -> [LeadSheet.Note] {
        let notes = forMerges(Notation.tune(theme.tunes["hook"]!).notes), first = notes[0].at
        // As quick as the shortest note allows, and over in about a second.
        let shortest = zip(notes, notes.dropFirst()).map { $1.at - $0.at }.min() ?? 1, pace = min(0.15 / shortest, 1.1 / max(1, notes.last!.at - first))
        var hook = notes.map { LeadSheet.Note(at: milliseconds(($0.at - first) * pace), pitch: $0.pitch) }
        // A wish is good news, so it ends at the top. If the tune doesn't, the chord has a note for that.
        let top = hook.map(\.pitch).max()!
        if hook.last!.pitch < top { hook.append(.init(at: hook.last!.at + 0.17, pitch: (top + 1..<top + 12).first(where: theme.home.has)!)) }
        return hook
    }

    // MARK: Playing

    private mutating func late() -> Double { 0.012 + dice.white() * 0.01 }
    private mutating func touch(_ gain: Double) -> Double { gain * (1 + dice.white() * 0.12) }
    private mutating func chance(_ p: Double) -> Bool { (dice.white() + 1) / 2 < p }

    /// Louder on the beats that carry weight.
    private func weight(_ beat: Double) -> Double {
        let inBar = beat.truncatingRemainder(dividingBy: Double(theme.metre.beats))
        return theme.metre.strong.contains(inBar) ? 1 : inBar == inBar.rounded() ? 0.84 : 0.72
    }

    /// A steady note that the next chord shares is held, or the whole harmony would sag at every bar line.
    private mutating func add(_ sound: Sound) {
        guard sound.instrument.isSteady, let before = sounds.lastIndex(where: { $0.instrument == sound.instrument && $0.pitch == sound.pitch && abs($0.at + $0.hold - sound.at) < 0.05 }), sounds[before].hold < 16
        else { return sounds.append(sound) }
        sounds[before].hold += sound.hold
    }

    private mutating func play(_ section: Section, isReturn: Bool) {
        let basses = Notation.basses(section.chords), beats = Double(theme.metre.beats), place = Self.place(of: section, theme)
        let voicings = Notation.voicings(section.chords, around: place.centre)
        // How much of each bar belongs to the singer. Everyone else steps back there, and fills in where a note is held or the singer breathes.
        let sung = (0..<section.bars.count).map { bar in section.tune?.notes.filter { Int(max(0, $0.at) / beats) == bar }.count ?? 0 }
        for name in section.part.figures {
            let figure = theme.figures[name]!
            var last = -1, before = -1
            for bar in 0..<section.bars.count {
                let ends = bar % 4 == 3 && section.tune == nil, ways = figure.bars.count
                var pick = ends || ways == 1 ? ways - 1 : Int((dice.white() + 1) / 2 * Double(ways - 1)) % (ways - 1)
                if !ends, ways > 2, pick == last, pick == before { pick = (pick + 1) % (ways - 1) }
                (before, last) = (last, pick)
                play(figure, figure.bars[pick], bar: bar, room: [1, 0.88, 0.72][min(2, sung[bar])], section, voicings, basses, isAbove: place.isAbove, isReturn: isReturn && bar == 0)
            }
        }
        if let tune = section.tune, let lead = section.part.lead { sing(tune, lead, section) }
    }

    private mutating func play(_ figure: Figure, _ pattern: String, bar: Int, room: Double, _ section: Section, _ voicings: [[Int]], _ basses: [Int], isAbove: Bool, isReturn: Bool) {
        let beats = Double(theme.metre.beats), start = Double(section.bars.lowerBound) * beats, words = pattern.split(separator: " ")
        let inBar = section.chords.indices.filter { Int(section.chords[$0].at / beats + 0.001) == bar }
        let steady = words.count == 1
        var hits: [(at: Double, length: Double, word: Substring)] = []
        if steady || (figure.instrument == .bass && inBar.count > 1) {
            hits = inBar.map { (section.chords[$0].at, section.chords[$0].length, words[0]) }
        } else {
            let step = beats / Double(words.count), filled = words.indices.filter { words[$0] != "." }
            for (k, i) in filled.enumerated() {
                let next = k + 1 < filled.count ? filled[k + 1] : words.count
                hits.append((Double(bar) * beats + Double(i) * step, Double(next - i) * step, words[i]))
            }
        }
        for hit in hits {
            let strength = weight(hit.at)
            // Nobody plays every light note every time.
            if strength < 0.8, words.count > 4, chance(0.06) { continue }
            let k = section.chords.lastIndex { $0.at <= hit.at + 0.001 } ?? 0, from = clock(start + hit.at), hold = clock(start + hit.at + hit.length) - from
            let gain = touch(figure.gain * (steady ? 1 : strength) * room), delay = steady ? 0 : late()
            let next = k + 1 < basses.count ? basses[k + 1] : basses[0], singer = steady ? nil : section.pitch(at: hit.at)
            let notes = voicings[k].map { Self.aside($0, from: singer, isAbove) }, sung = steady ? section.sung(from: hit.at, to: hit.at + hit.length) : []
            // Nobody holds a note right beside one that's sung for long.
            for (i, pitch) in Self.pitches(hit.word, notes, basses[k], next, section.chords[k]).enumerated() where !sung.contains(where: { [1, 13].contains(abs($0 - pitch)) }) {
                // After a silence the voices come back one by one, a beat apart.
                let wait = isReturn && figure.instrument.isSteady ? min(hold / 2, clock(start + hit.at + Double(i)) - from) : delay + Double(i) * figure.roll
                add(Sound(instrument: figure.instrument, pitch: pitch, at: from + wait, hold: hold - (steady ? wait : 0), gain: gain, pan: pan(figure, pitch, i), room: figure.room))
            }
        }
    }

    /// Low notes sit a little to the left and high ones to the right, as if one sat at the instrument.
    private func pan(_ figure: Figure, _ pitch: Int, _ i: Int) -> Double {
        switch figure.instrument {
        case .pad, .strings, .reed: [-0.5, 0, 0.5, 0.1][min(i, 3)]
        case .bass, .shaker, .bird: figure.pan
        default: max(-0.6, min(0.6, figure.pan + Double(pitch - 6) * 0.04))
        }
    }

    /// Where the accompaniment goes: below the singer if there's room, above if the singer is low, and wherever the theme likes it when nobody sings.
    private static func place(of section: Section, _ theme: Theme) -> (centre: Double, isAbove: Bool) {
        guard let tune = section.tune, let lead = section.part.lead else { return (theme.centre, false) }
        let middle = Double(tune.notes.reduce(0) { $0 + $1.pitch }) / Double(tune.notes.count) + Double(lead.octave * 12)
        return middle < 4 ? (middle + 9, true) : (min(theme.centre, max(-3, middle - 8)), false)
    }

    /// Nobody plays the singer's note, or on the wrong side of it. Nil when there's no room left.
    private static func aside(_ pitch: Int, from singer: Int?, _ isAbove: Bool) -> Int? {
        guard let singer else { return pitch }
        var pitch = pitch
        while isAbove, pitch < singer + 3 { pitch += 12 }
        while !isAbove, pitch > singer - 3 { pitch -= 12 }
        return (-13...19).contains(pitch) ? pitch : nil
    }

    private static func pitches(_ word: Substring, _ notes: [Int?], _ bass: Int, _ next: Int, _ chord: Chord) -> [Int] {
        var out: [Int?] = []
        for c in word {
            switch c {
            case "r": out.append(bass)
            case "f": out.append(!chord.has(bass + 7) ? bass + 12 : bass > -13 ? bass - 5 : bass + 7)
            case "a": out.append(next > bass ? next - 1 : next < bass ? next + 1 : bass + 7)
            case "o": out.append(bass + 12)
            case "'": out[out.count - 1] = out.last!.map { $0 + 12 }
            case "x": out.append(0)
            default: out.append(notes[c.wholeNumberValue!])
            }
        }
        return out.compactMap(\.self)
    }

    private mutating func sing(_ tune: Tune, _ lead: Lead, _ section: Section) {
        let beats = Double(theme.metre.beats), start = Double(section.bars.lowerBound) * beats, phrase = Double(tune.bars.count) / 2 * beats
        var notes = tune.notes
        if lead.airy {
            // Light notes go, and the one before rings on instead.
            for i in notes.indices.dropFirst().dropLast().reversed() where notes[i].length <= 1 && weight(notes[i].at) < 1 && chance(0.4) {
                notes[i - 1].length += notes[i].length
                notes.remove(at: i)
            }
        }
        for (i, note) in notes.enumerated() {
            let place = (max(0, note.at) / phrase).truncatingRemainder(dividingBy: 1), isLast = i + 1 == notes.count || notes[i + 1].at - note.at > note.length + 0.4
            // A phrase leans towards its middle and lets go at the end.
            let shape = (0.84 + 0.2 * sin(.pi * min(1, place * 1.1))) * (isLast ? 0.86 : 1) * (0.9 + 0.1 * weight(max(0, note.at)))
            let from = clock(start + note.at), hold = clock(start + note.at + note.length) - from, delay = late()
            let pitch = note.pitch + lead.octave * 12, gain = touch(lead.gain * shape * (section.part.tune == "hook" ? 0.54 : 0.66))
            sounds.append(Sound(instrument: lead.instrument, pitch: pitch, at: from + delay, hold: hold, gain: gain, pan: 0.12, room: 0.5, part: .tune))
            guard let second = lead.below, note.length >= 1, let chord = section.chords.last(where: { $0.at <= max(0, note.at) + 0.001 }),
                  let under = (3...9).first(where: { chord.has(pitch - $0) }) else { continue }
            sounds.append(Sound(instrument: second, pitch: pitch - under, at: from + delay + 0.012, hold: hold, gain: gain * 0.5, pan: -0.25, room: 0.5, part: .second))
        }
    }

    /// The piece comes home: its first chord once more, rolled slowly and left to ring.
    private mutating func end(after bar: Int) {
        guard let section = sections.last(where: { !$0.chords.isEmpty }) else { return }
        let at = clock.starts[bar], hold = max(2.4, clock.starts[bar + 1] - at)
        let chord = Notation.voicings(section.chords + [theme.home], around: theme.centre).last!, low = Notation.basses(section.chords + [theme.home]).last!
        for name in section.part.figures {
            let figure = theme.figures[name]!, isLow = figure.bars[0].contains("r"), steady = figure.bars[0].split(separator: " ").count == 1
            guard figure.instrument != .shaker, figure.instrument != .bird else { continue }
            for (i, pitch) in (isLow ? [low] : Array(chord.prefix(steady ? figure.bars[0].count : 4))).enumerated() {
                add(Sound(instrument: figure.instrument, pitch: pitch, at: at + (steady || isLow ? 0 : Double(i) * 0.11) + 0.02, hold: hold, gain: figure.gain * 0.9, pan: pan(figure, pitch, i), room: figure.room))
            }
        }
    }
}
