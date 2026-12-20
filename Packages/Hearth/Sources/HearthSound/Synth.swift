import Foundation

/// Offline sound making: functions of time become samples. No audio files needed.
public enum Synth {
    public static let rate = 44100.0

    /// Samples `f` for `seconds`, with a tiny fade at the end so nothing clicks.
    public static func render(_ seconds: Double, gain: Double = 1, _ f: (Double) -> Double) -> [Float] {
        let n = Int(seconds * rate)
        return (0..<n).map { i in
            let t = Double(i) / rate
            return Float(soft(f(t) * gain * min(1, (seconds - t) / 0.012)))
        }
    }

    /// Leaves quiet sound alone and rounds off anything close to the limit, so loud moments stay warm.
    private static func soft(_ x: Double) -> Double {
        let size = abs(x)
        return size <= 0.7 ? x : (0.7 + 0.28 * tanh((size - 0.7) / 0.28)) * (x < 0 ? -1 : 1)
    }

    /// Semitones above middle C to hertz.
    public static func hz(_ semitones: Double) -> Double { 261.6256 * pow(2, semitones / 12) }

    public static func sine(_ f: Double, _ t: Double) -> Double { sin(2 * .pi * f * t) }

    /// A thumb piano: a warm body with two quick metallic overtones.
    public static func kalimba(_ t: Double, _ f: Double, decay: Double = 5.5) -> Double {
        guard t >= 0 else { return 0 }
        let body: Double = sine(f, t) * exp(-decay * t)
        let ring: Double = 0.32 * sine(f * 2.76, t) * exp(-16 * t)
        let click: Double = 0.12 * sine(f * 5.4, t) * exp(-38 * t)
        return min(1, t / 0.002) * (body + ring + click)
    }

    /// A small bell or glockenspiel bar.
    public static func bell(_ t: Double, _ f: Double, decay: Double = 3) -> Double {
        guard t >= 0 else { return 0 }
        let a: Double = sine(f, t) * exp(-decay * t), b: Double = 0.5 * sine(f * 2.01, t) * exp(-decay * 1.6 * t)
        let c: Double = 0.25 * sine(f * 3.98, t) * exp(-decay * 3.2 * t)
        return min(1, t / 0.003) * (a + b + c) * 0.6
    }

    /// Notes one after another, in semitones from middle C.
    public static func arpeggio(_ notes: [Double], gap: Double, tail: Double, gain: Double, decay: Double = 4, _ voice: (Double, Double, Double) -> Double) -> [Float] {
        render(Double(notes.count) * gap + tail, gain: gain) { t in
            var sum = 0.0
            for (i, note) in notes.enumerated() where t >= Double(i) * gap { sum += voice(t - Double(i) * gap, hz(note), decay) }
            return sum
        }
    }
}

/// Repeatable noise, with a smoothed version for softer textures.
public struct Noise {
    private var state: UInt64
    private var held = 0.0
    public init(_ seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 | 1 }
    /// -1 ... 1
    public mutating func white() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state >> 11) * 0x1p-53 * 2 - 1
    }
    /// Lower `k` is darker.
    public mutating func soft(_ k: Double) -> Double {
        held += k * (white() - held)
        return held
    }
}
