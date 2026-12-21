import simd

/// Where a drawing lies on the sheet that holds all drawings of a figure.
public struct Tile: Sendable {
    /// Texture coordinates of the top left corner, and the way to the bottom right one.
    public var corner: V2, size: V2
    /// How much of a full turn lies beyond each end of a wrapped drawing.
    public var spare: Float
    public init(corner: V2, size: V2, spare: Float = 0) {
        self.corner = corner
        self.size = size
        self.spare = spare
    }
    func at(_ s: Float, _ t: Float) -> V2 { corner + size * V2(s, t) }
}

/// Everything there is to see of a figure at one moment: one long ribbon of small quads, in painter's order.
/// Collapsed rows join the pieces, so a whole figure fits into one warp grid, with one depth and one draw call.
public struct Strips: Sendable {
    public private(set) var source: [V2] = []
    public private(set) var target: [V2] = []
    /// SpriteKit writes past its buffer somewhere above 11000 rows.
    public static let limit = 8000
    public var rows: Int { max(0, source.count / 2 - 1) }

    /// The part of figure space that becomes the unit square.
    public var corner: V2, size: V2
    private var fresh = true

    public init(corner: V2, size: V2) {
        self.corner = corner
        self.size = size
    }

    mutating func clear() {
        source.removeAll(keepingCapacity: true)
        target.removeAll(keepingCapacity: true)
        fresh = true
    }

    mutating func begin() { fresh = true }
    /// Forgets everything after the first `count` points.
    mutating func back(to count: Int) {
        source.removeLast(source.count - count)
        target.removeLast(target.count - count)
    }

    mutating func row(_ a: V2, _ ta: V2, _ b: V2, _ tb: V2) {
        guard source.count < 2 * Self.limit else { return }
        let a = (a - corner) / size, b = (b - corner) / size
        if fresh, let s = source.last, let t = target.last {
            for _ in 0..<2 { source.append(s); target.append(t) }
            for _ in 0..<2 { source.append(ta); target.append(a) }
        }
        fresh = false
        source.append(ta)
        source.append(tb)
        target.append(a)
        target.append(b)
    }
}

/// Repeatable uneven numbers for a line drawn by hand, from -1 to 1.
enum Wobble {
    private static let table: [Float] = {
        var z: UInt64 = 0x51_7C_C1_B7_27_22_0A_95
        return (0..<1024).map { _ in
            z ^= z << 13
            z ^= z >> 7
            z ^= z << 17
            return Float(z >> 40) / Float(1 << 23) - 1
        }
    }()
    static func at(_ x: Float, _ seed: Int) -> Float {
        let i = x.rounded(.down), f = x - i, k = Int(i) &+ seed &* 37
        let a = table[k & 1023], b = table[(k + 1) & 1023]
        return a + (b - a) * f * f * (3 - 2 * f)
    }
}
