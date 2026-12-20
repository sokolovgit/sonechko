import Foundation

/// The little orchestra. Every instrument turns a pitch and a length into samples.
public enum Instrument: String, Sendable, CaseIterable {
    case felt, lowFelt, string, bandura, kalimba, musicBox, mutedBox, reed, whistle, pad, strings, bass, shaker, bird

    /// One note. `hold` is how many seconds the key is down; what rings after that depends on the instrument.
    public func play(_ f: Double, _ hold: Double, seed: UInt64 = 1) -> [Float] { sound(f, hold, seed).map { $0 * level } }

    /// Makes everyone equally loud, so that the same gain means the same for all.
    private var level: Float {
        switch self {
        case .felt: 0.57
        case .lowFelt: 0.59
        case .musicBox, .bass: 0.79
        case .string: 0.33
        case .bandura: 0.21
        case .kalimba: 0.56
        case .mutedBox: 0.5
        case .reed: 0.54
        case .whistle: 0.47
        case .pad: 0.166
        case .strings: 0.148
        case .shaker: 0.73
        case .bird: 0.4
        }
    }

    private func sound(_ f: Double, _ hold: Double, _ seed: UInt64) -> [Float] {
        switch self {
        case .felt: Self.piano(f, hold, colour: [1, 0.5, 0.3, 0.17, 0.1, 0.05, 0.03], softness: 0.006, wood: 0.5, seed)
        case .lowFelt: Self.piano(f, hold, colour: [1, 0.42, 0.18, 0.08, 0.03], softness: 0.011, wood: 0.8, seed)
        case .string: Self.nylon(f, hold, seed)
        case .bandura: Self.bandura(f, hold, seed)
        case .kalimba: Synth.ring([.init(f, 1, 2.6), .init(f * 2.76, 0.32, 16), .init(f * 5.4, 0.12, 38)], min(3.2, hold + 2))
        case .musicBox: Synth.ring([.init(f, 0.6, 2.2), .init(f * 2.01, 0.3, 3.5), .init(f * 3.98, 0.15, 7)], 2.6, attack: 0.003)
        case .mutedBox: Synth.ring([.init(f, 0.7, 1.7), .init(f * 1.0003, 0.2, 1.1), .init(f * 2.01, 0.13, 4.5), .init(f * 5.2, 0.05, 24)], 3.2, attack: 0.004)
        case .reed: Self.reed(f, hold, seed)
        case .whistle: Self.whistle(f, hold, seed)
        // Short notes speak sooner, or they'd never be heard.
        case .pad: Self.shaped(Synth.hum(f, hold + 3.5, harmonics: [1, 0.3, 0.13, 0.07, 0.045, 0.03, 0.02], cents: [0, 4.5, -4], floor: 180), hold, attack: min(1.3, hold * 0.4), release: 1.25, breath: 0.12, 0.23)
        case .strings: Self.shaped(Synth.hum(f, hold + 2, harmonics: [1, 0.42, 0.24, 0.15, 0.1, 0.06, 0.04], cents: [-4, 0, 4.5], sway: 0.05, swayRate: 5.1, floor: 180), hold, attack: min(0.5, hold * 0.25), release: 2.6, breath: 0.08, 0.31)
        case .bass: Self.bass(f, hold)
        case .shaker: Self.shaker(seed)
        case .bird: Self.bird(seed)
        }
    }

    /// Keeps sounding for as long as it's held, so a note that the next chord shares needn't start again.
    public var isSteady: Bool { [.pad, .strings, .reed].contains(self) }

    /// A felt-covered piano: soft hammers, quickly fading overtones, and two strings to a note, of which the second sings on.
    private static func piano(_ f: Double, _ hold: Double, colour: [Double], softness: Double, wood: Double, _ seed: UInt64) -> [Float] {
        let fading = f / 400 + 0.55
        var partials: [Synth.Partial] = []
        for (k, a) in colour.enumerated() {
            let h = Double(k + 1), high = f * h * (1 + 0.0004 * h * h), decay = (0.4 + 0.7 * h) * fading
            partials += [.init(high, a * 0.42, decay), .init(high * 1.0004, a * 0.25, decay * 0.45)]
        }
        var out = Synth.ring(partials, hold + 1.8, attack: softness), noise = Noise(seed)
        for i in 0..<min(out.count, 5000) { out[i] += Float(noise.soft(0.08) * exp(-70 * Double(i) / Synth.rate) * wood) }
        release(&out, after: hold, 3.2)
        return out
    }

    /// A plucked string. Every touch lands in a slightly different place, so no two notes are quite the same.
    /// `place` is where the finger sits (overtones with a node there stay silent), `bright` is where the overtones start to fade in hertz,
    /// and `shimmer` is how much the neighbouring strings hum along.
    private static func plucked(_ f: Double, _ hold: Double, _ seed: UInt64, place: Double, bright: Double, fading: (Double) -> Double, shimmer: Double, nail: Double) -> [Float] {
        var noise = Noise(seed), partials: [Synth.Partial] = []
        let spot = place * (1 + noise.white() * 0.12), top = bright * (1 + noise.white() * 0.15)
        for k in 1...14 {
            let h = Double(k), high = f * h * (1 + 0.00007 * h * h), size = sin(h * .pi * spot) / (h * sin(.pi * spot)) / (1 + high * high / (top * top))
            partials.append(.init(high, size * (1 + noise.white() * 0.1), fading(high)))
            if shimmer > 0, k < 4 { partials.append(.init(high * 1.0009, size * shimmer, 0.7)) }
        }
        var out = Synth.ring(partials, hold + 1.8, attack: 0.002)
        for i in 0..<min(out.count, 500) { out[i] += Float(noise.soft(0.5) * exp(-700 * Double(i) / Synth.rate) * nail) }
        return out
    }

    private static func nylon(_ f: Double, _ hold: Double, _ seed: UInt64) -> [Float] {
        plucked(f, hold, seed, place: 0.155, bright: 5200 + 2 * f, fading: { 1.3 + $0 * 0.001 + $0 * $0 * 1.2e-7 }, shimmer: 0, nail: 0.2)
    }

    /// Long metal strings that keep each other company: bright at the touch, then a slow glow.
    private static func bandura(_ f: Double, _ hold: Double, _ seed: UInt64) -> [Float] {
        var out = plucked(f, hold + 0.4, seed, place: 0.115, bright: 6000 + 2 * f, fading: { 0.9 + $0 * 0.0009 }, shimmer: 0.25, nail: 0.25)
        release(&out, after: hold + 0.3, 1.8)
        return out
    }

    /// A small squeeze box heard from the next room: two reeds that don't quite agree.
    private static func reed(_ f: Double, _ hold: Double, _ seed: UInt64) -> [Float] {
        var out = Synth.hum(f, hold + 0.3, harmonics: [1, 0.5, 0.34, 0.2, 0.11, 0.06, 0.035], cents: [-3, 3.5]), noise = Noise(seed)
        for i in out.indices { out[i] = out[i] * 0.3 + Float(noise.soft(0.12) * 0.012) }
        return shaped(out, hold, attack: 0.09, release: 16, breath: 0.07, 0.6)
    }

    /// A little wooden pipe with some breath in it.
    private static func whistle(_ f: Double, _ hold: Double, _ seed: UInt64) -> [Float] {
        var out = Synth.hum(f, hold + 0.3, harmonics: [1, 0.1, 0.06, 0.015], cents: [0], sway: 0.13, swayRate: 4.7), noise = Noise(seed)
        for i in out.indices { out[i] = out[i] * 0.62 + Float(noise.soft(0.3) * 0.03) }
        return shaped(out, hold, attack: 0.055, release: 18, breath: 0.05, 4.7)
    }

    private static func bass(_ f: Double, _ hold: Double) -> [Float] {
        var out = Synth.ring([.init(f, 0.5, 1.5), .init(f * 2, 0.36, 2.6), .init(f * 3, 0.17, 4), .init(f * 4, 0.06, 7)], hold + 0.5, attack: 0.008)
        release(&out, after: hold, 12)
        return out
    }

    private static func shaker(_ seed: UInt64) -> [Float] {
        var n = Noise(seed), previous = 0.0
        return Synth.render(0.11) { t in
            let w = n.white(), high = w - previous
            previous = w
            return high * 0.3 * sin(.pi * min(1, t / 0.1))
        }
    }

    /// A small bird a few gardens away.
    private static func bird(_ seed: UInt64) -> [Float] {
        var n = Noise(seed)
        let base = 2900 + n.white() * 500, count = 2 + Int(abs(n.white()) * 3)
        return Synth.render(Double(count) * 0.16 + 0.2) { t in
            let k = Int(t / 0.16), local = t - Double(k) * 0.16
            guard k < count, local < 0.11 else { return 0 }
            return sin(2 * .pi * (base * local + 2600 * local * local * (k.isMultiple(of: 2) ? 1 : -1))) * sin(.pi * local / 0.11)
        }
    }

    /// Lets go of the key: the sound dies away `speed` times faster from then on.
    private static func release(_ x: inout [Float], after hold: Double, _ speed: Double) {
        let shrink = Float(exp(-speed / Synth.rate))
        var gain: Float = 1
        for i in min(x.count, Int(hold * Synth.rate))..<x.count {
            gain *= shrink
            x[i] *= gain
        }
    }

    /// For tones that don't fade by themselves: a slow start, a slight breath, and an end.
    private static func shaped(_ x: [Float], _ hold: Double, attack: Double, release speed: Double, breath: Double, _ breathRate: Double) -> [Float] {
        var out = x
        for i in out.indices {
            let t = Double(i) / Synth.rate, rise = min(1, t / attack), left = Double(out.count - i) / Synth.rate
            out[i] *= Float(rise * rise * (3 - 2 * rise) * (1 + breath * Synth.sine(breathRate, t)) * min(1, left / 0.02))
        }
        release(&out, after: hold, speed)
        return out
    }
}
