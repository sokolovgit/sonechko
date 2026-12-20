/// SplitMix64. Small, fast and saved with the game, so every run can be replayed.
public struct SeededRandom: RandomNumberGenerator, Codable, Sendable, Equatable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// 0 ..< 1
    public mutating func unit() -> Double { Double(next() >> 11) * 0x1p-53 }
    public mutating func chance(_ p: Double) -> Bool { unit() < p }

    /// An index, picked by weight.
    public mutating func index(_ weights: [Double]) -> Int {
        var roll = unit() * weights.reduce(0, +)
        for (i, w) in weights.enumerated() {
            roll -= w
            if roll < 0 { return i }
        }
        return weights.count - 1
    }

    public mutating func pick<T>(_ list: [T]) -> T? { list.isEmpty ? nil : list[Int(next() % UInt64(list.count))] }
}
