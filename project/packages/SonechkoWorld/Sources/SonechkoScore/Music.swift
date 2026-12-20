import Foundation
import HearthSound

/// Everything the game can play: eight themes in four forms each.
public enum Music {
    public static func render(_ piece: Arrangement) -> Mix {
        let mix = Mix(seconds: piece.length)
        for (i, s) in piece.sounds.enumerated() {
            mix.add(s.instrument.play(Synth.hz(Double(s.pitch)), s.hold, seed: UInt64(i + 1)), at: s.at, gain: s.gain, pan: s.pan, room: s.room)
        }
        mix.finish(evenness: 0.7, rests: piece.rests, fadeIn: 4)
        return mix
    }
}
