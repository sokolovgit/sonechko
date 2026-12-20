import simd

/// Two bones from `root` to `goal`, like an arm or a leg. `hint` is the side the joint between them bends to.
/// Further away than the bones are long, they stretch a little before they let go, so feet stay where they stand.
public func reach(from root: V3, to goal: V3, _ upper: Float, _ lower: Float, hint: V3, stretch: Float = 1.25) -> (middle: V3, end: V3) {
    let way = goal - root, far = max(0.001, simd_length(way)), along = way / far
    let k = min(stretch, max(1, far / (upper + lower))), a = upper * k, b = lower * k
    let d = min(max(far, abs(a - b) + 0.01), a + b)
    var side = hint - along * simd_dot(hint, along)
    side = simd_length_squared(side) > 0.0001 ? simd_normalize(side) : simd_normalize(simd_cross(along, abs(along.x) < 0.9 ? V3(1, 0, 0) : V3(0, 1, 0)))
    let x = (a * a - b * b + d * d) / (2 * d), h = max(0, a * a - x * x).squareRoot()
    return (root + along * x + side * h, root + along * d)
}

/// Degrees to turn and nod so that something at `from` looks at `to`.
public func gaze(from: V3, to: V3) -> (turn: Float, nod: Float) {
    let d = to - from
    return (atan2(d.x, d.z).degrees, -atan2(d.y, max(0.001, simd_length(V2(d.x, d.z)))).degrees)
}
