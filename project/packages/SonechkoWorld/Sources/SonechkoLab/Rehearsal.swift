import Foundation
import HearthSound
import SonechkoScore

/// Somebody who plays for hours, so that we can count what she'd hear.
package struct Rehearsal {
    private static let lengths = Dictionary(uniqueKeysWithValues: Theme.all.flatMap { theme in theme.forms.indices.map { ("\(theme.name)-\($0 + 1)", Arrangement(theme, form: $0 + 1).length) } })

    private var programme: Programme
    private var seed: UInt64
    /// Every recording in the order it was played.
    package private(set) var played: [String] = []
    /// What each session began with.
    package private(set) var openers: [String] = []
    package private(set) var sounds: [String] = []
    package private(set) var rests: [Double] = []
    /// For every tune that began at the board, how much of it was up where merges play.
    package private(set) var high: [Double] = []
    package private(set) var music = 0.0, seconds = 0.0

    package init(seed: UInt64, pace: Programme.Pace = .nowAndThen) {
        programme = Programme(seed: seed)
        programme.pace = pace
        self.seed = seed
    }

    /// One session, from opening the game at an hour of a day until closing it. Every ten minutes she spends two at home, the rest at the board.
    package mutating func play(minutes: Double, day: Int, hour: Int, chapter: Int, staysHome: Bool = false) {
        let pace = programme.pace, before = played.count
        seed &+= 7919
        programme = Programme(memory: programme.memory, seed: seed)
        programme.pace = pace
        var t = 0.0, quiet = 0.0
        while t < minutes * 60 {
            let now = Double(hour) * 3600 + t
            let scene = Programme.Scene(time: Date(timeIntervalSince1970: Double(day) * 86400 + now), hour: Int(now / 3600) % 24, chapter: chapter, isAtBoard: !staysHome && t.truncatingRemainder(dividingBy: 600) >= 120)
            switch programme.next(in: scene) {
            case let .play(name, _):
                if quiet > 0 { rests.append(quiet) }
                quiet = 0
                let length = min(Self.lengths[name]!, minutes * 60 - t), recording = Music.recordings.first { $0.name == name }!
                if scene.isAtBoard, !recording.tunes.isEmpty { high.append(recording.high) }
                played.append(name)
                music += length
                t += length
            case let .rest(length, sound):
                if let sound { sounds.append(sound) }
                quiet += length
                t += length
            }
        }
        seconds += t
        openers.append(played[before])
    }

    /// The whole story at the pace of the bot, in sessions of 45 minutes at the given hours.
    package static func tenHours(seed: UInt64, pace: Programme.Pace = .nowAndThen, hours: [Int]) -> Rehearsal {
        var her = Rehearsal(seed: seed, pace: pace)
        for session in 0..<14 {
            let before = Double(session) * 0.75, chapter = [2.1, 3.8, 5.8, 8.7].filter { $0 <= before }.count
            her.play(minutes: session == 13 ? 15 : 45, day: session, hour: hours[session % hours.count], chapter: chapter)
        }
        return her
    }

    /// How often each tune was heard, as `kitchen A`.
    package var tunes: [String: Int] {
        var count: [String: Int] = [:]
        for name in played { for tune in Music.recordings.first(where: { $0.name == name })!.tunes where tune != "hook" { count[name.dropLast(2) + " " + tune, default: 0] += 1 } }
        return count
    }
    package var repeats: Int { played.count - Set(played).count }
    package var share: Double { music / seconds }
}
