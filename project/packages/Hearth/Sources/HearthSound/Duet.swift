import Foundation

/// What the music does next.
public enum Turn: Equatable, Sendable {
    /// Play a recording, `volume` times as loud as usual.
    case play(String, volume: Double)
    /// Be quiet for some seconds. Then there may be one small sound, and then it's time to ask again.
    case rest(Double, then: String?)
}

/// Chooses the note a merge plays, so that she plays along with the music instead of over it.
public struct Duet: Sendable {
    /// What a run of merges climbs, in semitones from middle C: five notes to the octave.
    public static let ladder = [12, 14, 16, 19, 21, 24, 26, 28, 31, 33, 36, 38, 40]
    /// Where single merges find a note of the chord.
    public static let singles = 9...24

    private var dice: Noise
    private var last: [Int] = []
    private var song: [Int] = [], place = 0
    private var isClimbing = false

    public init(seed: UInt64) { dice = Noise(seed) }

    /// `tones` are the pitches from 0 to 11 of the chord that sounds right now, none while the music rests.
    /// Then merges play `tune`, note by note, as slowly or as fast as she likes. A run leaves it after three notes and climbs.
    public mutating func note(run: Int, over tones: [Int], tune: [Int]) -> Int {
        let sings = tones.isEmpty && !tune.isEmpty, wasClimbing = isClimbing && run > 1
        isClimbing = wasClimbing || run > (sings ? 3 : 1)
        let note = isClimbing ? step(run, tones, isFirst: !wasClimbing) : sings ? next(of: tune) : single(tones)
        last = (last + [note]).suffix(2)
        return note
    }

    /// A semitone above a note of the chord is harsh, even if it belongs to the chord itself.
    public static func rubs(_ pitch: Int, on tones: [Int]) -> Bool { tones.contains((pitch + 11) % 12) }
    /// And if it doesn't belong there, it sounds like a mistake.
    public static func clashes(_ pitch: Int, with tones: [Int]) -> Bool { rubs(pitch, on: tones) && !tones.contains(pitch % 12) }

    /// Always higher than the merge before, and never lower than a run this long should be, so she hears how far she's come.
    private func step(_ run: Int, _ tones: [Int], isFirst: Bool) -> Int {
        let fitting = Self.ladder.filter { !Self.rubs($0, on: tones) }, least = Self.ladder[min(run, Self.ladder.count) - 1], note = last.last ?? 0
        // From a very high note there'd be nothing left to climb.
        let before = isFirst && note > 28 ? Self.ladder[4] : note
        return fitting.first { $0 > before && $0 >= least } ?? fitting.last!
    }

    private mutating func next(of tune: [Int]) -> Int {
        if tune != song { (song, place) = (tune, 0) }
        defer { place = (place + 1) % tune.count }
        return tune[place]
    }

    private mutating func single(_ tones: [Int]) -> Int {
        let own = Self.singles.filter { (tones.isEmpty ? Self.ladder.contains($0) : tones.contains($0 % 12)) && !last.contains($0) }
        let soft = own.filter { !Self.rubs($0, on: tones) }, near = soft.filter((12...19).contains), all = [near, soft, own].first { !$0.isEmpty }!
        return all[Int(abs(dice.white()) * Double(all.count)) % all.count]
    }

    // MARK: Sounds

    /// From the third merge of a run on, notes sparkle more and more.
    public static func sparkle(_ run: Int) -> Int { run < 3 ? 0 : run < 5 ? 1 : run < 6 ? 2 : 3 }

    public static func sound(_ pitch: Int, sparkle: Int = 0) -> String { "merge \(pitch)" + String(repeating: "*", count: sparkle) }
}
