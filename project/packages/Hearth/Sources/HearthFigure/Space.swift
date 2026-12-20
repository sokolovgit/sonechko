import Foundation
import simd

public typealias V2 = SIMD2<Float>
public typealias V3 = SIMD3<Float>

extension Float {
    public var radians: Float { self * .pi / 180 }
    public var degrees: Float { self * 180 / .pi }
}

/// 0 to 1, slow at both ends.
public func eased(_ x: Float) -> Float {
    let t = min(1, max(0, x))
    return t * t * (3 - 2 * t)
}

/// 0 at `low` and 1 at `high`, smooth between. `low` may be the larger one.
public func ramp(_ x: Float, _ low: Float, _ high: Float) -> Float { eased((x - low) / (high - low)) }

public func mix<T: Springy>(_ a: T, _ b: T, _ k: Float) -> T { a + (b - a) * k }

/// The same direction, between -180 and 180 degrees.
public func wrapped(_ degrees: Float) -> Float { degrees - 360 * ((degrees + 180) / 360).rounded(.down) }

/// A smooth curve through points, `t` from 0 to 1 between `b` and `c`.
public func curve<T: Springy>(_ a: T, _ b: T, _ c: T, _ d: T, _ t: Float) -> T {
    let t2 = t * t, t3 = t2 * t
    let wa = -0.5 * t3 + t2 - 0.5 * t, wb = 1.5 * t3 - 2.5 * t2 + 1, wc = -1.5 * t3 + 2 * t2 + 0.5 * t, wd = 0.5 * t3 - 0.5 * t2
    return a * wa + b * wb + (c * wc + d * wd)
}

/// A place with directions: x is right, y is up and z comes towards us. Every part hangs on another one by such a frame.
public struct Frame: Sendable {
    public var at: V3
    public var axes: simd_float3x3

    public init(_ at: V3 = .zero, axes: simd_float3x3 = matrix_identity_float3x3) {
        self.at = at
        self.axes = axes
    }

    public func callAsFunction(_ p: V3) -> V3 { at + axes * p }
    public func callAsFunction(_ x: Float, _ y: Float, _ z: Float) -> V3 { self(V3(x, y, z)) }
    public func moved(_ by: V3) -> Frame { Frame(self(by), axes: axes) }
    public func local(_ p: V3) -> V3 { axes.transpose * (p - at) }

    /// Degrees, the way a head moves: `turn` to its left (our right), `nod` down, `tilt` to our right.
    public func turned(_ turn: Float = 0, nod: Float = 0, tilt: Float = 0) -> Frame {
        Frame(at, axes: axes * Self.rotation(turn, nod: nod, tilt: tilt))
    }

    /// Turns everything about a point given in this frame.
    public func turned(_ turn: Float = 0, nod: Float = 0, tilt: Float = 0, about p: V3) -> Frame {
        moved(p).turned(turn, nod: nod, tilt: tilt).moved(-p)
    }

    public static func rotation(_ turn: Float, nod: Float = 0, tilt: Float = 0) -> simd_float3x3 {
        let a = turn.radians, b = nod.radians, c = -tilt.radians
        let (sa, ca, sb, cb, sc, cc) = (sin(a), cos(a), sin(b), cos(b), sin(c), cos(c))
        return simd_float3x3(
            V3(ca * cc + sa * sb * sc, cb * sc, -sa * cc + ca * sb * sc),
            V3(-ca * sc + sa * sb * cc, cb * cc, sa * sc + ca * sb * cc),
            V3(sa * cb, -sb, ca * cb)
        )
    }
}
