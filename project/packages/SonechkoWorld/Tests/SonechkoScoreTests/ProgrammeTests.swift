import Foundation
import HearthSound
import SonechkoLab
@testable import SonechkoScore
import Testing

@Suite struct Programmes {
    private static let noon = Date(timeIntervalSince1970: 1_750_000_000)

    private func scene(_ hour: Int = 12, chapter: Int = 0, atBoard: Bool = true, after seconds: Double = 0) -> Programme.Scene {
        .init(time: Self.noon.addingTimeInterval(seconds), hour: hour, chapter: chapter, isAtBoard: atBoard)
    }

    /// The next `count` recordings, and the length of the rest before each.
    private func pieces(_ count: Int, _ programme: inout Programme, hour: Int = 12, chapter: Int = 0, atBoard: Bool = true) -> [(name: String, rest: Double)] {
        var out: [(String, Double)] = [], t = 0.0, quiet = 0.0
        while out.count < count {
            switch programme.next(in: scene(hour, chapter: chapter, atBoard: atBoard, after: t)) {
            case let .play(name, _):
                out.append((name, quiet))
                quiet = 0
                t += 135
            case let .rest(seconds, _):
                quiet += seconds
                t += seconds
            }
        }
        return out
    }

    @Test func noThemeFollowsItself() {
        for seed in 1...30 as ClosedRange<UInt64> {
            var programme = Programme(seed: seed)
            let themes = pieces(40, &programme, chapter: Int(seed) % 5).map { $0.name.dropLast(2) }
            #expect(zip(themes, themes.dropFirst()).allSatisfy { $0 != $1 })
        }
    }

    @Test(arguments: [(0, 16), (1, 20), (4, 32)]) func nothingComesBackBeforeEverythingWasHeard(chapter: Int, open: Int) {
        for seed in 1...30 as ClosedRange<UInt64> {
            var programme = Programme(seed: seed)
            // By day the theme of the night only helps out while there's little else.
            let hour = [9, 20, 23][Int(seed) % 3], open = hour == 9 && chapter > 0 ? open - 4 : open
            #expect(Set(pieces(open, &programme, hour: hour, chapter: chapter).map(\.name)).count == open)
        }
    }

    @Test func themesWaitForTheirChapter() {
        for chapter in 0..<5 {
            var programme = Programme(seed: 3)
            let heard = Set(pieces(60, &programme, chapter: chapter).map { String($0.name.dropLast(2)) })
            for (i, theme) in ["kitchen", "nursery", "attic", "garden"].enumerated() { #expect(heard.contains(theme) == (chapter > i), "\(theme) in chapter \(chapter + 1)") }
        }
    }

    @Test func placeAndHourDecideHowItBegins() {
        func first(_ scene: Programme.Scene) -> [String: Int] {
            Dictionary((1...200 as ClosedRange<UInt64>).map { seed in
                var programme = Programme(seed: seed)
                guard case let .play(name, _) = programme.next(in: scene) else { return ("", 1) }
                return (String(name.dropLast(2)), 1)
            }, uniquingKeysWith: +)
        }
        for (scene, theme) in [(scene(10, atBoard: false), "first-room"), (scene(10), "worktable"), (scene(20), "lamplight"), (scene(23), "small-hours"), (scene(2), "small-hours")] {
            let themes = first(scene)
            #expect(themes.max { $0.value < $1.value }?.key == theme, "\(themes)")
            #expect(themes[theme, default: 0] > 130, "\(themes)")
        }
    }

    @Test func theNightThemeStaysInTheNight() {
        for chapter in 1..<5 {
            var day = Rehearsal(seed: 1), evening = Rehearsal(seed: 2)
            for i in 0..<20 {
                day.play(minutes: 45, day: i, hour: 8 + i % 10, chapter: chapter)
                evening.play(minutes: 45, day: i, hour: 19 + i % 3, chapter: chapter)
            }
            func share(_ her: Rehearsal) -> Double { Double(her.played.filter { $0.hasPrefix("small-hours") }.count) / Double(her.played.count) }
            #expect(share(day) == 0)
            #expect(share(evening) < 0.16)
        }
    }

    @Test func aNewChapterIntroducesItself() {
        for (i, theme) in ["kitchen", "nursery", "attic", "garden"].enumerated() {
            for turns in 1...12 {
                var programme = Programme(seed: UInt64(turns))
                for _ in 0..<turns { _ = programme.next(in: scene(chapter: i)) }
                programme.arrive()
                #expect(programme.next(in: scene(chapter: i + 1)) == .play("\(theme)-1", volume: 1))
                // Only once, and not again when its turn comes later.
                #expect(pieces(6, &programme, chapter: i + 1).allSatisfy { $0.name != "\(theme)-1" })
            }
        }
    }

    @Test func aRestCanBeCutShort() {
        var programme = Programme(seed: 1)
        for _ in 0..<4 { _ = programme.next(in: scene()) }
        guard case .rest = programme.next(in: scene()) else { Issue.record("This should be in the middle of a rest"); return }
        programme.endRest()
        guard case .play = programme.next(in: scene()) else { Issue.record("The rest goes on"); return }
        guard case .rest = programme.next(in: scene()) else { Issue.record("The next rest should be as long as ever"); return }
    }

    @Test(arguments: [(Programme.Pace.nowAndThen, 90.0...150.0, 45.0...90.0), (.often, 40...70, 25...45), (.always, 12...25, 12...25)])
    func restsAreAsLongAsSheLikes(pace: Programme.Pace, board: ClosedRange<Double>, home: ClosedRange<Double>) {
        for (atBoard, range) in [(true, board), (false, home)] {
            var programme = Programme(seed: 4)
            programme.pace = pace
            let rests = pieces(30, &programme, atBoard: atBoard).dropFirst().map(\.rest)
            #expect(rests.allSatisfy { (range.lowerBound - 1...range.upperBound + 1).contains($0) })
            #expect(rests.max()! - rests.min()! > (range.upperBound - range.lowerBound) / 2)
        }
    }

    @Test func restsAreFilledWithSmallSounds() {
        var programme = Programme(seed: 6), gap = 0.0, last = "", sounds: [String] = []
        for _ in 0..<600 {
            switch programme.next(in: scene()) {
            case .play: gap = 0
            case let .rest(seconds, sound):
                gap += seconds
                #expect(gap <= 25)
                guard let sound else { continue }
                #expect(gap >= 8)
                #expect(sound != last)
                (gap, last) = (0, sound)
                sounds.append(sound)
            }
        }
        #expect(Set(sounds) == Set(RoomSound.allCases.filter { $0 != .cat }.map(\.rawValue)))
    }

    @Test func theCatIsHeardOnceItHasMovedInAndBirdsSleepAtNight() {
        func sounds(_ scene: Programme.Scene) -> Set<String> {
            var programme = Programme(seed: 2)
            return Set((0..<400).compactMap { _ in if case let .rest(_, sound) = programme.next(in: scene) { sound } else { nil } })
        }
        #expect(sounds(scene(12, chapter: 1)).contains(RoomSound.cat.rawValue))
        #expect(!sounds(scene(23, chapter: 1)).contains(RoomSound.bird.rawValue))
        #expect(!sounds(scene(12, chapter: 3)).contains(RoomSound.bird.rawValue))
    }

    @Test func goingHomeEndsALongRest() {
        var programme = Programme(seed: 1), passed = 0.0
        _ = programme.next(in: scene())
        while passed < 80 { if case let .rest(seconds, _) = programme.next(in: scene()) { passed += seconds } }
        var left = 0.0
        while case let .rest(seconds, _) = programme.next(in: scene(atBoard: false)) { left += seconds }
        #expect(left < 12)
    }

    @Test func comingBackAfterHoursIsAWelcome() {
        for minutes in [5, 60.0] {
            var programme = Programme(seed: 1)
            _ = programme.next(in: scene())
            _ = programme.next(in: scene(after: 130))
            if case .play = programme.next(in: scene(after: minutes * 60)) { #expect(minutes == 60) } else { #expect(minutes == 5) }
        }
    }

    @Test func nightsAreQuieter() {
        var day = Programme(seed: 1), night = Programme(seed: 1)
        guard case .play(_, 1) = day.next(in: scene()), case let .play(_, volume) = night.next(in: scene(23)) else { Issue.record("Music should start at once"); return }
        #expect(abs(20 * log10(volume) + 3) < 0.2)
    }

    @Test func itRemembersAcrossLaunches() throws {
        var programme = Programme(seed: 1)
        let before = pieces(6, &programme).map(\.name)
        let memory = try JSONDecoder().decode(Programme.Memory.self, from: JSONEncoder().encode(programme.memory))
        for seed in 1...40 as ClosedRange<UInt64> {
            var later = Programme(memory: memory, seed: seed)
            #expect(Set(pieces(6, &later).map(\.name)).isDisjoint(with: before))
        }
    }

    /// A session of 45 minutes every day at the same hour, which is how a habit looks.
    @Test(arguments: 0..<5) func noSessionBeginsLikeTheOnesBefore(chapter: Int) {
        var same = 0, all = 0
        for hour in [9, 13, 20, 23] {
            for seed in 1...25 as ClosedRange<UInt64> {
                var her = Rehearsal(seed: seed)
                for day in 0..<8 { her.play(minutes: 45, day: day, hour: hour, chapter: chapter) }
                for i in 1..<8 { #expect(!her.openers[max(0, i - 4)..<i].contains(her.openers[i]), "\(hour):00: \(her.openers)") }
                let themes = her.openers.map { $0.dropLast(2) }
                same += zip(themes, themes.dropFirst()).filter { $0 == $1 }.count
                all += 7
            }
        }
        #expect(Double(same) / Double(all) < 0.15, "\(same) of \(all) days began with the theme of the day before")
    }

    @Test func shortVisitsBeginDifferentlyToo() {
        for seed in 1...25 as ClosedRange<UInt64> {
            var her = Rehearsal(seed: seed)
            for visit in 0..<24 { her.play(minutes: 5, day: visit / 6, hour: [8, 10, 13, 17, 20, 22][visit % 6], chapter: 1) }
            for i in 1..<24 { #expect(!her.openers[max(0, i - 4)..<i].contains(her.openers[i]), "\(her.openers)") }
        }
    }
}
