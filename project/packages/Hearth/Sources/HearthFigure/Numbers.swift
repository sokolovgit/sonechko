import Foundation

/// A pose: a struct with nothing but `Float`s and structs of `Float`s in it.
/// It can be added, mixed and sprung as if it were one long row of numbers.
public protocol Numbers: Springy, Equatable { init() }

/// A point made of plain `Float`s. `SIMD3` has a hidden fourth number, which would spoil a row of numbers.
public struct Point3: Numbers {
    public var x: Float = 0, y: Float = 0, z: Float = 0
    public init() {}
    public init(_ x: Float, _ y: Float, _ z: Float) { (self.x, self.y, self.z) = (x, y, z) }
    public init(_ v: V3) { (x, y, z) = (v.x, v.y, v.z) }
    public var v: V3 { V3(x, y, z) }
}

extension Numbers {
    public static var zero: Self { Self() - Self() }
    public static var count: Int { MemoryLayout<Self>.size / MemoryLayout<Float>.size }

    private func joined(_ other: Self, _ f: (Float, Float) -> Float) -> Self {
        var out = self
        withUnsafeBytes(of: other) { b in
            withUnsafeMutableBytes(of: &out) { a in
                let a = a.assumingMemoryBound(to: Float.self), b = b.assumingMemoryBound(to: Float.self)
                for i in 0..<a.count { a[i] = f(a[i], b[i]) }
            }
        }
        return out
    }

    public static func + (a: Self, b: Self) -> Self { a.joined(b) { $0 + $1 } }
    public static func - (a: Self, b: Self) -> Self { a.joined(b) { $0 - $1 } }
    public static func * (a: Self, k: Float) -> Self { a.joined(a) { x, _ in x * k } }
    public static func += (a: inout Self, b: Self) { a = a + b }

    /// The same pose with a few numbers changed.
    public func with(_ change: (inout Self) -> Void) -> Self {
        var p = self
        change(&p)
        return p
    }
}

/// Carries a figure over a change of activity. Whatever was different at that moment fades away, so nothing ever jumps,
/// while the new movement plays at full strength from the start.
public struct Carry<Pose: Numbers>: Sendable {
    private var gap = Spring(Pose.zero)
    private var last: (Pose, Pose)?
    private var step: Float = 1 / 60
    /// The first pose of a new activity, until the next frame shows how fast that one moves by itself.
    private var fresh: (pose: Pose, frames: Int)?
    public var halfLife: Float = 0.108

    public init() {}

    /// Call in the frame where the activity changes, before `smooth`. `pose` is the first one of the new activity.
    public mutating func change(to pose: Pose, halfLife: Float = 0.108) {
        guard let (now, before) = last else { return }
        self.halfLife = halfLife
        gap.value = now - pose
        gap.speed = (now - before) * (1 / step)
        fresh = (pose, 0)
    }

    public mutating func smooth(_ pose: Pose, _ dt: Float) -> Pose {
        if let f = fresh {
            // What the new movement brings itself needn't be carried as well, or the two speeds would add up.
            if f.frames == 1 { gap.speed = gap.speed - (pose - f.pose) * (1 / max(dt, 0.001)) }
            fresh = f.frames == 1 ? nil : (f.pose, 1)
        }
        if last != nil { gap.follow(.zero, halfLife: halfLife, dt) }
        let out = pose + gap.value
        last = (out, last?.0 ?? out)
        step = max(dt, 0.001)
        return out
    }
}

/// Key poses with the time of each. Smooth through all of them, and at rest at both ends.
public struct Keys<Pose: Springy>: Sendable {
    public let list: [(at: Float, pose: Pose)]
    public init(_ list: [(Float, Pose)]) { self.list = list.map { (at: $0.0, pose: $0.1) } }

    public func pose(at t: Float) -> Pose {
        guard let first = list.first, let last = list.last else { return .zero }
        if t <= first.at { return first.pose }
        if t >= last.at { return last.pose }
        let i = list.lastIndex { $0.at <= t }!, a = list[i], b = list[i + 1], long = b.at - a.at, u = (t - a.at) / long
        func slope(_ k: Int) -> Pose {
            guard k > 0, k < list.count - 1 else { return .zero }
            return (list[k + 1].pose - list[k - 1].pose) * (1 / (list[k + 1].at - list[k - 1].at))
        }
        let u2 = u * u, u3 = u2 * u
        return a.pose * (2 * u3 - 3 * u2 + 1) + b.pose * (3 * u2 - 2 * u3) + slope(i) * ((u3 - 2 * u2 + u) * long) + slope(i + 1) * ((u3 - u2) * long)
    }
}
