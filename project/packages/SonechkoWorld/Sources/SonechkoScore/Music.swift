import Foundation
import HearthSound

/// One of the files the game plays: a theme in one of its forms.
public struct Recording: Equatable, Sendable {
    public let name: String
    public let theme: String
    let place: Place
    /// The tunes in it, in order.
    package let tunes: [String]
    /// Slower than the first form, or without a tune.
    let isSlow: Bool
    /// How much of its tune is up where merges play.
    package let high: Double
    var staysLow: Bool { high <= 0.2 }

    fileprivate init(_ theme: Theme, _ number: Int) {
        let form = theme.forms[number - 1]
        name = "\(theme.name)-\(number)"
        self.theme = theme.name
        place = theme.place
        tunes = form.parts.compactMap(\.tune)
        isSlow = form.tempo < theme.forms[0].tempo
        let pitches = form.parts.flatMap { part in part.tune.map { Notation.tune(theme.tunes[$0]!).notes.map { $0.pitch + (part.lead?.octave ?? 0) * 12 } } ?? [] }
        high = Double(pitches.filter { $0 >= Duet.ladder[0] }.count) / Double(max(1, pitches.count))
    }
}

public enum Music {
    public static let recordings = Theme.all.flatMap { theme in theme.forms.indices.map { Recording(theme, $0 + 1) } }

    public static func render(_ piece: Arrangement) -> Mix {
        let mix = play(piece) { _ in true }
        mix.finish(light: piece.theme.light, evenness: 0.8, rests: piece.rests, fadeIn: 4)
        return mix
    }

    /// The bare notes of everybody who's wanted, without the room.
    package static func play(_ piece: Arrangement, only isWanted: (Arrangement.Sound) -> Bool) -> Mix {
        let mix = Mix(seconds: piece.length)
        for (i, s) in piece.sounds.enumerated() where isWanted(s) {
            mix.add(s.instrument.play(Synth.hz(Double(s.pitch)), s.hold, seed: UInt64(i + 1)), at: s.at, gain: s.gain, pan: s.pan, room: s.room)
        }
        return mix
    }
}
