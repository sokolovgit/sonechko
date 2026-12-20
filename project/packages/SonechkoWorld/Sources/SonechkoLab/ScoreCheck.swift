import Foundation
import HearthSound
import SonechkoScore

/// Finds what makes music tiresome or wrong as far as it can be seen on paper: copies, siblings, clashes and pieces without air.
public struct ScoreCheck {
    public private(set) var problems: [String] = []
    /// One line for every theme and recording, to read along.
    public private(set) var notes: [String] = []

    public init(_ themes: [Theme] = Theme.all) {
        for theme in themes { check(theme) }
        compare(themes)
        rehearse()
        accompany()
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
            let note = notes[i], beat = note.at.truncatingRemainder(dividingBy: Double(metre.beats))
            guard let chord = chords.last(where: { $0.at <= note.at + 0.001 }), !chord.has(note.pitch) else { return nil }
            let next = i + 1 < notes.count ? abs(notes[i + 1].pitch - note.pitch) : 99, resolves = (1...2).contains(next)
            let matters = metre.strong.contains(beat) || note.length >= Double(metre.beats) / 2
            guard matters, !resolves || (chord.clashes(with: note.pitch) && note.length >= Double(metre.beats) / 2) else { return nil }
            return "note \(i + 1), in bar \(Int(note.at) / metre.beats + 1), rubs against \(chord.name)"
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
        // An upbeat sounds over whatever comes before.
        for (before, section) in zip(piece.sections, piece.sections.dropFirst()) {
            guard let chord = before.chords.last, let upbeat = section.tune?.notes.filter({ $0.at < 0 }) else { continue }
            expect(upbeat.allSatisfy { chord.has($0.pitch) || ($0.length < 1 && !chord.clashes(with: $0.pitch)) }, "\(name): the upbeat to \(section.part.tune ?? "") rubs against \(chord.name)")
        }
        let rests = piece.sections.filter { $0.chords.isEmpty }.map(\.bars.count), bare = piece.colourless, held = piece.longestHold
        expect(rests.contains { $0 >= 2 }, "\(name): never rests")
        expect(bare <= 0.2, "\(name): \(Self.percent(bare)) of the chords are neither major nor minor")
        expect(held <= 15, "\(name): \(Int(held)) s of nothing but held notes")
        expect(piece.restarts == 0, "\(name): starts \(piece.restarts) notes again that were still held")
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

extension ScoreCheck {
    // MARK: Hours of play

    /// What she'd hear in one long session, and in the whole story, if she played at all kinds of hours.
    private mutating func rehearse() {
        var often = 0, repeats = 0, share = (1.0, 0.0), long = 0, high: [Double] = [], alike = 0
        for seed in 1...6 as ClosedRange<UInt64> {
            for chapter in 0..<5 {
                for hour in [9, 19, 23] {
                    var her = Rehearsal(seed: seed)
                    her.play(minutes: 45, day: 0, hour: hour, chapter: chapter)
                    often = max(often, her.tunes.values.max() ?? 0)
                    repeats += her.repeats
                    share = (min(share.0, her.share), max(share.1, her.share))
                }
            }
            for hours in [[10, 20, 15, 21, 12, 19], [9, 12, 16], [19, 20, 21], [22, 23]] {
                let her = Rehearsal.tenHours(seed: seed, hours: hours)
                long = max(long, her.tunes.values.max() ?? 0)
                high += her.high
                alike += zip(her.openers, her.openers.dropFirst()).filter { $0 == $1 }.count
            }
        }
        let above = high.reduce(0, +) / Double(high.count)
        notes.append("45 minutes: the same tune at most \(often) times, the same recording twice \(repeats) times, music \(Self.percent(share.0)) to \(Self.percent(share.1)) of the time")
        notes.append("ten hours: the same tune at most \(long) times, at the board \(Self.percent(above)) of it up where merges play")
        expect(often <= 3, "45 minutes: the same tune \(often) times")
        expect(repeats == 0, "45 minutes: a recording comes back")
        expect(share.0 >= 0.45 && share.1 <= 0.65, "45 minutes: music \(Self.percent(share.0)) to \(Self.percent(share.1)) of the time")
        expect(long <= 12, "ten hours: the same tune \(long) times")
        expect(alike == 0, "ten hours: \(alike) sessions begin like the one before")
        expect(above <= 0.2, "at the board \(Self.percent(above)) of the tunes are up where merges play")
    }

    /// Merges over every recording and the quiet after it, as fast as she plays.
    private mutating func accompany() {
        var duet = Duet(seed: 3), dice = Noise(4), counts: [Int: Int] = [:], rubs = 0, falls = 0, sung: [Int] = [0]
        for theme in Theme.all {
            for form in theme.forms.indices {
                let piece = Arrangement(theme, form: form + 1)
                var t = 0.0, run = 0, last = 0
                while t < piece.length + 115 {
                    // One every 2.9 seconds, and a run goes on if the next one comes within 2.2.
                    let gap = -2.9 * log((dice.white() + 1) / 2 + 1e-9), tones = t + gap < piece.length ? piece.sheet.tones(at: t + gap) : []
                    run = gap < 2.2 ? run + 1 : 1
                    t += gap
                    let note = duet.note(run: run, over: tones, tune: piece.sheet.tune), sings = tones.isEmpty && run < 4
                    if Duet.rubs(note, on: tones) { rubs += 1 }
                    if !sings, run > 1, note <= last, note < Duet.ladder.dropLast().last! { falls += 1 }
                    if sings { sung[sung.count - 1] += 1 } else if sung.last! > 0 { sung.append(0) }
                    counts[note, default: 0] += 1
                    last = note
                }
            }
        }
        let all = counts.values.reduce(0, +), most = Double(counts.values.max() ?? 0) / Double(all)
        notes.append("merges: the commonest note is \(Self.percent(most)) of \(all), \(rubs) rub against the chord, and in a rest \(sung.reduce(0, +) / sung.count) notes of the tune follow each other")
        expect(rubs == 0, "\(rubs) of \(all) merges rub against the chord")
        expect(falls == 0, "a run of merges goes down \(falls) times")
        expect(most <= 0.25, "one note is \(Self.percent(most)) of all merges")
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

    private var pitched: [Sound] { sounds.filter { $0.instrument != .shaker && $0.instrument != .bird } }

    /// Part of the chords in which nobody ever plays the third, the note that makes them major or minor.
    var colourless: Double {
        let chords = zip(sheet.chords, sheet.chords.dropFirst()).filter { !$0.0.tones.isEmpty }, written = sections.flatMap(\.chords), pitched = pitched
        let bare = zip(chords, written).filter { time, chord in
            !chord.name.contains("sus") && !pitched.contains { $0.at < time.1.at - 0.05 && $0.at + $0.hold > time.0.at + 0.1 && ($0.pitch + 24) % 12 == chord.tones[1] }
        }
        return Double(bare.count) / Double(written.count)
    }

    /// The longest time in which nobody strikes or plucks a note, in seconds. Rests don't count.
    var longestHold: Double {
        let struck = pitched.filter { !$0.instrument.isSteady && $0.instrument != .bass }.map(\.at).sorted()
        var longest = 0.0, last = 0.0
        for at in struck + [sheet.bars.last!] {
            let quiet = rests.reduce(0.0) { $0 + max(0, min(at, $1.upperBound) - max(last, $1.lowerBound)) }
            longest = max(longest, at - last - quiet)
            last = at
        }
        return longest
    }

    /// How often a steady note of the accompaniment stops just to start again. Very long ones may.
    var restarts: Int {
        let steady = sounds.filter { $0.instrument.isSteady && $0.part == .others }
        return steady.filter { note in steady.contains { $0.instrument == note.instrument && $0.pitch == note.pitch && $0.hold < 16 && abs($0.at + $0.hold - note.at) < 0.05 } }.count
    }
}
