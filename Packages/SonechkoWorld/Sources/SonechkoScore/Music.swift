import Foundation
import HearthSound

/// Three pieces, written out by hand. They're in C, F and G major, so every merge sound fits on top.
public enum Music {
    public static let names = ["board", "home", "evening"]

    public static func render(_ name: String) -> Mix {
        switch name {
        case "home": play(home)
        case "evening": play(evening)
        default: play(board)
        }
    }

    // MARK: Writing

    /// Notes as `C5:1.5`, rests as `-:1`, bars split by `|`.
    private struct Piece {
        let bpm: Double, beats: Int
        let chords: [String: String], tunes: [String: String]
        /// Sections in order: which chords, which tune (if any), who plays it and how full it is.
        let form: [(chords: String, tune: String?, lead: Lead, full: Int)]
        let style: Style
        let birds: Bool
    }
    private enum Lead { case kalimba, musicBox, felt, string }
    private enum Style { case strum, bounce, waltz }

    /// Merging: light on its feet.
    private static let board = Piece(
        bpm: 82, beats: 4,
        chords: [
            "A": "Cadd9 | Am7 | Fmaj7 | Gsus | Cadd9 | Em7 | Fmaj7 | Gsus",
            "B": "Fmaj7 | G6 | Em7 | Am7 | Dm7 | Gsus | Cadd9 | Cadd9",
            "I": "Cadd9 | Fmaj7 | Cadd9 | Fmaj7",
        ],
        tunes: [
            "A": "E5:.5 G5:.5 C6:1 -:1 G5:.5 E5:.5 | A5:1.5 G5:.5 E5:2 | F5:.5 A5:.5 C6:1 -:1 A5:.5 G5:.5 | D5:3 -:1 | E5:.5 G5:.5 C6:1 -:1 D6:.5 C6:.5 | B5:1 G5:1 E5:2 | F5:.5 G5:.5 A5:1 C6:1 A5:1 | G5:3 -:1",
            "A2": "E5:.5 G5:.5 C6:1 -:2 | A5:1 G5:.5 E5:.5 D5:2 | F5:.5 A5:.5 C6:1 E6:1 D6:1 | D6:1 B5:1 G5:2 | -:1 G5:.5 C6:.5 E6:1 D6:.5 C6:.5 | B5:1 G5:1 -:2 | A5:.5 G5:.5 F5:1 A5:1 G5:1 | C5:3 -:1",
            "B": "C5:1 F5:1 A5:1 G5:1 | B4:1 D5:1 G5:2 | B4:.5 D5:.5 G5:1 E5:2 | C5:1 E5:1 A5:2 | D5:.5 F5:.5 A5:1 C6:1 A5:1 | G5:1 F5:1 D5:2 | E5:3 -:1 | -:4",
        ],
        form: [("I", nil, .kalimba, 1), ("A", "A", .kalimba, 1), ("A", "A2", .kalimba, 2), ("I", nil, .kalimba, 1), ("B", "B", .string, 2), ("A", "A", .musicBox, 2), ("I", nil, .kalimba, 0), ("B", "B", .kalimba, 3), ("A", "A2", .kalimba, 3), ("I", nil, .kalimba, 1), ("I", nil, .kalimba, 0)],
        style: .bounce, birds: false
    )

    /// The house by day: warm strings and an open window.
    private static let home = Piece(
        bpm: 72, beats: 4,
        chords: [
            "A": "Fadd9 | C/E | Dm7 | Bbadd9 | F/A | Gm7 | Bb/C | Fadd9",
            "B": "Bbadd9 | C6 | Am7 | Dm7 | Gm7 | Csus | Fadd9 | Csus",
            "I": "Fadd9 | Bbadd9 | Fadd9 | Bb/C",
        ],
        tunes: [
            "A": "A4:1 C5:1 F5:1.5 E5:.5 | D5:1 C5:2 -:1 | A4:1 C5:1 D5:1.5 C5:.5 | A4:.5 G4:.5 F4:2 -:1 | A4:1 C5:1 F5:1.5 G5:.5 | F5:1 D5:2 -:1 | C5:1 D5:.5 C5:.5 A4:1 G4:1 | F4:3 -:1",
            "A2": "A4:1 C5:1 F5:1.5 E5:.5 | G5:1 E5:1 C5:2 | -:1 A4:.5 C5:.5 D5:1 F5:1 | D5:3 -:1 | C5:1 F5:1 A5:1.5 G5:.5 | F5:1 D5:1 Bb4:2 | C5:.5 D5:.5 F5:1 G5:1 E5:1 | F5:3 -:1",
            "B": "D5:1.5 F5:.5 A5:2 | G5:1 E5:1 C5:2 | C5:1.5 E5:.5 G5:2 | F5:1 D5:1 A4:2 | Bb4:1 D5:1 F5:1 D5:1 | C5:1 D5:.5 F5:.5 G5:2 | A5:1 G5:.5 F5:.5 C5:2 | -:4",
        ],
        form: [("I", nil, .felt, 1), ("A", "A", .felt, 1), ("A", "A2", .kalimba, 2), ("I", nil, .felt, 0), ("B", "B", .felt, 2), ("A", "A", .kalimba, 2), ("I", nil, .felt, 1), ("B", "B", .musicBox, 3), ("A", "A2", .felt, 3), ("I", nil, .felt, 1), ("I", nil, .felt, 0)],
        style: .strum, birds: true
    )

    /// Late, with the lamps on: a slow waltz.
    private static let evening = Piece(
        bpm: 76, beats: 3,
        chords: [
            "A": "Gadd9 | D/F# | Em7 | Cadd9 | G/B | Am7 | Dsus | D",
            "B": "Cadd9 | D | Bm7 | Em7 | Cadd9 | Am7 | Dsus | Gadd9",
            "I": "Gadd9 | Cadd9 | Gadd9 | Cadd9",
        ],
        tunes: [
            "A": "B4:2 D5:1 | A4:3 | G4:2 B4:1 | E4:2 -:1 | D4:1 G4:1 B4:1 | C5:2 B4:1 | A4:3 | -:3",
            "A2": "B4:2 D5:1 | F#5:2 E5:1 | D5:2 B4:1 | G4:3 | G4:1 B4:1 D5:1 | E5:2 C5:1 | B4:1 A4:2 | -:3",
            "B": "E5:2 D5:1 | A4:2 B4:1 | D5:3 | B4:2 G4:1 | E4:1 G4:1 C5:1 | B4:2 A4:1 | A4:1 G4:1 F#4:1 | G4:3",
        ],
        form: [("I", nil, .felt, 0), ("A", "A", .felt, 1), ("A", "A2", .felt, 1), ("B", "B", .felt, 2), ("I", nil, .felt, 0), ("A", "A", .musicBox, 2), ("B", "B", .felt, 2), ("A", "A2", .felt, 1), ("I", nil, .felt, 0), ("B", "B", .musicBox, 1), ("I", nil, .felt, 0), ("I", nil, .felt, 0)],
        style: .waltz, birds: false
    )

    // MARK: Playing

    private static let steps: [Character: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]

    /// Semitones from C in the same octave.
    private static func pitch(_ text: Substring) -> (Int, Substring) {
        var rest = text.dropFirst(), p = steps[text.first!]!
        if rest.first == "#" { p += 1; rest = rest.dropFirst() } else if rest.first == "b" { p -= 1; rest = rest.dropFirst() }
        return (p, rest)
    }

    /// Bass note and chord notes in semitones from middle C, voiced close together.
    private static func chord(_ text: String) -> (bass: Int, notes: [Int]) {
        let parts = text.split(separator: "/"), (root, kind) = pitch(parts[0])
        let shape: [Int] = switch kind {
        case "add9": [0, 4, 7, 14]
        case "m7": [0, 3, 7, 10]
        case "maj7": [0, 4, 7, 11]
        case "6": [0, 4, 7, 9]
        case "sus": [0, 5, 7, 14]
        default: [0, 4, 7, 12]
        }
        let bass = parts.count > 1 ? pitch(parts[1]).0 : root
        // Keep every chord in the same octave, so the harmony moves gently.
        let notes = shape.map { n in var p = root + n - 12; while p < -5 { p += 12 }; while p > 9 { p -= 12 }; return p }.sorted()
        return (bass - 24 + (bass > 7 ? -12 : 0), notes)
    }

    private static func play(_ piece: Piece) -> Mix {
        let beat = 60 / piece.bpm, bar = beat * Double(piece.beats)
        let bars = piece.form.reduce(0) { $0 + piece.chords[$1.chords]!.split(separator: "|").count }
        let mix = Mix(seconds: Double(bars) * bar + 5)
        var human = Noise(UInt64(piece.bpm)), index = 0
        func late() -> Double { human.white() * 0.011 + 0.012 }
        func touch(_ v: Double) -> Double { v * (1 + human.white() * 0.13) }
        func hz(_ n: Int) -> Double { Synth.hz(Double(n)) }

        for part in piece.form {
            let chords = piece.chords[part.chords]!.split(separator: "|").map { chord($0.trimmingCharacters(in: .whitespaces)) }
            let tune = part.tune.map { piece.tunes[$0]!.split(separator: "|").map { $0.split(separator: " ") } }
            for (b, c) in chords.enumerated() {
                let start = Double(index) * bar
                index += 1
                for (i, n) in c.notes.prefix(3).enumerated() { mix.add(Voice.pad(hz(n), bar), at: start, gain: part.full == 0 ? 0.1 : 0.072, pan: Double(i - 1) * 0.5, room: 0.8) }
                if part.full > 0 { mix.add(Voice.bass(hz(c.bass), beat * 1.6), at: start + late(), gain: touch(0.3), room: 0.1) }

                switch piece.style {
                case .strum:
                    let pattern = [0, 2, 1, 3, 2, 1, 3, 2]
                    for (k, n) in pattern.enumerated() where part.full > 0 || k % 4 == 0 {
                        mix.add(Voice.string(hz(c.notes[n] + (k == 3 || k == 6 ? 12 : 0)), beat, seed: UInt64(index * 8 + k)), at: start + Double(k) * beat / 2 + late(), gain: touch(k == 0 ? 0.3 : 0.2), pan: -0.35, room: 0.35)
                    }
                    if part.full > 1 { mix.add(Voice.bass(hz(c.bass + 12), beat * 0.8), at: start + beat * 2.5 + late(), gain: touch(0.16), room: 0.1) }
                case .bounce:
                    let hits: [(Double, Int)] = part.full == 0 ? [(0, 0), (2, 2)] : [(0, 0), (0.5, 2), (1.5, 1), (2, 3), (2.5, 2), (3.5, 1)]
                    for (t, n) in hits { mix.add(Voice.string(hz(c.notes[n]), beat * 0.7, seed: UInt64(index) * 9 + UInt64(t * 2)), at: start + t * beat + late(), gain: touch(t == 0 ? 0.28 : 0.19), pan: -0.3, room: 0.3) }
                    if part.full > 0 { mix.add(Voice.bass(hz(c.bass + 7), beat * 0.7), at: start + beat * 2.5 + late(), gain: touch(0.17), room: 0.1) }
                    if part.full > 1 { for k in 0..<8 { mix.add(Voice.shaker(UInt64(index * 8 + k)), at: start + (Double(k) + (k.isMultiple(of: 2) ? 0 : 0.12)) * beat / 2, gain: touch(k.isMultiple(of: 2) ? 0.03 : 0.05), pan: 0.45, room: 0.2) } }
                case .waltz:
                    let hits: [(Double, Int)] = part.full == 0 ? [(0, 1)] : [(1, 1), (1, 2), (2, 2), (2, 3)]
                    for (t, n) in hits { mix.add(Voice.felt(hz(c.notes[n]), beat * 1.2), at: start + t * beat + late(), gain: touch(0.11), pan: -0.25, room: 0.5) }
                }
                // The fullest sections get a high sparkle on the off-beats.
                if part.full > 2 { for k in 0..<piece.beats { mix.add(Voice.musicBox(hz(c.notes[(k + b) % 4] + 24), beat), at: start + (Double(k) + 0.5) * beat + late(), gain: touch(0.035), pan: 0.55, room: 0.9) } }

                var t = 0.0
                for note in tune?[b] ?? [] {
                    let pieces = note.split(separator: ":"), length = Double(pieces[1]) ?? Double("0" + pieces[1]) ?? 1
                    defer { t += length }
                    guard pieces[0] != "-" else { continue }
                    let (p, octave) = pitch(pieces[0]), n = p + (Int(octave)! - 4) * 12, f = hz(n)
                    let (sound, gain): ([Float], Double) = switch part.lead {
                    case .kalimba: (Voice.kalimba(f, length * beat), 0.3)
                    case .musicBox: (Voice.musicBox(f, length * beat), 0.2)
                    case .felt: (Voice.felt(f, length * beat), 0.34)
                    case .string: (Voice.string(f, length * beat, seed: UInt64(n + 99)), 0.4)
                    }
                    mix.add(sound, at: start + t * beat + late(), gain: touch(gain), pan: 0.15, room: 0.5)
                    if part.full > 2, length >= 1 { mix.add(Voice.kalimba(hz(n - 12), length * beat), at: start + t * beat + late() + 0.01, gain: touch(0.1), pan: 0.4, room: 0.5) }
                }
                if piece.birds, (index * 7) % 5 == 0 { mix.add(Voice.bird(UInt64(index)), at: start + bar * 0.6, gain: 0.018, pan: human.white() * 0.8, room: 1) }
            }
        }
        mix.finish()
        return mix
    }
}
