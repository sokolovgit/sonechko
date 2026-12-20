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

    /// Adds the room. `light` is how many decibels the top gets. The boxy middle gives some up for it, because a phone's small speaker
    /// swallows the one and crowds the other.
    public func settle(light: Double = 0) {
        Self.reverb(&wetLeft, spread: 0, into: &left)
        Self.reverb(&wetRight, spread: 23, into: &right)
        wetLeft = []
        wetRight = []
        guard light > 0 else { return }
        Self.brighten(&left, by: light)
        Self.brighten(&right, by: light)
    }

    /// Settles it, brings the whole thing to a loudness, rounds off what's still too high and fades both ends.
    /// `evenness` from 0 to 1 pulls quiet and loud stretches towards each other; what's meant to be silent is listed in `rests`.
    public func finish(loudness: Double = -20, ceiling: Float = 0.66, light: Double = 0, evenness: Double = 0, rests: [Range<Double>] = [], fadeIn: Double = 0.4, fadeOut: Double = 4) {
        settle(light: light)
        if evenness > 0 { rideTheFader(evenness, rests) }
        let gain = Float(pow(10, (loudness - Loudness(left, right).whole) / 20)), knee = ceiling * 0.7
        let inSamples = Float(max(1, fadeIn * rate)), outSamples = Float(max(1, fadeOut * rate)), n = left.count
        func rounded(_ x: Float) -> Float {
            let size = abs(x)
            return size <= knee ? x : (knee + (ceiling - knee) * tanh((size - knee) / (ceiling - knee))) * (x < 0 ? -1 : 1)
        }
        for i in left.indices {
            let fade = min(1, Float(i) / inSamples, Float(n - i) / outSamples)
            left[i] = rounded(left[i] * gain) * fade
            right[i] = rounded(right[i] * gain) * fade
        }
    }

    private static func brighten(_ x: inout [Float], by light: Double) {
        var middle = Filter.bell(260, -0.6 * light), top = Filter.top(2000, light)
        for i in x.indices { x[i] = Float(top(middle(Double(x[i])))) }
    }

    /// A hand on the fader, so slow that nobody hears it move.
    private func rideTheFader(_ amount: Double, _ rests: [Range<Double>]) {
        let step = 0.5, width = 3.0, loudness = Loudness(left, right), end = Double(left.count) / rate
        let times = Array(stride(from: 0, to: end, by: step))
        let levels: [Double?] = times.map { t in
            let from = t - width / 2, to = t + width / 2
            return from < 1 || to > end - 6 || rests.contains { $0.lowerBound < to && from < $0.upperBound + 1 } ? nil : loudness.over(from, width)
        }
        let known = levels.indices.filter { levels[$0] != nil }
        guard !known.isEmpty else { return }
        let middle = known.reduce(0) { $0 + levels[$1]! } / Double(known.count)
        // Where nothing can be measured, the hand goes where the nearest music needs it.
        let gains = levels.indices.map { i in (middle - levels[known.min { abs($0 - i) < abs($1 - i) }!]!) * amount }
        let smooth = gains.indices.map { i in
            let near = gains[max(0, i - 4)...min(gains.count - 1, i + 4)]
            return near.reduce(0, +) / Double(near.count)
        }
        for i in left.indices {
            let x = Double(i) / rate / step, k = min(Int(x), smooth.count - 1), next = min(k + 1, smooth.count - 1)
            let gain = Float(pow(10, (smooth[k] + (smooth[next] - smooth[k]) * (x - Double(k))) / 20))
            left[i] *= gain
            right[i] *= gain
        }
    }

    /// Eight damped echoes into four diffusers: a small warm room.
    private static func reverb(_ input: inout [Float], spread: Int, into dry: inout [Float]) {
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
        for i in dry.indices { dry[i] += out[i] }
    }
}
