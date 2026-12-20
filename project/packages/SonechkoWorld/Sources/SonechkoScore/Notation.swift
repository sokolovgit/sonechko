import Foundation

/// A note of a tune. Times are in beats, pitches in semitones from middle C.
package struct Note: Equatable {
    package var at: Double, length: Double
    package var pitch: Int
}

/// Eight bars or so of melody. The upbeat, if there is one, starts before beat 0.
package struct Tune {
    package var notes: [Note]
    /// What was written, bar by bar, to compare rhythms and openings.
    package let bars: [[Substring]]
}

package struct Chord: Equatable {
    package let name: String
    /// When it starts and how long it lasts, in beats from the start of its part.
    package var at: Double, length: Double
    let bass: Int
    /// Every pitch it contains, 0 to 11. The first four are the ones to play.
    package let tones: [Int]

    /// A semitone above one of the chord's notes sounds like a mistake.
    package func clashes(with pitch: Int) -> Bool { !has(pitch) && has(pitch - 1) }
    package func has(_ pitch: Int) -> Bool { tones.contains(((pitch % 12) + 12) % 12) }
}

/// Reads music written as text, like `A4 C5:1.5 -:.5 | D5:2 ~ || …`.
/// A note lasts one beat unless it says otherwise, `-` is a rest and `~` holds the last note longer.
/// Whatever stands before `||` is the upbeat.
package enum Notation {
    private static let steps: [Character: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
    private static let shapes: [Substring: [Int]] = [
        "": [0, 4, 7], "add9": [0, 4, 7, 2], "maj7": [0, 4, 7, 11], "6": [0, 4, 7, 9], "7": [0, 4, 7, 10], "9": [0, 4, 10, 2, 7],
        "m": [0, 3, 7], "m7": [0, 3, 7, 10], "m9": [0, 3, 7, 10, 2], "m6": [0, 3, 7, 9], "dim7": [0, 3, 6, 9], "sus": [0, 5, 7, 2], "7sus": [0, 5, 7, 10],
    ]

    /// Splits `F#5` into semitones above C and the rest of the text.
    private static func step(_ text: Substring) -> (Int, Substring) {
        let step = steps[text.first!]!, rest = text.dropFirst()
        switch rest.first {
        case "#": return (step + 1, rest.dropFirst())
        case "b": return (step - 1, rest.dropFirst())
        default: return (step, rest)
        }
    }

    private static func length(_ text: Substring) -> (Substring, Double?) {
        let parts = text.split(separator: ":")
        return (parts[0], parts.count > 1 ? Double("0" + parts[1]) : nil)
    }

    package static func tune(_ text: String) -> Tune {
        var notes: [Note] = []
        func read(_ bar: some StringProtocol, from start: Double) {
            var t = start
            for word in Substring(bar).split(separator: " ") {
                let (name, beats) = length(word), lasts = beats ?? 1
                if name == "~" { notes[notes.count - 1].length += lasts } else if name != "-" {
                    let (p, octave) = step(name)
                    notes.append(Note(at: t, length: lasts, pitch: p + (Int(octave)! - 4) * 12))
                }
                t += lasts
            }
        }
        func beats(_ bar: some StringProtocol) -> Double { Substring(bar).split(separator: " ").reduce(0) { $0 + (length($1).1 ?? 1) } }
        let halves = text.components(separatedBy: "||"), bars = halves.last!.split(separator: "|")
        if halves.count > 1 { read(halves[0], from: -beats(halves[0])) }
        for (i, bar) in bars.enumerated() { read(bar, from: Double(i) * beats(bars[0])) }
        return Tune(notes: notes, bars: bars.map { Substring($0).split(separator: " ") })
    }

    /// Chords of one bar share it equally, unless they say how long they last.
    package static func chords(_ text: String, beats: Double) -> [Chord] {
        text.split(separator: "|").enumerated().flatMap { bar, line in
            let words = line.split(separator: " ").map(length), open = words.filter { $0.1 == nil }.count
            let left = beats - words.reduce(0) { $0 + ($1.1 ?? 0) }
            var t = Double(bar) * beats
            return words.map { name, lasts in
                let parts = name.split(separator: "/"), (root, kind) = step(parts[0]), bass = parts.count > 1 ? step(parts[1]).0 : root
                let length = lasts ?? left / Double(open)
                defer { t += length }
                let tones = shapes[kind]!.map { ($0 + root + 12) % 12 }, low = (bass + 12) % 12
                return Chord(name: String(name), at: t, length: length, bass: low, tones: tones.contains(low) ? tones : tones + [low])
            }
        }
    }

    /// Puts each chord where its notes are close to the one before but not to each other, so that the harmony moves by small steps.
    static func voicings(_ chords: [Chord], around centre: Double) -> [[Int]] {
        var last: [Int]?
        var out: [[Int]] = []
        for chord in chords {
            let tones = chord.tones.prefix(4).sorted(), n = tones.count
            var best: [Int] = [], cheapest = Double.infinity
            for turn in 0..<n * 2 {
                let close: [Int] = (turn..<turn + 4).map { tones[$0 % n] + $0 / n * 12 - 12 }
                let open: [Int] = [close[0], close[2], close[3], close[1] + 12].sorted()
                for notes in [close, open] {
                    var cost = abs(Double(notes.reduce(0, +)) / 4 - centre)
                    // Neighbours held together growl.
                    for i in 0..<3 where notes[i + 1] - notes[i] < 3 { cost += notes[i + 1] - notes[i] == 1 ? 14 : 4 }
                    if let last { for i in 0..<4 { cost += Double(abs(notes[i] - last[i])) } }
                    if cost < cheapest { (best, cheapest) = (notes, cost) }
                }
            }
            last = best
            out.append(best)
        }
        return out
    }

    /// The bass line, each note as near as possible to the last one and inside what a phone can still play.
    static func basses(_ chords: [Chord]) -> [Int] {
        var last = -13
        return chords.map { chord in
            let low = chord.bass - 24, high = chord.bass - 12
            last = low < -20 || (high <= -8 && abs(high - last) < abs(low - last)) ? high : low
            return last
        }
    }
}
