import Foundation
import simd

/// Chance that can be repeated, so a film looks the same every time.
public struct Dice: Sendable {
    private var state: UInt64
    public init(_ seed: Int) { state = UInt64(bitPattern: Int64(seed)) &* 0x9E37_79B9_7F4A_7C15 | 1 }
    public mutating func roll(_ r: ClosedRange<Float>) -> Float {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return r.lowerBound + (r.upperBound - r.lowerBound) * Float(state >> 40) / Float(1 << 24)
    }
}

/// Eyelids: 1 is open. Blinks come at uneven gaps and now and then in pairs.
public struct Blink: Sendable {
    private var next: Float, t: Float = 9, long: Float = 0.13, lids: Float = 1
    private var dice: Dice
    public var gaps: ClosedRange<Float>
    /// Cats also close their eyes slowly at someone they like.
    public var slow: Float

    public init(_ seed: Int, gaps: ClosedRange<Float> = 2...6, slow: Float = 0) {
        dice = Dice(seed)
        self.gaps = gaps
        self.slow = slow
        next = dice.roll(gaps)
    }

    public mutating func blink(slowly: Bool = false) {
        long = slowly ? 1.1 : 0.15
        // Eyes that are half shut go on closing from there, and the next blink waits until they're open again. Neither may snap them open.
        t = 0.35 * long * (0.5 - sin(asin(1 - 2 * (1 - lids)) / 3))
        next = max(next, long + 0.3)
    }

    public mutating func move(_ dt: Float) -> Float {
        t += dt
        next -= dt
        if next <= 0 {
            blink(slowly: dice.roll(0...1) < slow)
            next = dice.roll(0...1) < 0.15 ? 0.28 + long : dice.roll(gaps)
        }
        let u = t / long
        // Shuts faster than it opens.
        lids = u >= 1 ? 1 : u < 0.35 ? 1 - eased(u / 0.35) : u < 0.5 ? 0 : eased((u - 0.5) / 0.5)
        return lids
    }
}

/// Looks somewhere else now and then, never in a rhythm.
public struct Glances: Sendable {
    public private(set) var goal = V3.zero
    private var next: Float = 0.6
    private var dice: Dice
    public var gaps: ClosedRange<Float>
    /// How far to the side, up and down, and how much the head tilts.
    public var range: V3

    public init(_ seed: Int, gaps: ClosedRange<Float> = 0.8...3, range: V3) {
        dice = Dice(seed)
        self.gaps = gaps
        self.range = range
    }

    public mutating func move(_ dt: Float) -> V3 {
        next -= dt
        if next <= 0 {
            next = dice.roll(gaps)
            // Often back to the middle, otherwise it looks nervous.
            goal = dice.roll(0...1) < 0.4 ? .zero : V3(dice.roll(-1...1), dice.roll(-1...1), dice.roll(-1...1)) * range
        }
        return goal
    }
}

/// Something that happens by itself now and then: the flick of an ear, a shift of weight.
public struct Now: Sendable {
    private var next: Float
    private var dice: Dice
    public var gaps: ClosedRange<Float>
    public init(_ seed: Int, gaps: ClosedRange<Float>) {
        dice = Dice(seed)
        self.gaps = gaps
        next = dice.roll(gaps)
    }
    public mutating func comes(_ dt: Float) -> Bool {
        next -= dt
        guard next <= 0 else { return false }
        next = dice.roll(gaps)
        return true
    }
    public mutating func roll(_ r: ClosedRange<Float>) -> Float { dice.roll(r) }
}

/// Breath from 0 to 1 and back. In is quicker than out.
public struct Breath: Sendable {
    private var t: Float = 0
    public var seconds: Float
    public init(_ seconds: Float) { self.seconds = seconds }
    public mutating func move(_ dt: Float) -> Float {
        t = (t + dt / seconds).truncatingRemainder(dividingBy: 1)
        return t < 0.42 ? eased(t / 0.42) : 1 - eased((t - 0.42) / 0.58)
    }
}

/// A string of points that hangs on something and follows it, each a little later than the one before: a tail, a braid, a scarf.
public struct Chain: Sendable {
    private var points: [Spring<V3>] = []
    /// Swings a second near the root and at the tip.
    public var rate: (root: Float, tip: Float)
    public var damping: Float
    /// No point goes further than this in a second, as seen from the body.
    public var quick: Float

    public init(rate: (root: Float, tip: Float) = (4.5, 2), damping: Float = 0.45, quick: Float = 390) {
        self.rate = rate
        self.damping = damping
        self.quick = quick
    }

    /// `goal` is the shape at rest. The first point is tied to it, and the lengths between the points stay as they are there.
    /// `along` is how far the body went in this frame, so that the tail can keep up with it.
    public mutating func follow(_ goal: [V3], along: V3 = .zero, _ dt: Float) -> [V3] {
        guard points.count == goal.count else { points = goal.map { Spring($0) }; return goal }
        points[0] = Spring(goal[0])
        for i in 1..<goal.count {
            let k = Float(i) / Float(goal.count - 1), before = points[i].value
            points[i].swing(goal[i], rate: rate.root + (rate.tip - rate.root) * k, damping: damping, dt)
            let off = points[i].value - points[i - 1].value, l = simd_length(off), long = simd_distance(goal[i], goal[i - 1])
            if l > 0.001 { points[i].value = points[i - 1].value + off * (mix(long, l, pow(0.15, dt * 60)) / l) }
            let go = points[i].value - before - along, far = simd_length(go)
            if far > quick * dt { points[i].value = before + along + go * (quick * dt / far) }
        }
        return points.map(\.value)
    }
}
