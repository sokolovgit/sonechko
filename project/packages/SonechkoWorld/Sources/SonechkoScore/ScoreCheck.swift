import Foundation

/// Finds what makes music tiresome or wrong as far as it can be seen on paper: copies, siblings, clashes and pieces without air.
public struct ScoreCheck {
    public private(set) var problems: [String] = []
    /// One line for every theme and recording, to read along.
    public private(set) var notes: [String] = []

    public init(_ themes: [Theme] = Theme.all) {
        for theme in themes { check(theme) }
        compare(themes)
    }

    private static func percent(_ x: Double) -> String { "\(Int((x * 100).rounded()))%" }

    private mutating func expect(_ fine: Bool, _ problem: @autoclosure () -> String) { if !fine { problems.append(problem()) } }

    // MARK: One theme

    private mutating func check(_ theme: Theme) {
        let beats = Double(theme.metre.beats), tunes = theme.tunes.mapValues(Notation.tune)
        for (name, line) in theme.chords {
            for (i, bar) in line.split(separator: "|").enumerated() where bar.split(separator: " ").isEmpty { problems.append("\(theme.name): bar \(i + 1) of the chords \(name) is empty") }
        }
        var rhythms: [String: Int] = [:], bars = 0, steps = 0, moves = 0
        for (name, tune) in tunes.sorted(by: { $0.key < $1.key }) {
            let chords = Notation.chords(theme.chords[name] ?? "", beats: beats), place = "\(theme.name) \(name)"
            expect(chords.last.map { $0.at + $0.length } == Double(tune.bars.count) * beats, "\(place): \(tune.bars.count) bars of tune over a different number of chords")
            for (i, bar) in tune.bars.enumerated() {
                let length = bar.reduce(0) { $0 + Self.length($1) }
                expect(abs(length - beats) < 0.001, "\(place): bar \(i + 1) lasts \(length) beats")
                // A bar with one long note is where the tune breathes, so it doesn't count as a rhythm.
                guard name != "hook", bar.filter({ $0.first != "-" }).count > 1 else { continue }
                bars += 1
                rhythms[bar.map { ($0.first == "-" ? "-" : "") + "\(Self.length($0))" }.joined(separator: " "), default: 0] += 1
            }
            for flaw in Self.rough(tune.notes, over: chords, metre: theme.metre) { problems.append("\(place): \(flaw)") }
            guard name != "hook" else { continue }
            let jumps = zip(tune.notes, tune.notes.dropFirst()).map { $1.pitch - $0.pitch }
            moves += jumps.filter { $0 != 0 }.count
            steps += jumps.filter { $0 != 0 && abs($0) <= 4 }.count
            for (i, jump) in jumps.enumerated() where abs(jump) > 9 { expect(i + 1 < jumps.count && jumps[i + 1] * jump < 0, "\(place): a leap of \(jump) that doesn't turn back") }
        }
        let same = Double(rhythms.values.max() ?? 0) / Double(max(1, bars)), small = Double(steps) / Double(max(1, moves))
        expect(same <= 0.25, "\(theme.name): one rhythm fills \(Self.percent(same)) of the bars")
        expect(small >= 0.6, "\(theme.name): only \(Self.percent(small)) of the steps are small")
        notes.append("\(theme.name): commonest rhythm \(Self.percent(same)), small steps \(Self.percent(small)), opens \(theme.opening.prefix(3).map { ($0 > 0 ? "+" : "") + "\($0)" }.joined(separator: " "))")
        for form in theme.forms.indices { check(Arrangement(theme, form: form + 1), "\(theme.name)-\(form + 1)", isBare: form == theme.forms.count - 1) }
    }

    private static func length(_ word: Substring) -> Double { word.split(separator: ":").dropFirst().first.flatMap { Double("0" + $0) } ?? 1 }

    /// Notes that rub against the chord for longer than it takes to pass by.
    private static func rough(_ notes: [Note], over chords: [Chord], metre: Metre) -> [String] {
        notes.indices.compactMap { i in
            let note = notes[i], at = max(0, note.at), beat = at.truncatingRemainder(dividingBy: Double(metre.beats))
            guard let chord = chords.last(where: { $0.at <= at + 0.001 }), !chord.has(note.pitch) else { return nil }
            let next = i + 1 < notes.count ? abs(notes[i + 1].pitch - note.pitch) : 99, resolves = (1...2).contains(next)
            let matters = metre.strong.contains(beat) || note.length >= Double(metre.beats) / 2
            guard matters, !resolves || (chord.clashes(with: note.pitch) && note.length >= Double(metre.beats) / 2) else { return nil }
            return "note \(i + 1), in bar \(Int(at) / metre.beats + 1), rubs against \(chord.name)"
        }
    }

    // MARK: One recording

    private mutating func check(_ piece: Arrangement, _ name: String, isBare: Bool) {
        let sung = piece.sections.compactMap(\.part.tune), whole = sung.filter { $0 != "hook" }
        expect(isBare == sung.isEmpty, "\(name): \(isBare ? "should have no tune" : "has no tune")")
        expect((120...170).contains(piece.length), "\(name): lasts \(Int(piece.length)) s")
        expect(Set(whole).count == whole.count, "\(name): says the same tune twice")
        let bars = piece.sheet.bars.count, share = piece.sections.filter { $0.tune != nil }.reduce(0.0) { $0 + Double($1.bars.count) } / Double(bars)
        if !isBare { expect((0.25...0.45).contains(share), "\(name): a tune \(Self.percent(share)) of the time") }
        let openings = piece.sections.compactMap { $0.tune?.bars.first }, same = openings.map { one in openings.filter { $0 == one }.count }.max() ?? 0
        expect(same <= 2, "\(name): opens the tune the same way \(same) times")
        let rests = piece.sections.filter { $0.chords.isEmpty }.map(\.bars.count)
        expect(rests.contains { $0 >= 2 }, "\(name): never rests")
        notes.append("  \(name): \(Int(piece.length)) s, \(bars) bars, tune \(Self.percent(share)) (\(sung.isEmpty ? "none" : sung.joined(separator: " "))), \(piece.sounds.count) notes, \(Self.percent(piece.highShare)) of the tune up where merges play")
    }

    // MARK: All together

    private mutating func compare(_ themes: [Theme]) {
        for (i, a) in themes.enumerated() {
            for b in themes[(i + 1)...] {
                let alike = zip(a.opening, b.opening).prefix { $0 == $1 }.count
                expect(alike < 3, "\(a.name) and \(b.name) open with the same four notes")
                expect(alike < 2 || themes.count < 8, "\(a.name) and \(b.name) open with the same three notes")
                for x in a.forms { for y in b.forms where x.shape == y.shape && a.metre.beats == b.metre.beats { expect(abs(x.tempo / y.tempo - 1) > 0.05, "\(a.name) and \(b.name) share a form and a tempo") } }
            }
        }
    }
}

extension Theme {
    /// The first steps of the tune, in semitones.
    var opening: [Int] {
        let notes = Notation.tune(tunes["A"]!).notes
        return zip(notes, notes.dropFirst()).map { $1.pitch - $0.pitch }
    }
}

extension Form {
    /// What happens when, without who plays it.
    var shape: [String] { parts.map { ($0.tune ?? "") + "/" + ($0.chords ?? "rest") } }
}

extension Arrangement {
    /// How much of the tune lies where merges play, from the C above middle C.
    var highShare: Double {
        let pitches = sections.flatMap { s in s.tune?.notes.map { $0.pitch + (s.part.lead?.octave ?? 0) * 12 } ?? [] }
        return pitches.isEmpty ? 0 : Double(pitches.filter { $0 >= 12 }.count) / Double(pitches.count)
    }
}
