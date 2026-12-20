import Foundation

/// A stereo canvas for offline music: place notes in time, add a room, level it.
public final class Mix {
    public private(set) var left: [Float]
    public private(set) var right: [Float]
    /// What's sent to the reverb.
    private var wetLeft: [Float], wetRight: [Float]
    private let rate = Synth.rate

    public init(seconds: Double) {
        let n = Int(seconds * Synth.rate)
        left = .init(repeating: 0, count: n)
        right = left
        wetLeft = left
        wetRight = left
    }

    /// Adds samples at a time, panned from -1 to 1, with `room` sent to the reverb.
    public func add(_ samples: [Float], at time: Double, gain: Double, pan: Double = 0, room: Double = 0.3) {
        let start = Int(time * rate)
        guard start >= 0, start < left.count else { return }
        let angle = (pan + 1) * .pi / 4, l = Float(cos(angle) * gain), r = Float(sin(angle) * gain), w = Float(room)
        for i in 0..<min(samples.count, left.count - start) {
            let a = samples[i] * l, b = samples[i] * r
            left[start + i] += a
            right[start + i] += b
            wetLeft[start + i] += a * w
            wetRight[start + i] += b * w
        }
    }

    /// Applies the reverb, fades both ends and brings the loudest moment to `peak`.
    public func finish(peak: Float = 0.7, fadeIn: Double = 0.4, fadeOut: Double = 4) {
        let roomL = Self.reverb(wetLeft, spread: 0), roomR = Self.reverb(wetRight, spread: 23)
        for i in left.indices {
            left[i] += roomL[i]
            right[i] += roomR[i]
        }
        var loudest: Float = 0.0001
        for i in left.indices { loudest = max(loudest, abs(left[i]), abs(right[i])) }
        let inSamples = Int(fadeIn * rate), outSamples = Int(fadeOut * rate), n = left.count
        for i in left.indices {
            let fade = min(1, Float(i) / Float(max(1, inSamples)), Float(n - i) / Float(max(1, outSamples)))
            left[i] *= peak / loudest * fade
            right[i] *= peak / loudest * fade
        }
    }

    /// Eight damped echoes into four diffusers: a small warm room.
    private static func reverb(_ input: [Float], spread: Int) -> [Float] {
        var out = [Float](repeating: 0, count: input.count)
        for delay in [1557, 1617, 1491, 1422, 1277, 1356, 1188, 1116] {
            var line = [Float](repeating: 0, count: delay + spread), p = 0
            var damp: Float = 0
            for i in input.indices {
                let y = line[p]
                damp = y * 0.62 + damp * 0.38
                line[p] = input[i] * 0.03 + damp * 0.86
                p = p + 1 == line.count ? 0 : p + 1
                out[i] += y
            }
        }
        for delay in [556, 441, 341, 225] {
            var line = [Float](repeating: 0, count: delay + spread), p = 0
            for i in out.indices {
                let y = line[p]
                line[p] = out[i] + y * 0.5
                out[i] = y - out[i]
                p = p + 1 == line.count ? 0 : p + 1
            }
        }
        return out
    }
}

/// Instruments. Each returns one note as samples; `hold` is how long the key is down.
public enum Voice {
    public static func kalimba(_ f: Double, _ hold: Double) -> [Float] { Synth.render(min(3.2, hold + 2)) { Synth.kalimba($0, f, decay: 2.6) } }

    public static func musicBox(_ f: Double, _ hold: Double) -> [Float] { Synth.render(2.6) { Synth.bell($0, f, decay: 2.2) } }

    /// A plucked nylon string: noise going round a loop that gets softer each time.
    public static func string(_ f: Double, _ hold: Double, seed: UInt64 = 1) -> [Float] {
        // The loop can only be a whole number of samples long, so it's played back slightly faster or slower to be in tune.
        let n = Int((hold + 1.6) * Synth.rate), size = max(8, Int((Synth.rate / f - 0.5).rounded())), speed = f * (Double(size) + 0.5) / Synth.rate
        var noise = Noise(seed &+ UInt64(f)), loop = (0..<size).map { _ in Float(noise.soft(0.42)) }
        let mean = loop.reduce(0, +) / Float(size)
        for i in loop.indices { loop[i] = (loop[i] - mean) * 1.7 }
        var p = 0
        let loss: Float = f < 180 ? 0.4985 : 0.4975
        let raw = (0..<Int(Double(n) * speed) + 2).map { _ in
            let next = p + 1 == size ? 0 : p + 1, y = loop[p]
            loop[p] = (loop[p] + loop[next]) * loss
            p = next
            return y
        }
        return (0..<n).map { i in
            let x = Double(i) * speed, k = Int(x), part = Float(x - Double(k))
            return (raw[k] * (1 - part) + raw[k + 1] * part) * min(1, Float(n - i) / 2000)
        }
    }

    /// A felt-covered piano: soft hammers, quickly fading overtones.
    public static func felt(_ f: Double, _ hold: Double) -> [Float] {
        let length = hold + 1.8
        var noise = Noise(UInt64(f * 10))
        return Synth.render(length) { t in
            var x = 0.0
            for (k, a) in [1.0, 0.42, 0.2, 0.09, 0.045].enumerated() {
                let h = Double(k + 1), detune = 1 + 0.0004 * h * h
                let one: Double = Synth.sine(f * h * detune, t) + 0.6 * Synth.sine(f * h * detune * 1.0011, t)
                x += a * one * exp(-(0.9 + 0.9 * h) * t * (f / 400 + 0.55))
            }
            let release = t > hold ? exp(-3.2 * (t - hold)) : 1
            return (x * 0.42 * min(1, t / 0.006) + noise.soft(0.08) * exp(-70 * t) * 0.5) * release
        }
    }

    /// A slow breath of sound under everything.
    public static func pad(_ f: Double, _ hold: Double) -> [Float] {
        let length = hold + 1.6
        return Synth.render(length) { t in
            var x = 0.0
            for (d, a) in [(1.0, 1.0), (1.004, 0.8), (0.9965, 0.8)] {
                x += a * (Synth.sine(f * d, t) + 0.28 * Synth.sine(f * d * 2, t) + 0.1 * Synth.sine(f * d * 3, t))
            }
            let envelope = min(1, t / 1.3) * (t > hold ? exp(-2.4 * (t - hold)) : 1)
            return x * 0.22 * envelope * (1 + 0.12 * Synth.sine(0.23, t))
        }
    }

    public static func bass(_ f: Double, _ hold: Double) -> [Float] {
        Synth.render(hold + 0.5) { t in
            let x: Double = Synth.sine(f, t) + 0.35 * Synth.sine(f * 2, t) * exp(-5 * t) + 0.12 * Synth.sine(f * 3, t) * exp(-9 * t)
            return x * 0.6 * min(1, t / 0.008) * exp(-1.5 * t) * (t > hold ? exp(-12 * (t - hold)) : 1)
        }
    }

    /// A soft shaker.
    public static func shaker(_ seed: UInt64) -> [Float] {
        var n = Noise(seed), previous = 0.0
        return Synth.render(0.11) { t in
            let w = n.white(), high = w - previous
            previous = w
            return high * 0.3 * sin(.pi * min(1, t / 0.1))
        }
    }

    /// A small bird a few gardens away.
    public static func bird(_ seed: UInt64) -> [Float] {
        var n = Noise(seed)
        let base = 2900 + n.white() * 500, count = 2 + Int(abs(n.white()) * 3)
        return Synth.render(Double(count) * 0.16 + 0.2) { t in
            let k = Int(t / 0.16), local = t - Double(k) * 0.16
            guard k < count, local < 0.11 else { return 0 }
            return sin(2 * .pi * (base * local + 2600 * local * local * (k.isMultiple(of: 2) ? 1 : -1))) * sin(.pi * local / 0.11)
        }
    }
}
