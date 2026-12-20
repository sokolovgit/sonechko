import HearthSound
@testable import SonechkoLab
@testable import SonechkoScore
import Testing

@Suite struct Score {
    @Test func theScoreHasNoMistakes() {
        #expect(ScoreCheck().problems == [])
    }

    @Test func theCheckNoticesWhatWouldTireHer() {
        let dull = Theme(
            name: "dull", place: .house, metre: .four, chords: ["I": "C | C", "A": "C | C | C | C", "A2": "C", "B": "C", "hook": "C"],
            tunes: ["A": "C4 D4 C4 D4 | C4 D4 C4 D4 | F4:4 | C4 D4 C4", "A2": "C4:4", "B": "C4:4", "hook": "C4:4"],
            figures: ["few": Figure(.string, ["0 2 1 2"])], forms: [Form(120, [.sing("A", Lead(.felt), "few"), .sing("A", Lead(.felt), "few")])]
        )
        let problems = ScoreCheck([dull]).problems.joined(separator: "\n")
        for part in ["one rhythm", "bar 4 lasts 3.0 beats", "rubs against C", "the same tune twice", "never rests", "dull-1: lasts"] { #expect(problems.contains(part), "\(part)") }
    }

    @Test func tunesAreReadTheWayTheyAreWritten() {
        let tune = Notation.tune("G3:.5 A3:.5 || C4 - Eb4:1.5 ~:.5 | F#5:4")
        #expect(tune.notes.map(\.pitch) == [-5, -3, 0, 3, 18])
        #expect(tune.notes.map(\.at) == [-1, -0.5, 0, 2, 4])
        #expect(tune.notes.map(\.length) == [0.5, 0.5, 1, 2, 4])
        #expect(tune.bars.count == 2)
    }

    @Test func chordsShareTheirBar() {
        let chords = Notation.chords("F/A | Gm7 C9", beats: 4)
        #expect(chords.map(\.at) == [0, 4, 6])
        #expect(chords.map(\.length) == [4, 2, 2])
        #expect(Set(chords[0].tones) == [5, 9, 0])
        #expect(Set(chords[2].tones) == [0, 4, 7, 10, 2])
        #expect(chords[0].clashes(with: 10) && !chords[0].clashes(with: 7))
    }

    @Test func harmonyMovesBySmallSteps() {
        for theme in Theme.all {
            for (name, line) in theme.chords {
                let voices = Notation.voicings(Notation.chords(line, beats: Double(theme.metre.beats)), around: theme.centre)
                let moves = zip(voices, voices.dropFirst()).map { a, b in zip(a, b).reduce(0) { $0 + abs($1.0 - $1.1) } }
                #expect(moves.allSatisfy { $0 <= 16 }, "\(theme.name) \(name): \(moves)")
            }
        }
    }

    @Test func leadSheetsKnowTheirChords() throws {
        let piece = Arrangement(.kitchen, form: 1), sheet = piece.sheet, rest = try #require(piece.rests.first)
        #expect(sheet.tones(at: 1) == [0, 4, 7, 9])
        #expect(sheet.tones(at: rest.lowerBound + 1) == [])
        #expect(sheet.tones(at: piece.length) == [0, 4, 7, 9])
        #expect(sheet.bars == sheet.bars.sorted() && sheet.bars.count == piece.sections.last!.bars.upperBound + 1)
    }

    @Test func aWishIsShortAndEndsAtTheTop() {
        for theme in Theme.all {
            let hook = Arrangement.hook(of: theme), last = hook.last!
            #expect((4...8).contains(hook.count) && last.at < 1.3, "\(theme.name): \(hook.count) notes in \(last.at) s")
            #expect(hook.allSatisfy { $0.pitch <= last.pitch } && theme.home.has(last.pitch), "\(theme.name): \(hook.map(\.pitch))")
        }
    }
}

@Suite struct Merges {
    private static let chords = Set(Theme.all.flatMap { theme in theme.chords.values.flatMap { Notation.chords($0, beats: 4).map { $0.tones.sorted() } } })

    @Test func aRunAlwaysClimbsAndNeverRubs() {
        for (seed, tones) in Self.chords.enumerated() {
            // Whatever was played before: something low, or a tune that ends as high as E6.
            for start in [9, 16, 21, 24, 28] {
                var duet = Duet(seed: UInt64(seed)), last = start
                _ = duet.note(run: 1, over: [], tune: [start])
                for run in 2...14 {
                    let note = duet.note(run: run, over: tones, tune: [])
                    #expect(!Duet.rubs(note, on: tones))
                    #expect(note > last || note >= 36, "\(tones): merge \(run) plays \(note) after \(last)")
                    #expect(note >= Duet.ladder[min(run, 13) - 2], "\(tones): merge \(run) is down at \(note)")
                    last = note
                }
            }
        }
    }

    @Test func singleMergesWanderThroughTheChord() {
        for tones in Self.chords {
            var duet = Duet(seed: 5), notes: [Int] = []
            for _ in 0..<40 {
                let note = duet.note(run: 1, over: tones, tune: [])
                #expect(tones.contains(note % 12))
                #expect(!Duet.rubs(note, on: tones))
                #expect(!notes.suffix(2).contains(note))
                notes.append(note)
            }
        }
    }

    @Test func inARestShePlaysTheTuneHerself() {
        let tune = Arrangement(.nursery, form: 1).sheet.tune
        var duet = Duet(seed: 1)
        #expect((0..<tune.count + 3).map { duet.note(run: $0 % 3 + 1, over: [], tune: tune) } == tune + tune.prefix(3))
        // From the fourth merge on a run climbs, and that doesn't make her lose her place.
        var last = tune[2]
        for run in 4...9 {
            let note = duet.note(run: run, over: [], tune: tune)
            #expect(note > last)
            last = note
        }
        #expect(duet.note(run: 1, over: [], tune: tune) == tune[3])
    }

    @Test func everyNoteHasASound() {
        let sounds = Set(Effects.render().map(\.0))
        var duet = Duet(seed: 9)
        for tones in Self.chords { for start in 0..<8 { for run in 1...16 + start { #expect(sounds.contains(Duet.sound(duet.note(run: run, over: tones, tune: []), sparkle: Duet.sparkle(run)))) } } }
        for theme in Theme.all {
            let sheet = Arrangement(theme, form: 1).sheet
            for tones in Self.chords + [[]] { for note in sheet.hook { #expect(sounds.contains(Duet.sound(Duet.clashes(note.pitch, with: tones) ? note.pitch - 1 : note.pitch)), "\(theme.name) \(note.pitch)") } }
            // The last note of a wish sparkles, and so does the third of a run that plays the tune.
            for note in Arrangement.pitches(of: theme) { for sparkle in 0...1 { #expect(sounds.contains(Duet.sound(note, sparkle: sparkle)), "\(theme.name) \(note)") } }
        }
        for sound in RoomSound.allCases { #expect(sounds.contains(sound.rawValue)) }
    }
}
