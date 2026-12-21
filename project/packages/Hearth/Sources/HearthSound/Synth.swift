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
    public static func soft(_ x: Double) -> Double {
        let size = abs(x)
        return size <= 0.7 ? x : (0.7 + 0.28 * tanh((size - 0.7) / 0.28)) * (x < 0 ? -1 : 1)
    }

    /// Semitones above middle C to hertz.
    public static func hz(_ semitones: Double) -> Double { 261.6256 * pow(2, semitones / 12) }

    public static func sine(_ f: Double, _ t: Double) -> Double { sin(2 * .pi * f * t) }

    // MARK: Struck and plucked

    /// A sine that dies away. Struck and plucked things are a handful of these.
    public struct Partial: Sendable {
        let f: Double, size: Double, decay: Double
        public init(_ f: Double, _ size: Double, _ decay: Double) {
            self.f = f
            self.size = size
            self.decay = decay
        }
    }

    /// Adds up partials by turning an arrow a little for every sample, which is about 50 times faster than asking for sin and exp.
    public static func ring(_ partials: [Partial], _ seconds: Double, attack: Double = 0.002) -> [Float] {
        let n = Int(seconds * rate), heard = partials.filter { $0.f < 16000 }
        var out = [Float](repeating: 0, count: n)
        for first in stride(from: 0, to: heard.count, by: 8) {
            var x = SIMD8<Float>(), y = x, across = x, along = x
            for (k, p) in heard[first..<min(first + 8, heard.count)].enumerated() {
                let turn = 2 * .pi * p.f / rate, shrink = exp(-p.decay / rate)
                x[k] = Float(p.size)
                across[k] = Float(shrink * sin(turn))
                along[k] = Float(shrink * cos(turn))
            }
            out.withUnsafeMutableBufferPointer { out in
                for i in 0..<n {
                    out[i] += y.sum()
                    (x, y) = (x * along - y * across, x * across + y * along)
                }
            }
        }
        let start = min(n, Int(attack * rate)), end = min(n, Int(0.012 * rate))
        for i in 0..<start { out[i] *= Float(i) / Float(start) }
        for i in 0..<end { out[n - 1 - i] *= Float(i) / Float(end) }
        return out
    }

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

    // MARK: Blown and bowed

    /// One cycle of a steady tone, read by several copies that are slightly out of tune with each other.
    /// `sway` is the vibrato in semitones; it arrives late, the way a player does it. Whatever lies below `floor` hertz gives way to the overtones.
    static func hum(_ f: Double, _ seconds: Double, harmonics: [Double], cents: [Double], sway: Double = 0, swayRate: Double = 5, floor: Double = 0) -> [Float] {
        let size = 2048, n = Int(seconds * rate), kept = harmonics.prefix(max(1, Int(9000 / f)))
        var cycle = [Float](repeating: 0, count: size + 1)
        for (k, a) in kept.enumerated() {
            let here = pow(f * Double(k + 1), 4), loud = a * here / (here + pow(floor, 4))
            for i in 0...size { cycle[i] += Float(loud * sin(2 * .pi * Double((k + 1) * i) / Double(size))) }
        }
        var out = [Float](repeating: 0, count: n)
        for (copy, c) in cents.enumerated() {
            var at = Double(copy) * 0.37 * Double(size)
            let step = f * pow(2, c / 1200) / rate * Double(size)
            var i = 0
            while i < n {
                let t = Double(i) / rate, bend = pow(2, sway * min(1, t / 0.6) * sine(swayRate, t) / 12)
                for _ in 0..<min(64, n - i) {
                    let k = Int(at), part = Float(at - Double(k))
                    out[i] += cycle[k] * (1 - part) + cycle[k + 1] * part
                    at += step * bend
                    if at >= Double(size) { at -= Double(size) }
                    i += 1
                }
            }
        }
        return out
    }
}

/// Repeatable noise, with a smoothed version for softer textures.
public struct Noise: Sendable {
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
