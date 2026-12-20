import Foundation

/// Anything a spring can move.
public protocol Springy: Sendable {
    static func + (a: Self, b: Self) -> Self
    static func - (a: Self, b: Self) -> Self
    static func * (a: Self, k: Float) -> Self
    static var zero: Self { get }
}

extension Float: Springy {}
extension SIMD2<Float>: Springy {}
extension SIMD3<Float>: Springy {}

/// Solved exactly, so it moves the same at 30, 60 and 120 frames a second.
public struct Spring<Value: Springy>: Sendable {
    public var value: Value
    public var speed = Value.zero

    public init(_ value: Value) { self.value = value }

    /// Arrives without overshoot. From rest, half of the way is done after `halfLife` seconds, nine tenths after 2.3 of them.
    public mutating func follow(_ goal: Value, halfLife: Float, _ dt: Float) {
        let y = 1.678347 / max(halfLife, 0.0001), e = exp(-y * dt), from = value - goal, push = speed + from * y
        value = goal + (from + push * dt) * e
        speed = (speed - push * (y * dt)) * e
    }

    /// Swings past and settles, like hair or a tail. `rate` is swings a second; `damping` runs from 0, never stops, to 1, hardly swings.
    public mutating func swing(_ goal: Value, rate: Float, damping: Float, _ dt: Float) {
        let w = 2 * .pi * rate, y = w * damping / max(0.05, (1 - damping * damping).squareRoot())
        let e = exp(-y * dt), s = sin(w * dt), c = cos(w * dt)
        let from = value - goal, push = (speed + from * y) * (1 / w)
        value = goal + (from * c + push * s) * e
        speed = (speed * c - (from * w + push * y) * s) * e
    }
}

/// Starts at full speed and fades out, the way a head turns. Half of the way every `halfLife` seconds.
public func glide<T: Springy>(_ value: T, to goal: T, halfLife: Float, _ dt: Float) -> T {
    goal + (value - goal) * exp2(-dt / max(halfLife, 0.0001))
}
