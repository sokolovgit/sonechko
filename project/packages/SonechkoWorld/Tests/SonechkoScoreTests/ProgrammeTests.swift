import Foundation
import HearthSound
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
            #expect(Set(pieces(open, &programme, hour: [9, 20, 23][Int(seed) % 3], chapter: chapter).map(\.name)).count == open)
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

    @Test func aNewChapterBringsItsOwnTheme() {
        var programme = Programme(seed: 8)
        _ = pieces(14, &programme, chapter: 0)
        #expect(pieces(3, &programme, chapter: 1).contains { $0.name.hasPrefix("kitchen") })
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

    @Test func coldStartsDiffer() {
        var memory = Programme.Memory(), first: [String] = []
        for launch in 0..<12 {
            var programme = Programme(memory: memory, seed: UInt64(launch + 1))
            // A short session every day, at the same hour.
            guard case let .play(name, _) = programme.next(in: scene(20, after: Double(launch) * 86400)) else { continue }
            first.append(name)
            memory = programme.memory
        }
        #expect(zip(first, first.dropFirst()).allSatisfy { $0 != $1 })
        #expect(Set(first).count >= 8, "\(first)")
    }
}
