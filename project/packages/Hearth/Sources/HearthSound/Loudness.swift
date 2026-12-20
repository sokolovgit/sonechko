import Foundation

/// How loud something sounds, measured the way broadcasters do it (ITU-R BS.1770). 0 is as loud as it gets, -20 is calm music.
public struct Loudness {
    /// Energy so far, after the ear's own filter. One value per sample, plus a zero in front.
    private let energy: [Double]

    public init(_ left: [Float], _ right: [Float]) {
        var sum = [Double](repeating: 0, count: left.count + 1)
        for channel in [left, right] {
            var shelf = Filter(b: (1.5308412300498355, -2.6509799951536985, 1.1690790799210682), a: (-1.6636551132560204, 0.7125954280732254))
            var rumble = Filter(b: (1, -2, 1), a: (-1.9891696736297957, 0.9891990357870394))
            for i in channel.indices {
                let y = rumble(shelf(Double(channel[i])))
                sum[i + 1] += y * y
            }
        }
        for i in 1..<sum.count { sum[i] += sum[i - 1] }
        energy = sum
    }

    /// Loudness of a stretch of time.
    public func over(_ start: Double, _ seconds: Double) -> Double {
        let from = max(0, Int(start * Synth.rate)), to = min(energy.count - 1, from + Int(seconds * Synth.rate))
        guard to > from else { return -120 }
        return Self.level((energy[to] - energy[from]) / Double(to - from))
    }

    /// Loudness of the whole thing. Silence and the quietest moments don't count.
    public var whole: Double {
        let all = stride(from: 0, to: Double(energy.count - 1) / Synth.rate - 0.4, by: 0.1).map { over($0, 0.4) }.filter { $0 > -70 }
        func mean(_ x: [Double]) -> Double { x.isEmpty ? -120 : Self.level(x.reduce(0) { $0 + pow(10, ($1 + 0.691) / 10) } / Double(x.count)) }
        let gate = mean(all) - 10
        return mean(all.filter { $0 > gate })
    }

    private static func level(_ power: Double) -> Double { 10 * log10(power + 1e-12) - 0.691 }
}
