import Foundation
import simd

/// One slice through a solid: an ellipse somewhere in space.
public struct Ring: Sendable {
    public var at: V3
    /// Half the width and half the depth, as directions. `front` is where the middle of an unrolled drawing goes.
    public var side: V3, front: V3

    public init(_ at: V3, side: V3, front: V3) {
        self.at = at
        self.side = side
        self.front = front
    }
    /// A point on the edge. 0 is the front, positive goes to the side.
    public func point(_ phi: Float) -> V3 { at + side * sin(phi) + front * cos(phi) }

    static func between(_ a: Ring, _ b: Ring, _ c: Ring, _ d: Ring, _ t: Float) -> Ring {
        Ring(curve(a.at, b.at, c.at, d.at, t), side: curve(a.side, b.side, c.side, d.side, t), front: curve(a.front, b.front, c.front, d.front, t))
    }
}

extension Array where Element == Ring {
    /// Slices along a smooth curve through points, with half a width and half a depth at each point. `side` is where the width goes at the start;
    /// from there on it turns no more than the curve makes it.
    public static func along(_ path: [V3], _ sizes: [V2], cuts: Int, side: V3) -> [Ring] {
        var out: [Ring] = [], across = side
        out.reserveCapacity((path.count - 1) * cuts + 1)
        for i in 0..<(path.count - 1) {
            let a = Swift.max(0, i - 1), d = Swift.min(path.count - 1, i + 2), last = i == path.count - 2
            for k in 0...(last ? cuts : cuts - 1) {
                let t = Float(k) / Float(cuts)
                func at(_ t: Float) -> V3 { curve(path[a], path[i], path[i + 1], path[d], t) }
                let way = at(t + 0.04) - at(t - 0.04), long = simd_length(way)
                let along = long > 0.0001 ? way / long : V3(0, -1, 0), flat = across - along * simd_dot(across, along)
                if simd_length_squared(flat) > 0.0025 { across = simd_normalize(flat) }
                let size = curve(sizes[a], sizes[i], sizes[i + 1], sizes[d], t)
                out.append(Ring(at(t), side: across * size.x, front: simd_cross(across, along) * size.y))
            }
        }
        return out
    }
}

/// A drawing pinned to the surface of a solid: an eye, a pocket. It narrows as it turns away and is gone at the edge.
public struct Patch: Sendable {
    public var cutout: Int
    /// Where the middle is: the angle round the solid, and the row from 0 at the first ring to 1 at the last.
    public var phi: Float, row: Float
    /// Half of the size, in the same measures.
    public var wide: Float, tall: Float
    /// Under the shadow, like a pocket, or over it, like an eye.
    public var under: Bool

    public init(_ cutout: Int, phi: Float, row: Float, wide: Float, tall: Float, under: Bool = false) {
        self.cutout = cutout
        self.phi = phi
        self.row = row
        self.wide = wide
        self.tall = tall
        self.under = under
    }
}

/// A line drawn on the surface, as wide on the far side as in the middle: glasses, strands of hair.
public struct Stroke: Sendable {
    public var ink: Int
    public var width: Float
    /// Angle and row of every point.
    public var points: [V2]
    /// Height above the surface.
    public var lift: Float

    public init(_ ink: Int, width: Float, _ points: [V2], lift: Float = 0) {
        self.ink = ink
        self.width = width
        self.points = points
        self.lift = lift
    }
}

/// A shell covers only a part of its solid: hair on a head, a hood, an open coat.
public struct Cut: Sendable {
    public enum Half: Sendable { case near, far }
    /// The border once round the solid: angle, row, and how tightly it lies on what's below, 0 to 1. The angles rise from -180 degrees.
    /// The rows before it, towards the first ring, are covered.
    public let edge: [V3]
    /// Shells are drawn twice: the far half behind what they cover, the near half in front.
    public var half: Half
    /// The size of what's below, as a share of the shell's own.
    public var hug: Float

    public init(_ edge: [V3], half: Half, hug: Float = 1) {
        self.edge = edge
        self.half = half
        self.hug = hug
    }

    /// The row where the cover ends at this angle, and how tight it is there.
    public func end(_ phi: Float) -> (row: Float, tight: Float) {
        let n = edge.count, p = phi - 2 * .pi * ((phi - edge[0].x) / (2 * .pi)).rounded(.down)
        var low = 0, high = n
        while high - low > 1 {
            let mid = (low + high) / 2
            if edge[mid].x <= p { low = mid } else { high = mid }
        }
        let a = edge[low], b = high < n ? edge[high] : edge[0] + V3(2 * .pi, 0, 0), t = (p - a.x) / max(0.0001, b.x - a.x)
        return (a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t)
    }

    /// How much smaller the shell is at a row, because its border lies close there. `high` is the height of the whole solid.
    func squeeze(_ end: (row: Float, tight: Float), _ row: Float, _ high: Float) -> Float { 1 - (1 - hug) * end.tight * (1 - ramp((end.row - row) * high, 0, 14)) }
}

/// A lock or curl that sticks out of a shell.
public struct Tuft: Sendable {
    public var out: V3
    public var height: Float, spread: Float
    /// Runs on along the surface this way, so that it can be seen from more sides.
    public var along: V3, stretch: Float
    /// Like a petal, instead of pointed like a lock.
    public var isRound: Bool
    public init(_ out: V3, height: Float, spread: Float, along: V3 = .zero, stretch: Float = 1, isRound: Bool = false) {
        self.out = out
        self.height = height
        self.spread = spread
        self.along = along
        self.stretch = stretch
        self.isRound = isRound
    }

    /// How far it sticks out, from 0 in its middle to 1 at its edge.
    func high(_ away: Float) -> Float { height * (isRound ? (1 - away * away).squareRoot() : (1 - away) * (1 - away) * (1 + 1.6 * away)) }
}

/// A simple body that knows what it looks like from every side.
public struct Solid: Sendable {
    public enum Form: Sendable {
        /// Round all over: heads, hands, shoes. Any view is right, even straight from above.
        case egg
        /// Long: arms, tails, skirts. It may bend and taper.
        case tube
        /// Flat, with a drawing on it: a page, the side of a box. Two rings, the upper and the lower edge.
        case card
        /// Only a pen line along the rings: steam, a thread.
        case line
    }
    public struct Ink: Sendable {
        public var cutout: Int, width: Float, seed: Int
        public init(_ cutout: Int, width: Float, seed: Int) {
            self.cutout = cutout
            self.width = width
            self.seed = seed
        }
    }
    public struct Shade: Sendable {
        public var cutout: Int, depth: Float
        public init(_ cutout: Int, depth: Float) {
            self.cutout = cutout
            self.depth = depth
        }
    }

    public var id: Int
    public var form: Form
    /// From the top or the root to the bottom or the tip.
    public var rings: [Ring]
    /// How far the round ends of a tube reach beyond its first and last ring, in half widths. 0 cuts it off.
    public var ends = V2(1, 1)
    /// Painter's order: higher ones cover lower ones.
    public var order: Float
    public var fill: Int
    /// A drawing on the unrolled surface, once round and from end to end.
    public var wrap: Int?
    public var shade: Shade?
    public var ink: Ink?
    /// Solids this one grows out of, and how much: the line lifts where it goes into them.
    public var melts: [(id: Int, strength: Float)] = []
    /// The end of a tube that's inside something else, so there's no line round it.
    public var grows: End?
    public enum End: Sendable { case first, last }
    /// Something comes out of the first end, like a waist out of a skirt. Its far edge is hidden, and what its drawing leaves free can be seen through.
    public var open = false
    /// Shows the far half of its drawing, as one sees it through what its drawing leaves free.
    public var inside = false
    public var cut: Cut?
    public var tufts: [Tuft] = []
    public var patches: [Patch] = []
    public var strokes: [Stroke] = []
    /// Below 1 while it comes or goes, like a mug that's picked up. It's shown over the rest then, as one picture.
    public var fade: Float = 1

    public init(_ id: Int, _ form: Form, _ rings: [Ring], order: Float, fill: Int) {
        self.id = id
        self.form = form
        self.rings = rings
        self.order = order
        self.fill = fill
    }
}

extension Array where Element == Solid {
    /// Everything smaller, or bigger, as seen from one point.
    public func scaled(_ k: V3, about p: V3 = .zero) -> [Solid] {
        map { s in
            var s = s
            s.rings = s.rings.map { Ring(p + ($0.at - p) * k, side: $0.side * k, front: $0.front * k) }
            return s
        }
    }
    /// Flatter and wider, or taller and thinner, with the feet on the floor. `k` is how much taller.
    public func squashed(_ k: Float) -> [Solid] { abs(k) < 0.002 ? self : scaled(V3(1 - k * 0.5, 1 + k, 1 - k * 0.5)) }
}

/// The shape of something turned on a lathe, from top to bottom: half widths by height, with a smooth curve through them.
public struct Profile: Sendable {
    public struct Row: Sendable { public var y: Float, wide: Float, deep: Float, ahead: Float }
    public let rows: [Row]

    /// - Parameters:
    ///   - points: half width and height, top first. A half width of 0 closes the end.
    ///   - depth: depth as a share of the width.
    ///   - ahead: how far each height sits in front of the axis.
    ///   - straight: cut off at both ends like a ribbon, instead of round like a jumper.
    public init(_ points: [V2], rows n: Int = 12, depth: Float = 1, ahead: (Float) -> Float = { _ in 0 }, straight: Bool = false) {
        self.init(points, rows: n, depth: { _ in depth }, ahead: ahead, straight: straight)
    }

    /// The same with a depth that changes with the height.
    public init(_ points: [V2], rows n: Int, depth: (Float) -> Float, ahead: (Float) -> Float, straight: Bool = false) {
        let m = points.count
        // Past a closed end the curve goes on down the other side.
        func at(_ i: Int) -> V2 {
            if straight, i < 0 || i >= m { return i < 0 ? points[0] * 2 - points[1] : points[m - 1] * 2 - points[m - 2] }
            if i < 0 { let q = points[min(m - 1, points[0].x == 0 ? -i : -i - 1)]; return V2(-q.x, q.y) }
            if i >= m { let q = points[max(0, 2 * m - i - (points[m - 1].x == 0 ? 2 : 1))]; return V2(-q.x, q.y) }
            return points[i]
        }
        var fine: [V2] = [points[0]], along: [Float] = [0]
        for i in 0..<(m - 1) {
            for k in 1...12 {
                let p = curve(at(i - 1), at(i), at(i + 1), at(i + 2), Float(k) / 12)
                along.append(along.last! + simd_distance(p, fine.last!))
                fine.append(p)
            }
        }
        rows = (0..<n).map { i in
            let s = along.last! * Float(i) / Float(n - 1), k = min(fine.count - 2, max(0, along.lastIndex { $0 <= s } ?? 0))
            let p = mix(fine[k], fine[k + 1], (s - along[k]) / max(0.0001, along[k + 1] - along[k])), w = max(0, p.x)
            return Row(y: p.y, wide: w, deep: w * depth(p.y), ahead: ahead(p.y))
        }
    }

    public func rings(_ f: Frame, scale: Float = 1) -> [Ring] {
        rows.map { Ring(f(0, $0.y * scale, $0.ahead * scale), side: f.axes.columns.0 * ($0.wide * scale), front: f.axes.columns.2 * ($0.deep * scale)) }
    }

    /// The row, 0 to 1, at a height.
    public func row(_ y: Float) -> Float {
        guard let i = rows.indices.dropLast().first(where: { rows[$0 + 1].y <= y }) else { return 1 }
        return (Float(i) + min(1, max(0, (rows[i].y - y) / max(0.0001, rows[i].y - rows[i + 1].y)))) / Float(rows.count - 1)
    }
    public func wide(_ y: Float) -> Float {
        let r = row(y) * Float(rows.count - 1), i = min(rows.count - 2, Int(r))
        return rows[i].wide + (rows[i + 1].wide - rows[i].wide) * (r - Float(i))
    }
    /// Angle and row of a point given the way it looks from the front.
    public func spot(_ x: Float, _ y: Float) -> V2 { V2(asin(min(1, max(-1, x / max(0.01, wide(y))))), row(y)) }

    /// A patch that covers `x ± w`, `y ± h` as seen from the front.
    public func patch(_ cutout: Int, _ x: Float, _ y: Float, _ w: Float, _ h: Float, under: Bool = false) -> Patch {
        let a = spot(x - w, y).x, b = spot(x + w, y).x, top = row(y + h), low = row(y - h)
        return Patch(cutout, phi: (a + b) / 2, row: (top + low) / 2, wide: (b - a) / 2, tall: (low - top) / 2, under: under)
    }
}
