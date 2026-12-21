import Foundation

/// What somebody needs to play along with a recording: where the bars are, which chords sound and how the tune goes.
public struct LeadSheet: Codable, Equatable, Sendable {
    public struct Chord: Codable, Equatable, Sendable {
        public let at: Double
        /// Pitches from 0 (C) to 11 (B). None while the music rests.
        public let tones: [Int]
        public init(at: Double, tones: [Int]) {
            self.at = at
            self.tones = tones
        }
    }
    public struct Note: Codable, Equatable, Sendable {
        public let at: Double, pitch: Int
        public init(at: Double, pitch: Int) {
            self.at = at
            self.pitch = pitch
        }
    }

    /// Seconds from the start of the recording.
    public let bars: [Double]
    public let chords: [Chord]
    /// The tune as merges play it, in semitones from middle C.
    public let tune: [Int]
    /// The two bars that say it all, squeezed into a second or so.
    public let hook: [Note]

    public init(bars: [Double], chords: [Chord], tune: [Int], hook: [Note]) {
        self.bars = bars
        self.chords = chords
        self.tune = tune
        self.hook = hook
    }

    public func tones(at time: Double) -> [Int] { chords.last { $0.at <= time }?.tones ?? [] }
}
