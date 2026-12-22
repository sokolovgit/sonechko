import Foundation
import simd

/// Turns solids into strips of drawn paper: a fill, what is drawn on it, a soft shadow at the lower right, and an ink line round it.
/// The shadow belongs to the light, so it stays where it is while the solid turns.
public struct Tracer: Sendable {
    /// A point on the outline, on its way round clockwise.
    struct Rim {
        var at: V2
        var z: Float = 0
        /// Where on the surface it is.
        var phi: Float = 0, row: Float = 0
        /// Keeps the wobble of the line in its place, 0 to 1 round the outline.
        var mark: Float = 0
        /// How much of a line there is here.
        var edge: Float = 1
        /// Added between two others to round the line.
        var between = false
    }
    /// An outline in two halves from one end of the solid to the other.
    struct Loop {
        var points: [Rim]
        var half: Int
        /// Where the marks of a finished line come round again.
        var long: Float = 0
        /// What a long solid consists of, to find the places where it lies on itself.
        fileprivate var beads: [Bead] = []
    }

    public private(set) var strips: Strips
    public var tiles: [Tile]
    /// How far we look down on the figure, in degrees.
    public var pitch: Float = 12
    /// Widths of all outlines, if somebody wants to measure them.
    public private(set) var pens: [Float]?
    public mutating func measurePens() { pens = [] }
    private var order: [Int] = []
    private var lengths: [Int: Float] = [:]

    public init(corner: V2, size: V2, tiles: [Tile] = []) {
        strips = Strips(corner: corner, size: size)
        self.tiles = tiles
    }

    public var view: simd_float3x3 { Frame.rotation(0, nod: pitch) }

    public mutating func trace(_ solids: [Solid]) {
        strips.clear()
        let view = view, posed = solids.map { s in s.rings.map { Ring(view * $0.at, side: view * $0.side, front: view * $0.front) } }
        // Two solids with one id are a mistake, but one that only hides a part.
        let place = Dictionary(solids.indices.map { (solids[$0].id, $0) }) { first, _ in
            assertionFailure("two solids share the id \(solids[first].id)")
            return first
        }
        var rooms: [Int: Volume] = [:]
        sort(solids)
        for id in order {
            guard let i = place[id], !posed[i].isEmpty else { continue }
            let around = solids[i].melts.compactMap { m -> (Volume, Float)? in
                guard m.strength > 0.01, let k = place[m.id] else { return nil }
                let room = rooms[k] ?? Volume(posed[k], ends: solids[k].form == .tube ? solids[k].ends : .zero)
                rooms[k] = room
                return (room, m.strength)
            }
            draw(solids[i], posed[i], melting: around)
        }
    }

    /// Solids at nearly the same depth keep the order they had, so they can't flicker.
    private mutating func sort(_ solids: [Solid]) {
        let depth = Dictionary(solids.map { ($0.id, $0.order) }) { first, _ in first }
        let known = Set(order)
        var fresh = Set<Int>()
        order = order.filter { depth[$0] != nil } + solids.filter { !known.contains($0.id) && fresh.insert($0.id).inserted }.sorted { $0.order < $1.order }.map(\.id)
        for i in order.indices.dropFirst() {
            var k = i
            while k > 0, depth[order[k - 1]]! > depth[order[k]]! + (known.contains(order[k]) ? 0.6 : 0) {
                order.swapAt(k - 1, k)
                k -= 1
            }
        }
    }

    // MARK: One solid

    private mutating func draw(_ s: Solid, _ rings: [Ring], melting around: [(Volume, Float)]) {
        if s.form == .card { return card(s, rings) }
        if s.form == .line { return line(s, rings) }
        var loops: [Loop]
        if s.form == .tube { loops = [tube(rings, ends: s.ends, open: s.open)] } else { loops = [egg(rings, s.tufts)] }
        if let cut = s.cut { loops = shells(hugged(loops[0], rings, cut), rings, cut) }
        loops = loops.enumerated().compactMap { trim($1, seed: s.ink?.seed ?? s.id, key: s.id * 4 + $0, around, root: s.grows) }
        let up = (rings[0].at - rings[rings.count - 1].at).xy
        if !s.open { for loop in loops { if s.cut == nil { fill(loop, up, tiles[s.fill]) } else { carve(loop, up, tiles[s.fill]) } } }
        if let wrap = s.wrap { unroll(s, rings, tiles[wrap]) }
        for p in s.patches where p.under { pin(p, s, rings) }
        if let shade = s.shade { for loop in loops { shadow(loop, tiles[shade.cutout], shade.depth, thin: s.cut != nil) } }
        for p in s.patches where !p.under { pin(p, s, rings) }
        // Like the shell itself, the lines on it end at its outline.
        let fence = s.cut == nil || s.strokes.isEmpty ? nil : Fence(loops)
        for line in s.strokes { stroke(line, s, rings, within: fence) }
        if let ink = s.ink { for loop in loops { outline(loop, ink) } }
    }

    private mutating func card(_ s: Solid, _ r: [Ring]) {
        let a = (r[0].at - r[0].side).xy, b = (r[0].at + r[0].side).xy, c = (r[1].at + r[1].side).xy, d = (r[1].at - r[1].side).xy
        // Turned away, we'd see the back of the paper.
        let facing = (b.x - a.x) * (d.y - a.y) - (b.y - a.y) * (d.x - a.x)
        guard facing < -0.5 else { return }
        let tile = tiles[s.fill]
        strips.begin()
        strips.row(a, tile.at(0.02, 0.02), b, tile.at(0.98, 0.02))
        strips.row(d, tile.at(0.02, 0.98), c, tile.at(0.98, 0.98))
        guard let ink = s.ink else { return }
        let z = r[0].at.z, corners = [a, b, c, d]
        var points: [Rim] = []
        for k in 0..<12 {
            let t = Float(k % 3) / 3, at: V2 = mix(corners[k / 3], corners[(k / 3 + 1) % 4], t)
            points.append(Rim(at: at, z: z, mark: Float(k) / 12))
        }
        if let loop = trim(Loop(points: points, half: 6), seed: ink.seed, key: s.id * 4, []) { outline(loop, ink) }
    }

    private mutating func line(_ s: Solid, _ r: [Ring]) {
        guard let ink = s.ink, ink.width > 0.2 else { return }
        strips.begin()
        for i in r.indices {
            let way = (r[min(r.count - 1, i + 1)].at - r[max(0, i - 1)].at).xy, l = simd_length(way), end = i == 0 || i == r.count - 1
            guard l > 0.001 else { continue }
            let out = V2(-way.y, way.x) / l * (ink.width * 0.5 * Ribbon.bleed * (end ? 0.4 : 1))
            strips.row(r[i].at.xy + out, tiles[ink.cutout].at(0, 0.5), r[i].at.xy - out, tiles[ink.cutout].at(1, 0.5))
        }
    }

    // MARK: Outlines

    /// The outline of a solid that's round all over: in every direction, the point that lies furthest out.
    private func egg(_ r: [Ring], _ tufts: [Tuft]) -> Loop {
        let n = r.count, axis = (r[0].at - r[n - 1].at).xy, up = simd_length(axis) > 0.5 ? simd_normalize(axis) : V2(0, 1)
        let right = V2(up.y, -up.x)
        let round = 2 * Float.pi
        // Small things need fewer corners to look round.
        let widest = r.reduce(Float(0)) { max($0, simd_length($1.side)) }
        let sides = max(8, min(48, 4 * (n - 1), Int(widest * .pi)))
        var angles = (0..<sides).map { (k: Int) -> Float in round * Float(k) / Float(sides) }
        let middle = (r[0].at + r[n - 1].at) / 2
        let locks = tufts.map { (out: view * $0.out, along: view * $0.along, tuft: $0) }
        for (out, _, lock) in locks where abs(out.z) < min(0.9, 0.4 * lock.stretch) {
            let a = atan2(simd_dot(out.xy, right), simd_dot(out.xy, up))
            for k in lock.isRound ? [-0.97, -0.72, -0.26, 0.26, 0.72] : lock.height < 4 ? [-0.8, -0.35, 0, 0.35, 0.8] : [-0.9, -0.5, -0.2, 0, 0.2, 0.5, 0.9] as [Float] {
                let b = a + k * lock.spread.radians
                angles.append(b < 0 ? b + round : b >= round ? b - round : b)
            }
        }
        if !tufts.isEmpty { angles.sort() }
        var points: [Rim] = []
        points.reserveCapacity(angles.count)
        let flat = r.map { (at: $0.at.xy, side: $0.side.xy, front: $0.front.xy) }
        func far(_ j: Int, _ d: V2) -> Float {
            let q = flat[j], a = simd_dot(q.side, d), b = simd_dot(q.front, d)
            return simd_dot(q.at, d) + (a * a + b * b).squareRoot()
        }
        func rim(_ ring: Ring, _ row: Float, _ d: V2, _ mark: Float) -> Rim {
            let x = simd_dot(ring.side.xy, d), y = simd_dot(ring.front.xy, d), h = max(0.0001, (x * x + y * y).squareRoot()), p = ring.at + (ring.side * x + ring.front * y) / h
            var rim = Rim(at: p.xy, z: p.z, phi: atan2(x, y), row: row / Float(max(1, n - 1)), mark: mark)
            guard !locks.isEmpty else { return rim }
            let out = simd_normalize(p - middle)
            rim.at += d * locks.reduce(Float(0)) { high, l in
                let off = out - l.out, run = simd_dot(off, l.along), away = simd_length(off - l.along * (run * (1 - 1 / l.tuft.stretch))).degrees / l.tuft.spread
                return away < 1 && simd_dot(out, l.out) > 0 ? max(high, l.tuft.high(away)) : high
            }
            return rim
        }
        var last = (best: 0, mark: Float(0))
        for a in angles {
            let d = up * cos(a) + right * sin(a), mark = a / round
            var best = 0, most = -Float.infinity
            for j in 0..<n { let f = far(j, d); if f > most { (best, most) = (j, f) } }
            // Where it has a waist, the line sinks in between the two places that stand out.
            let way = best > last.best ? 1 : -1
            for j in stride(from: last.best + way, to: best, by: way) where !points.isEmpty && most - far(j, d) > 0.4 {
                points.append(rim(r[j], Float(j), d, last.mark + (mark - last.mark) * Float(j - last.best) / Float(best - last.best)))
            }
            last = (best, mark)
            // Between two rings the true edge lies a little further out.
            var ring = r[best], row = Float(best)
            if best > 0, best < n - 1 {
                let l = far(best - 1, d), m = far(best, d), h = far(best + 1, d), bend = l - 2 * m + h
                let t = bend < -0.0001 ? min(0.5, max(-0.5, 0.5 * (l - h) / bend)) : 0
                func bow(_ p: V3, _ q: V3, _ s: V3) -> V3 {
                    let slope = (s - p) * (t / 2), swell = (p - q * 2 + s) * (t * t / 2)
                    return q + slope + swell
                }
                ring = Ring(bow(r[best - 1].at, r[best].at, r[best + 1].at), side: bow(r[best - 1].side, r[best].side, r[best + 1].side), front: bow(r[best - 1].front, r[best].front, r[best + 1].front))
                row += t
            }
            points.append(rim(ring, row, d, mark))
        }
        return Loop(points: points, half: points.lastIndex { $0.mark <= 0.5 } ?? points.count / 2)
    }

    /// The outline of something long: both sides, and a round or flat end at each tip.
    private func tube(_ r: [Ring], ends: V2, open: Bool) -> Loop {
        let n = r.count, steps = simd_length(r[0].side) < 3 ? 2 : 5
        var sides: ([Rim], [Rim]) = ([], [])
        sides.0.reserveCapacity(n)
        sides.1.reserveCapacity(n)
        let whole = (r[n - 1].at - r[0].at).xy, far = simd_length(whole)
        let general = far > 0.5 ? whole / far : V2(0, -1)
        var along = general, first = general
        func side(_ p: Ring, _ d: V2, _ mark: Float) -> Rim {
            let x = simd_dot(p.side.xy, d), y = simd_dot(p.front.xy, d), h = max(0.0001, (x * x + y * y).squareRoot()), q = p.at + (p.side * x + p.front * y) / h
            return Rim(at: q.xy, z: q.z, mark: mark)
        }
        for j in 0..<n {
            let way = (r[min(n - 1, j + 1)].at - r[max(0, j - 1)].at).xy, l = simd_length(way), before = along
            // Where it points at us it has no direction of its own, so it takes the one of the whole.
            let own = ramp(l / max(0.01, simd_length(r[j].side)), 0.12, 0.5), d = general * (1 - own) + (l > 0.001 ? way / l * own : .zero)
            if simd_length(d) > 0.1 { along = simd_normalize(d) }
            if j == 0 { first = along }
            let left = V2(-along.y, along.x), step = 0.3 / Float(max(1, n - 1)), k = 0.1 + step * Float(j)
            // In a sharp bend the outer side goes round the edge.
            let bend = j == 0 ? 0 : atan2(before.x * along.y - before.y * along.x, simd_dot(before, along))
            for t in abs(bend) > 0.9 ? [0.33, 0.67] as [Float] : [] {
                let a = bend * t, out = V2(-before.x * sin(a) - before.y * cos(a), before.x * cos(a) - before.y * sin(a)), mark = k - step * (1 - t)
                if bend < 0 { sides.0.append(side(r[j], out, mark)) } else { sides.1.append(side(r[j], -out, 1 - mark)) }
            }
            sides.0.append(side(r[j], left, k))
            sides.1.append(side(r[j], -left, 1 - k))
        }
        // The line turns back at an open end. Without its corners that doesn't look like a thorn.
        func blunt(_ side: [Rim]) -> [Rim] { Array(side.dropFirst(min(n - 2, side.firstIndex { simd_distance($0.at, side[0].at) > 0.9 } ?? 0))) }
        if open, n > 2 { sides = (blunt(sides.0), blunt(sides.1)) }
        let root = cap(r[0], n > 1 ? r[0].at - r[1].at : V3(0, 1, 0), ends.x, -first, steps, open: open), tip = cap(r[n - 1], n > 1 ? r[n - 1].at - r[n - 2].at : V3(0, -1, 0), ends.y, along, steps)
        // Clockwise: the tip of the root end, its left side, along, round the far end, and back on the right.
        var points: [Rim] = []
        points.reserveCapacity(2 * n + 4 * steps)
        for (i, p) in root.right.reversed().enumerated() { points.append(p.marked(0.1 * Float(i) / Float(steps))) }
        points += sides.0
        for (i, p) in tip.left.enumerated() { points.append(p.marked(0.4 + 0.1 * Float(i + 1) / Float(steps))) }
        let half = points.count - 1
        for (i, p) in tip.right.reversed().dropFirst().enumerated() { points.append(p.marked(0.5 + 0.1 * Float(i + 1) / Float(steps))) }
        points += sides.1.reversed()
        for (i, p) in root.left.dropLast().enumerated() { points.append(p.marked(0.9 + 0.1 * Float(i + 1) / Float(steps))) }
        // What's cut off at both ends is worn round a body. It never lies on itself.
        guard n > 2, !open, ends != .zero else { return Loop(points: points, half: half) }
        // No bead may stick out of the ends.
        let from = ends.x * simd_length(r[0].side), to = ends.y * simd_length(r[n - 1].side)
        let beads = r.indices.map { j in Bead(r, j, reach: min(simd_distance(r[j].at, r[0].at) + from, simd_distance(r[j].at, r[n - 1].at) + to)) }
        if folded(r) { return heap(r, beads) }
        for i in points.indices { for _ in 0..<2 { for b in beads { points[i].at = b.push(points[i].at) } } }
        return Loop(points: points, half: half, beads: beads)
    }

    /// Does it double back and cover itself, seen from here?
    private func folded(_ r: [Ring]) -> Bool {
        var path: [Float] = [0]
        for j in r.indices.dropFirst() { path.append(path[j - 1] + simd_distance(r[j].at, r[j - 1].at)) }
        for i in r.indices {
            let size = simd_length(r[i].side)
            for j in r.indices.dropFirst(i + 2) where path[j] - path[i] > size * 2.2 && simd_distance(r[i].at.xy, r[j].at.xy) < size * 1.2 { return true }
        }
        return false
    }

    /// The outline of something rolled up: a line pulled tight round all of its beads.
    private func heap(_ r: [Ring], _ beads: [Bead]) -> Loop {
        let count = 40
        let points = (0..<count).map { (k: Int) -> Rim in
            let mark = Float(k) / Float(count), a = mark * 2 * .pi, d = V2(sin(a), cos(a))
            let j = beads.indices.max { beads[$0].far(d) < beads[$1].far(d) }!
            return Rim(at: beads[j].edge(d), z: r[j].at.z, mark: mark)
        }
        return Loop(points: points, half: count / 2)
    }

    /// A quarter turn from each side of a ring to the tip beyond it. `left` and `right` as seen when looking towards the tip.
    private func cap(_ r: Ring, _ way: V3, _ reach: Float, _ along: V2, _ steps: Int, open: Bool = false) -> (left: [Rim], right: [Rim]) {
        let far = simd_length(way) > 0.001 ? simd_normalize(way) * (reach * (simd_length(r.side) + simd_length(r.front)) / 2) : .zero
        let m = Oval(r, far), left = V2(-along.y, along.x)
        func at(_ u: V2) -> Rim {
            let w = m.back * u, x = simd_dot(r.side.xy, w), y = simd_dot(r.front.xy, w), z = simd_dot(far.xy, w)
            return Rim(at: r.at.xy + m.root * u, z: r.at.z + r.side.z * x + r.front.z * y + far.z * z)
        }
        let a = simd_normalize(m.root * left)
        var b = V2(-a.y, a.x)
        if open ? at(b).z < r.at.z : simd_dot(m.root * b, along) < 0 { b = -b }
        let from: Float = open ? 0.3 : 0, rest = Float.pi / 2 - from
        let turn = (1...steps).map { (k: Int) -> Float in from + rest * Float(k) / Float(steps) }
        return (turn.map { at(a * cos($0) + b * sin($0)) }, turn.map { at(-a * cos($0) + b * sin($0)) })
    }

    /// A shell gets thinner towards a border that lies close, like a fringe on a forehead.
    private func hugged(_ whole: Loop, _ r: [Ring], _ cut: Cut) -> Loop {
        guard cut.hug < 1 else { return whole }
        let middle = ((r[0].at + r[r.count - 1].at) / 2).xy, high = simd_distance(r[0].at, r[r.count - 1].at)
        var out = whole
        for i in out.points.indices { out.points[i].at = middle + (out.points[i].at - middle) * cut.squeeze(cut.end(out.points[i].phi), out.points[i].row, high) }
        return out
    }

    /// The parts of an outline that a shell covers, closed by its border.
    private func shells(_ whole: Loop, _ r: [Ring], _ cut: Cut) -> [Loop] {
        let near = cut.half == .near
        // The covered side is on the right when walking this way, seen from us.
        let path = near ? cut.edge.reversed() : cut.edge, middle = (r[0].at + r[r.count - 1].at) / 2
        let n = path.count, last = Float(r.count - 1)
        var seen: [(at: V3, out: V3)] = []
        seen.reserveCapacity(n)
        for p in path {
            var q = Surface(r, p.y * last).point(p.x)
            q.at = middle + (q.at - middle) * (1 - (1 - cut.hug) * p.z)
            seen.append(q)
        }
        func shows(_ i: Int) -> Float { near ? seen[i % n].out.z : -seen[i % n].out.z }
        struct Run { var points: [Rim]; var enter: Float, leave: Float }
        let axis = (r[0].at - r[r.count - 1].at).xy, up = simd_length(axis) > 0.5 ? simd_normalize(axis) : V2(0, 1), right = V2(up.y, -up.x)
        let rim = whole.points
        /// Where the border meets the outline: near the point that looks the same way, and there the closest one.
        func crossing(_ i: Int) -> Float {
            let a = shows(i), b = shows(i + 1), t = a / (a - b), p = seen[i % n], q = seen[(i + 1) % n], o = p.out + (q.out - p.out) * t, at = (p.at + (q.at - p.at) * t).xy
            let turn = atan2(simd_dot(o.xy, right), simd_dot(o.xy, up)) / (2 * .pi)
            var best = (far: Float.infinity, mark: turn < 0 ? turn + 1 : turn)
            for k in rim.indices where abs(rim[k].mark - turn - (rim[k].mark - turn).rounded()) < 0.14 {
                let from = rim[k], to = rim[(k + 1) % rim.count], way = to.at - from.at, u = min(1, max(0, simd_dot(at - from.at, way) / max(0.0001, simd_length_squared(way))))
                let far = simd_distance_squared(at, from.at + way * u)
                if far < best.far { best = (far, (from.mark + ((to.mark > from.mark ? to.mark : 1) - from.mark) * u).truncatingRemainder(dividingBy: 1)) }
            }
            return best.mark
        }
        func onRim(_ mark: Float) -> Rim {
            let i = rim.lastIndex { $0.mark <= mark } ?? rim.count - 1, a = rim[i], b = rim[(i + 1) % rim.count]
            let t = (mark - a.mark) / max(0.0001, (b.mark > a.mark ? b.mark : 1) - a.mark)
            return Rim(at: a.at + (b.at - a.at) * t, z: a.z + (b.z - a.z) * t, phi: a.phi, row: a.row, mark: mark)
        }
        var runs: [Run] = []
        if let start = (0..<n).first(where: { shows($0) <= 0 && shows($0 + 1) > 0 }) {
            var i = start
            while i < start + n {
                guard shows(i) <= 0, shows(i + 1) > 0 else { i += 1; continue }
                var run = Run(points: [], enter: crossing(i), leave: 0)
                i += 1
                while shows(i) > 0 {
                    let p = path[i % n]
                    run.points.append(Rim(at: seen[i % n].at.xy, z: seen[i % n].at.z, phi: p.x, row: p.y, mark: 2 + Float(i % n) / Float(n)))
                    i += 1
                }
                run.leave = crossing(i - 1)
                runs.append(run)
            }
        } else if shows(0) > 0 {
            return []
        }
        if runs.isEmpty {
            let top = rim[rim.count / 4]
            return top.row <= cut.end(top.phi).row ? [whole] : []
        }
        var loops: [Loop] = [], left = Set(runs.indices)
        while let first = left.min() {
            var k = first, points: [Rim] = [], half: Int?
            repeat {
                left.remove(k)
                points.append(onRim(runs[k].enter))
                points += runs[k].points
                points.append(onRim(runs[k].leave))
                if half == nil { half = points.count - 1 }
                func ahead(_ mark: Float) -> Float { let d = mark - runs[k].leave; return d < 0 ? d + 1 : d }
                let next = runs.indices.filter { $0 == first || left.contains($0) }.min { ahead(runs[$0].enter) < ahead(runs[$1].enter) }!
                let stop = ahead(runs[next].enter)
                points += rim.filter { ahead($0.mark) > 0.004 && ahead($0.mark) < stop - 0.004 }.sorted { ahead($0.mark) < ahead($1.mark) }
                k = next
            } while k != first
            // Slivers at the very edge would only be a blot.
            var area: Float = 0, round: Float = 0
            for i in points.indices {
                let a = points[i].at, b = points[(i + 1) % points.count].at
                area += a.x * b.y - a.y * b.x
                round += simd_distance(a, b)
            }
            guard points.count > 3, abs(area) > round * 1.7 else { continue }
            // Where the border runs into the outline it may go a little too far and come back. That would be a thorn.
            var middle = half ?? points.count / 2
            func turn(_ i: Int) -> Float {
                let a = points[(i + points.count - 1) % points.count].at, b = points[i % points.count].at, c = points[(i + 1) % points.count].at
                return simd_dot(b - a, c - b) / max(0.0001, simd_distance(a, b) * simd_distance(b, c))
            }
            var turns = points.indices.map(turn)
            // The sharpest first, so that left and right stay alike.
            while points.count > 4, let i = turns.indices.min(by: { turns[$0] < turns[$1] }), turns[i] < -0.7 {
                points.remove(at: i)
                turns.remove(at: i)
                if i < middle { middle -= 1 }
                for k in [i, i + points.count - 1] { turns[k % points.count] = turn(k % points.count) }
            }
            loops.append(Loop(points: points, half: middle))
        }
        return loops
    }

    // MARK: Paper

    /// Paints a shape with any outline in level slices, one for every corner. Hair has a face in the middle, spikes and sometimes a waist,
    /// and going from side to side like `fill` would paint beyond the line.
    private mutating func slices(_ loop: Loop, _ axis: V2, _ tile: Tile) {
        let up = simd_length(axis) > 0.5 ? simd_normalize(axis) : V2(0, 1), right = V2(up.y, -up.x)
        var p = loop.points.map { V2(simd_dot($0.at, right), simd_dot($0.at, up)) }, levels: [Float] = [], level = [Int](repeating: 0, count: p.count)
        for (_, i) in p.enumerated().map({ (-$1.y, $0) }).sorted(by: <) {
            // Corners at nearly the same height share a level.
            if let last = levels.last, last - p[i].y < 0.9 { p[i].y = last } else { levels.append(p[i].y) }
            level[i] = levels.count - 1
        }
        // Where the edges cross each slice, from left to right
        var cuts = [[(top: Float, bottom: Float, way: Int)]](repeating: [], count: levels.count - 1)
        for i in p.indices {
            let next = (i + 1) % p.count, (a, b) = level[i] < level[next] ? (i, next) : (next, i)
            guard level[a] < level[b] else { continue }
            let slope = (p[b].x - p[a].x) / (p[b].y - p[a].y)
            for k in level[a]..<level[b] {
                let cut = (top: p[a].x + (levels[k] - p[a].y) * slope, bottom: p[a].x + (levels[k + 1] - p[a].y) * slope, way: a == i ? 1 : -1)
                cuts[k].insert(cut, at: cuts[k].firstIndex { $0.top + $0.bottom > cut.top + cut.bottom } ?? cuts[k].count)
            }
        }
        let start = p.reduce(Float.infinity) { min($0, $1.x) }, wide = p.reduce(-Float.infinity) { max($0, $1.x) } - start
        func row(_ l: Float, _ r: Float, _ y: Float) {
            let t = 0.06 + 0.88 * (levels[0] - y) / max(1, levels[0] - levels.last!)
            strips.row(right * l + up * y, tile.at(0.06 + 0.88 * (l - start) / max(1, wide), t), right * r + up * y, tile.at(0.06 + 0.88 * (r - start) / max(1, wide), t))
        }
        // Inside is wherever the line goes round, even twice, as it does in the bend of an elbow.
        let parts = cuts.map { cut -> [(l: Int, r: Int)] in
            var out: [(Int, Int)] = [], round = 0, start = 0
            for (i, c) in cut.enumerated() {
                if round == 0 { start = i }
                round += c.way
                if round == 0 { out.append((start, i)) }
            }
            return out
        }
        for j in 0..<(parts.map(\.count).max() ?? 0) {
            var last: (l: Float, r: Float)?
            for (k, part) in parts.enumerated() {
                guard part.count > j else { last = nil; continue }
                let l = cuts[k][part[j].l], r = cuts[k][part[j].r]
                if last.map({ abs($0.l - l.top) + abs($0.r - r.top) > 0.01 }) ?? true {
                    // Where one slice becomes two or two become one, they overlap a little, or pinholes would twinkle between them.
                    strips.begin()
                    row(l.top, r.top, levels[k] + (k == 0 ? 0 : 0.4))
                }
                row(l.bottom, r.bottom, levels[k + 1])
                last = (l.bottom, r.bottom)
            }
        }
    }

    /// Fills an outline with a ladder between its two halves, always taking the shorter next rung. That takes the fewest quads.
    private mutating func fill(_ loop: Loop, _ axis: V2, _ tile: Tile) {
        let p = loop.points, n = p.count, na = loop.half, nb = n - loop.half, before = strips.source.count
        func left(_ i: Int) -> V2 { p[min(na, i)].at }
        func right(_ i: Int) -> V2 { p[(n - min(nb, i)) % n].at }
        var a = 0, b = 0, l = left(0), r = right(0), painted: Float = 0, held: Float = 0
        strips.begin()
        while true {
            let t = 0.06 + 0.88 * (Float(a) / Float(max(1, na)) + Float(b) / Float(max(1, nb))) / 2
            strips.row(l, tile.at(0.06, t), r, tile.at(0.94, t))
            if a >= na, b >= nb { break }
            let nextL = left(a + 1), nextR = right(b + 1), one = simd_distance_squared(nextL, r), two = simd_distance_squared(l, nextR), together = simd_distance_squared(nextL, nextR) <= max(one, two) * 1.3
            let goesL = b >= nb || a < na && (together || one <= two), goesR = a >= na || b < nb && (together || one > two)
            let toL = goesL ? nextL : l, toR = goesR ? nextR : r, first = simd_cross(r - l, toL - l).z, second = simd_cross(toR - r, toL - r).z
            painted += abs(first) + abs(second)
            held += first + second
            (l, r) = (toL, toR)
            if goesL { a += 1 }
            if goesR { b += 1 }
        }
        // It covers more than its outline holds? Then it's bent so sharply that some paint went over the line.
        if painted - abs(held) > 8 {
            strips.back(to: before)
            slices(loop, axis, tile)
            // In such a bend the line runs backwards for a bit, and that would leave a hole.
            for bead in loop.beads {
                let rim = (0..<8).map { bead.edge(V2(sin((Float($0) + 0.5) * .pi / 4), cos((Float($0) + 0.5) * .pi / 4))) }
                strips.begin()
                for k in 0..<4 { strips.row(rim[7 - k], tile.at(0.3, 0.3 + 0.1 * Float(k)), rim[k], tile.at(0.7, 0.3 + 0.1 * Float(k))) }
            }
        }
    }

    /// A shell has locks and fringes, and no ladder fits those. So its corners are cut off one by one, as long as nothing else lies in them.
    /// It always goes on from the last cut, and so it's still a ladder most of the way. An outline that crosses itself is painted in slices.
    private mutating func carve(_ loop: Loop, _ axis: V2, _ tile: Tile) {
        let p = loop.points.map(\.at), n = p.count, low = p.reduce(p[0], simd_min), size = simd_max(p.reduce(p[0], simd_max) - low, V2(1, 1)), start = strips.source.count
        var before = p.indices.map { ($0 + n - 1) % n }, after = p.indices.map { ($0 + 1) % n }, gone = [Bool](repeating: false, count: n), left = n
        /// On which side of the way from `a` to `b` this point is. Inside is on the right.
        func side(_ a: Int, _ b: Int, _ c: Int) -> Float { (p[b].x - p[a].x) * (p[c].y - p[a].y) - (p[b].y - p[a].y) * (p[c].x - p[a].x) }
        // Only corners that point inwards can lie in another one.
        let hollow = p.indices.filter { side(before[$0], $0, after[$0]) > 0 }
        func isFree(_ i: Int) -> Bool {
            let a = before[i], c = after[i]
            return side(a, i, c) <= 0 && !hollow.contains { !gone[$0] && $0 != a && $0 != i && $0 != c && side(a, i, $0) <= 0 && side(i, c, $0) <= 0 && side(c, a, $0) <= 0 }
        }
        func cut(_ i: Int) {
            (after[before[i]], before[after[i]], gone[i]) = (after[i], before[i], true)
            left -= 1
        }
        func spot(_ i: Int) -> V2 { let q = (p[i] - low) / size; return tile.at(0.06 + 0.88 * q.x, 0.94 - 0.88 * q.y) }
        func draw(_ r: (Int, Int)) { strips.row(p[r.0], spot(r.0), p[r.1], spot(r.1)) }
        // The last cut, the one before it, and on which side the last one went on if it isn't drawn yet.
        var now = (0, 0), old = (0, 0), waits: Bool?
        while left > 2 {
            let goesLeft = left < n && isFree(now.0), goesRight = left < n && isFree(now.1)
            guard goesLeft || goesRight else {
                if waits != nil { draw(now) }
                // No corner can be cut off without paint beyond the line.
                guard let i = p.indices.first(where: { !gone[$0] && isFree($0) }) else {
                    strips.back(to: start)
                    return slices(loop, axis, tile)
                }
                strips.begin()
                draw((i, i))
                now = (before[i], after[i])
                cut(i)
                draw(now)
                (old, waits) = (now, nil)
                continue
            }
            let one = (before[now.0], now.1), two = (now.0, after[now.1])
            let isLeft = goesLeft && (!goesRight || simd_distance_squared(p[one.0], p[one.1]) <= simd_distance_squared(p[two.0], p[two.1])), next = isLeft ? one : two
            cut(isLeft ? now.0 : now.1)
            if let last = waits {
                // One step on each side make a single piece, unless it's bent inwards.
                let isWhole = last != isLeft && side(next.0, old.0, old.1) <= 0 && side(old.0, old.1, next.1) <= 0 && side(old.1, next.1, next.0) <= 0 && side(next.1, next.0, old.0) <= 0
                old = isWhole ? next : now
                draw(old)
                waits = isWhole ? nil : isLeft
            } else { waits = isLeft }
            now = next
        }
        if waits != nil { draw(now) }
    }

    /// A crescent of shade along the edges that look to the lower right. Shells can be thinner than it is deep.
    private mutating func shadow(_ loop: Loop, _ tile: Tile, _ depth: Float, thin: Bool) {
        let p = loop.points, n = p.count, way = V2(depth, -depth * 1.15), long = simd_length(way)
        strips.begin()
        var open = false
        for i in stride(from: 0, through: n, by: n > 22 ? 2 : 1) {
            let here = p[i % n].at, along = p[(i + 1) % n].at - p[(i + n - 1) % n].at, l = simd_length(along)
            let out = l > 0.001 ? V2(-along.y, along.x) / l : V2(0, 1)
            var deep = max(0, simd_dot(out, way) - long * 0.12) * p[i % n].edge
            if thin, deep > 0 { deep = through(p, i % n, -out, deep) }
            // At a little step back in the line it could fall outwards.
            if deep > 0, !loop.beads.isEmpty, !loop.beads.contains(where: { $0.depth(here - out * deep) > 0 }) { deep = 0 }
            if deep > 0 || open { strips.row(here, tile.at(1, 0.5), here - out * deep, tile.at(0, 0.5)) } else { strips.begin() }
            open = deep > 0
        }
    }

    /// How far it is from a point on the edge to the other side, if that's less than `most`. From a sharp tip this way may lead outside, and then it's nothing.
    private func through(_ p: [Rim], _ i: Int, _ way: V2, _ most: Float) -> Float {
        var best = Float.infinity
        for k in p.indices where k != i && (k + 1) % p.count != i {
            let a = p[k].at - p[i].at, b = p[(k + 1) % p.count].at - p[i].at, ca = way.x * a.y - way.y * a.x, cb = way.x * b.y - way.y * b.x
            guard (ca <= 0) != (cb <= 0) else { continue }
            let hit = simd_dot(a + (b - a) * (ca / (ca - cb)), way)
            if hit > 0.05 { best = min(best, hit) }
        }
        return best < .infinity ? min(best, most) : 0
    }

    /// Lays the unrolled drawing round the side of the solid that we see.
    private mutating func unroll(_ s: Solid, _ rings: [Ring], _ tile: Tile) {
        let size = simd_length(rings[rings.count / 2].side), small = size < 8, tip = small ? 2 : 3
        var all = rings, from: Float = 0, to: Float = 1
        if s.form == .tube {
            // The round ends take an eighth of the drawing each.
            func tips(_ r: Ring, _ way: V3, _ reach: Float) -> [Ring] {
                let far = way * (reach * (simd_length(r.side) + simd_length(r.front)) / 2 / max(0.001, simd_length(way)))
                return (small ? [Float(1), 0.7] : [Float(1), 0.85, 0.5]).map { let k = max(0.02, (1 - $0 * $0).squareRoot()); return Ring(r.at + far * $0, side: r.side * k, front: r.front * k) }
            }
            let n = rings.count
            if s.ends.x > 0 { all = tips(rings[0], rings[0].at - rings[1].at, s.ends.x) + all; from = 0.125 }
            if s.ends.y > 0 { all += tips(rings[n - 1], rings[n - 1].at - rings[n - 2].at, s.ends.y).reversed(); to = 0.875 }
        }
        let lead = s.form == .tube && s.ends.x > 0 ? tip : 0, n = all.count
        let rows: [Float] = (0..<n).map { i in
            if i < lead { return from * Float(i) / Float(lead) }
            let k = Float(i - lead) / Float(max(1, rings.count - 1))
            return k <= 1 ? from + (to - from) * k : to + (1 - to) * Float(i - lead - rings.count + 1) / Float(tip)
        }
        // Where an open end is nearly flat, like a collar, its far side could be seen too. But that lies outside the outline.
        let spans = all.indices.map { i in let a = Surface(all, Float(i)).seen; return (phi: a.phi + (s.inside ? .pi : 0), half: s.open ? min(a.half, (3 * .pi - a.half) / 4) : a.half) }
        let wide = s.form == .egg ? small || size < 12 ? 6 : 10 : size < 3 ? 1 : small ? 4 : 8
        let turn = 2 * Float.pi
        func u(_ phi: Float) -> Float { (0.5 + tile.spare + phi / turn) / (1 + 2 * tile.spare) }
        let middle = (rings[0].at + rings[rings.count - 1].at) / 2, high = simd_distance(rings[0].at, rings[rings.count - 1].at)
        func spot(_ j: Int, _ phi: Float) -> (V2, Float) {
            guard let cut = s.cut else { return (all[j].point(phi).xy, rows[j]) }
            let end = cut.end(phi), row = min(end.row, rows[j]), at = row < rows[j] ? Surface(all, row * Float(n - 1)).point(phi).at : all[j].point(phi)
            return ((middle + (at - middle) * cut.squeeze(end, row, high)).xy, row)
        }
        /// One slice of a shell, cut wherever its border has a corner.
        func shelled(_ cut: Cut, _ j: Int, _ one: (phi: Float, half: Float), _ two: (phi: Float, half: Float)) {
            let low = min(one.phi - one.half, two.phi - two.half), high = max(one.phi + one.half, two.phi + two.half)
            var angles = (0...8).map { low + (high - low) * Float($0) / 8 }
            for (k, p) in cut.edge.enumerated() {
                // Its corners, and the places where it crosses the ends of the slice.
                let q = k + 1 < cut.edge.count ? cut.edge[k + 1] : cut.edge[0] + V3(turn, 0, 0), from = rows[j], to = rows[j + 1]
                var found = p.y > from && p.y < to ? [p.x] : []
                for row in [from, to] where (p.y - row) * (q.y - row) < 0 { found.append(p.x + (q.x - p.x) * (row - p.y) / (q.y - p.y)) }
                for a in found { for k in -1...1 { let b = a + turn * Float(k); if b > low, b < high { angles.append(b) } } }
            }
            angles.sort()
            let covers = angles.map { cut.end($0).row > rows[j] + 0.0001 }
            var last = turn * (angles[0] / turn).rounded()
            strips.begin()
            for (i, a) in angles.enumerated() {
                guard covers[i] || covers[max(0, i - 1)] || covers[min(angles.count - 1, i + 1)] else { strips.begin(); continue }
                if i > 0, !covers[i], !covers[i - 1] { strips.begin() }
                let p = spot(j, min(one.phi + one.half, max(one.phi - one.half, a)))
                var q = spot(j + 1, min(two.phi + two.half, max(two.phi - two.half, a)))
                // The slices overlap a little, or one could see through between them.
                q = (q.0 + (q.0 - p.0) * 0.05, q.1 + (q.1 - p.1) * 0.05)
                strips.row(p.0, tile.at(u(a - last), p.1), q.0, tile.at(u(a - last), q.1))
                let next = turn * (a / turn).rounded()
                guard next != last else { continue }
                // Past half a turn the drawing starts again.
                last = next
                strips.begin()
                strips.row(p.0, tile.at(u(a - last), p.1), q.0, tile.at(u(a - last), q.1))
            }
        }
        // Slice by slice, the nearest one last, so that it covers itself rightly when it bends or points at us.
        let slices = (0..<(n - 1)).filter { spans[$0].half > 0.001 || spans[$0 + 1].half > 0.001 }.sorted { all[$0].at.z + all[$0 + 1].at.z < all[$1].at.z + all[$1 + 1].at.z }
        for j in slices {
            let one = spans[j], two = (phi: spans[j + 1].phi + turn * ((spans[j].phi - spans[j + 1].phi) / turn).rounded(), half: spans[j + 1].half)
            if let cut = s.cut { shelled(cut, j, one, two); continue }
            func shift(_ x: Float) -> Float { turn * (((one.phi + two.phi) / 2 + (one.half + two.half) / 2 * x) / turn).rounded() }
            var last = shift(-1)
            strips.begin()
            for c in 0...wide {
                let x = 2 * Float(c) / Float(wide) - 1, a = one.phi + one.half * x * 0.985, b = two.phi + two.half * x * 0.985, p = spot(j, a), q = spot(j + 1, b)
                strips.row(p.0, tile.at(u(a - last), p.1), q.0, tile.at(u(b - last), q.1))
                let next = shift(x)
                if next != last, c < wide {
                    // Past half a turn the drawing starts again.
                    last = next
                    strips.begin()
                    strips.row(p.0, tile.at(u(a - last), p.1), q.0, tile.at(u(b - last), q.1))
                }
            }
        }
    }

    private mutating func pin(_ p: Patch, _ s: Solid, _ rings: [Ring]) {
        // A negative width mirrors the drawing.
        let tile = tiles[p.cutout], last = Float(rings.count - 1), half = abs(p.wide), side: Float = p.wide < 0 ? -1 : 1, small = simd_length(rings[rings.count / 2].side) < 9
        let wide = half > 1 && !small ? 8 : half > 0.3 ? 4 : 2, tall = p.tall > 0.12 && !small ? 4 : 2
        let rows = (0...tall).map { i -> (Surface, Float, Float) in
            let t = Float(i) / Float(tall), r = Surface(rings, min(last, max(0, (p.row + p.tall * (2 * t - 1)) * last)))
            return (r, t, r.seen.phi)
        }
        let turn = 2 * Float.pi * ((rows[tall / 2].2 - p.phi) / (2 * .pi)).rounded(), phi = p.phi + turn
        for c in 0..<wide {
            let x0 = 2 * Float(c) / Float(wide) - 1, x1 = 2 * Float(c + 1) / Float(wide) - 1
            strips.begin()
            for (r, t, _) in rows {
                let seen = r.seen, low = seen.phi - seen.half, high = seen.phi + seen.half
                let a = min(high, max(low, phi + half * x0)), b = min(high, max(low, phi + half * x1))
                guard b - a > 0.0001 else { strips.begin(); continue }
                let sa = (side * (a - phi) / half + 1) / 2, sb = (side * (b - phi) / half + 1) / 2
                strips.row(r.point(a).at.xy, tile.at(sa, t), r.point(b).at.xy, tile.at(sb, t))
            }
        }
    }

    // MARK: Ink

    private mutating func stroke(_ line: Stroke, _ s: Solid, _ rings: [Ring], within fence: Fence?) {
        let last = Float(rings.count - 1), n = line.points.count, middle = (rings[0].at + rings[rings.count - 1].at) / 2, high = simd_distance(rings[0].at, rings[rings.count - 1].at)
        let pts = line.points.map { p -> (V2, Float) in
            var q = Surface(rings, p.y * last).point(p.x)
            if let cut = s.cut { q.at = middle + (q.at - middle) * cut.squeeze(cut.end(p.x), p.y, high) }
            return ((q.at + q.out * line.lift).xy, ramp(q.out.z, 0.08, 0.36))
        }
        // How far inside the outline each point lies. Hugging what's under it squeezes a shell's outline more than a line just inside it,
        // where the border is further away, and a line may also run on past the border.
        let room = fence.map { f in pts.map { f.depth($0.0) } }, tile = tiles[line.ink]
        strips.begin()
        for i in 0..<n {
            if let fence, let room, i > 0, (room[i] > 0) != (room[i - 1] > 0) {
                // It comes in or goes out to a point right on the outline.
                let (inside, outside) = room[i] > 0 ? (pts[i].0, pts[i - 1].0) : (pts[i - 1].0, pts[i].0), way = pts[i].0 - pts[i - 1].0, l = simd_length(way)
                let at = mix(inside, outside, fence.crossing(inside, outside)), out = l > 0.001 ? V2(-way.y, way.x) / l * 0.01 : .zero
                if room[i] > 0 { strips.begin() }
                strips.row(at + out, tile.at(0, 0.5), at - out, tile.at(1, 0.5))
                if room[i] <= 0 { strips.begin() }
            }
            let along = pts[min(n - 1, i + 1)].0 - pts[max(0, i - 1)].0, l = simd_length(along)
            let w = min(room?[i] ?? .infinity, line.width * 0.5 * Ribbon.bleed * pts[i].1 * (0.9 + 0.2 * Wobble.at(Float(i) * 0.7, s.id)))
            guard l > 0.001, w > 0.05 else { strips.begin(); continue }
            let out = V2(-along.y, along.x) / l * w
            strips.row(pts[i].0 + out, tile.at(0, 0.5), pts[i].0 - out, tile.at(1, 0.5))
        }
    }

    /// One pen line round the outline. It swells and thins a little, always at the same places, and runs past its own start.
    private mutating func outline(_ loop: Loop, _ ink: Solid.Ink) {
        let pts = loop.points, m = pts.count
        // The pen starts somewhere else on every solid, and always at the same place on the line, however many points it has.
        let way = pts.reduce(0) { max($0, $1.mark) } * (Float(ink.seed) * 0.618).truncatingRemainder(dividingBy: 1)
        let start = pts.firstIndex { $0.mark >= way } ?? 0, over = min(4, m / 4)
        func step(_ i: Int) -> Float { simd_distance(pts[(i + m) % m].at, pts[(i + m - 1) % m].at) }
        let total = (1...(m + over)).reduce(Float(0)) { $0 + step(start + $1) }, taper = min(total * 0.2, ink.width * 3.2)
        let tile = tiles[ink.cutout]
        strips.begin()
        var run: Float = 0
        for i in 0...(m + over) {
            let k = (start + i) % m, q = pts[k]
            if i > 0 { run += step(k) }
            let before = simd_normalize(q.at - pts[(k + m - 1) % m].at), after = simd_normalize(pts[(k + 1) % m].at - q.at)
            var way = before + after
            way = simd_length(way) > 0.2 ? simd_normalize(way) : before
            let out = V2(-way.y, way.x), miter = min(1.35, 1 / max(0.5, simd_dot(way, before)))
            let edge = min(1, min(run, max(0, total - run)) / max(0.01, taper))
            let w = ink.width * 0.5 * (0.95 + 0.36 * uneven(q.mark, loop.long) { Wobble.at($0 / 11, ink.seed + 5) }) * (0.3 + 0.7 * edge) * q.edge
            guard w > 0.17 else { strips.begin(); continue }
            pens?.append(w * 2)
            let h = out * (w * miter * Ribbon.bleed)
            strips.row(q.at + h, tile.at(0, 0.5), q.at - h, tile.at(1, 0.5))
        }
    }

    /// Makes an outline ready for the scissors and the pen: no steps back, no long straight bits, and a little uneven.
    /// From here on `mark` is a length along the line, so the unevenness stays in its place while the solid moves.
    private mutating func trim(_ loop: Loop, seed: Int, key: Int, _ around: [(Volume, Float)], root: Solid.End? = nil) -> Loop? {
        let raw = loop.points, n = raw.count
        guard n > 4 else { return nil }
        // Where a side meets a round end the points may step back a little, or go out and come straight back. A pen wouldn't.
        // The first point and the middle one always stay, so a point right on top of one of them would only be a notch.
        let good = (0..<n).filter { i in
            let a = raw[(i + n - 1) % n].at, b = raw[i].at, c = raw[(i + 1) % n].at, ab = simd_distance(a, b), bc = simd_distance(b, c), way = simd_dot(b - a, c - b) / max(0.001, ab * bc)
            let next = (i + 1) % n, doubles = bc < 0.01 && (next == 0 || next == loop.half)
            return i == 0 || i == loop.half || (ab > 0.2 && !doubles && (way > -0.2 || way > -0.9 && min(ab, bc) > 2.5))
        }
        let m = good.count
        guard m > 4 else { return nil }
        var length = lengths[key] ?? 0
        if length == 0 {
            length = (0..<m).reduce(0) { $0 + simd_distance(raw[good[$1]].at, raw[good[($1 + 1) % m]].at) }
            lengths[key] = length
        }
        var out: [Rim] = [], half = 0
        out.reserveCapacity(m * 2 + 24)
        for i in 0..<m {
            let a = raw[good[i]], b = raw[good[(i + 1) % m]], gap = simd_distance(a.at, b.at)
            if good[i] == loop.half { half = out.count }
            out.append(a)
            let cuts = min(5, Int(gap / 4.2) + 1)
            guard cuts > 1 else { continue }
            let before = raw[good[(i + m - 1) % m]].at, after = raw[good[(i + 2) % m]].at, way = b.at - a.at
            // A sharp corner stays sharp.
            let soft = simd_dot(way, a.at - before) > 0 && simd_dot(after - b.at, way) > 0 && simd_distance(a.at, before) > gap * 0.2 && simd_distance(after, b.at) > gap * 0.2
            for k in 1..<cuts {
                let t = Float(k) / Float(cuts), next = b.mark - a.mark
                out.append(Rim(at: soft ? curve(before, a.at, b.at, after, t) : a.at + way * t, z: a.z + (b.z - a.z) * t, mark: a.mark + (abs(next) < 0.5 ? next : next + 1) * t, between: true))
            }
        }
        let count = out.count, still = out
        for i in 0..<count {
            let way = still[(i + 1) % count].at - still[(i + count - 1) % count].at, l = simd_length(way), s = still[i].mark * length
            out[i].mark = s
            let m = still[i].mark
            if root == .first && (m < 0.1 || m > 0.9) || root == .last && m > 0.4 && m < 0.6 { out[i].edge = 0 }
            // Where it lies on what it grows out of there's no edge to draw. Where it stands off, or reaches the outline below, there is.
            for (body, strength) in around {
                if let skin = body.surface(out[i].at) { out[i].edge *= 1 - strength * (1 - max(ramp(out[i].z - skin.front, 0, 3.5), 1 - ramp(skin.depth, 1, 3.5))) }
            }
            if let bead = loop.beads.first(where: { $0.depth(out[i].at) > 0.9 }) {
                // Between two points on the edge the line may cut a corner, and goes back out. Anywhere else it really runs inside.
                let at = bead.push(out[i].at)
                if out[i].between, simd_distance(at, out[i].at) < 2.5, !loop.beads.contains(where: { $0.depth(at) > 0.9 }) { out[i].at = at } else { out[i].edge = 0 }
            }
            if l > 0.001 { out[i].at += V2(-way.y, way.x) / l * (uneven(s, length) { Wobble.at($0 / 15, seed) + 0.28 * Wobble.at($0 / 4.2, seed + 9) } * 0.5) }
        }
        return Loop(points: out, half: half, long: length, beads: loop.beads)
    }

    /// How far a line wanders at `s`. Where it closes it comes back to what it began with, or a bald head would have a notch at the top.
    private func uneven(_ s: Float, _ long: Float, _ wobble: (Float) -> Float) -> Float {
        let back = s < long ? ramp(s, long * 0.85, long) : 0
        return back > 0 ? mix(wobble(s), wobble(s - long), back) : wobble(s)
    }
}

/// Lines get a soft border in their drawing, so their ribbon is cut a little wider than the line.
public enum Ribbon { public static let bleed: Float = 1.23 }

// MARK: Geometry

/// The surface at one row of a solid.
private struct Surface {
    let ring: Ring
    /// The part of the angle that faces us: `phi` in the middle, `half` to each side.
    let seen: (phi: Float, half: Float)
    private let s: V3, f: V3, t: V3

    init(_ r: [Ring], _ row: Float) {
        let n = r.count, i = min(max(0, n - 2), max(0, Int(row))), k = row - Float(i)
        if n == 1 || k < 0.001 { ring = r[min(n - 1, i)] } else if k > 0.999 { ring = r[i + 1] } else { ring = .between(r[max(0, i - 1)], r[i], r[i + 1], r[min(n - 1, i + 2)], k) }
        let lo = r[max(0, k < 0.5 ? i - 1 : i)], hi = r[min(n - 1, k < 0.5 ? i + 1 : i + 2)], way = hi.at - lo.at, long = simd_length(way), flat = simd_cross(ring.side, ring.front), area = simd_length(flat)
        if long > 0.0001 {
            // Rings don't have to stand square on the way: on a lap they slide forward. How fast it gets wider tilts the surface, too.
            let turn: Float = simd_dot(flat, way) < 0 ? -1 : 1, grows = (simd_length(lo.side) * simd_length(lo.front) - simd_length(hi.side) * simd_length(hi.front)) / (2 * long)
            s = simd_cross(ring.front, way) * (turn / long)
            f = simd_cross(way, ring.side) * (turn / long)
            t = (area > 0.0001 ? flat * (turn / area) : way / long) * grows
        } else {
            (s, f, t) = (ring.side, ring.front, .zero)
        }
        let x = s.z, y = f.z, r = (x * x + y * y).squareRoot()
        let c = r > 0.00001 ? t.z / r : t.z > 0 ? 2 : -2
        seen = (atan2(x, y), acos(min(1, max(-1, -c))))
    }

    func point(_ phi: Float) -> (at: V3, out: V3) {
        let x = sin(phi), y = cos(phi), out = s * x + f * y + t
        return (ring.at + ring.side * x + ring.front * y, out / max(0.00001, simd_length(out)))
    }
}

/// The outline of a squashed ball: a circle, stretched.
private struct Oval {
    var root: simd_float2x2, back: simd_float2x2
    init(_ r: Ring, _ far: V3) {
        let s = r.side.xy, f = r.front.xy, e = far.xy
        let xx = s.x * s.x + f.x * f.x + e.x * e.x + 0.0025, yy = s.y * s.y + f.y * f.y + e.y * e.y + 0.0025, xy = s.x * s.y + f.x * f.y + e.x * e.y
        let d = max(0.0000001, xx * yy - xy * xy).squareRoot(), k = 1 / (xx + yy + 2 * d).squareRoot()
        root = simd_float2x2(V2((xx + d) * k, xy * k), V2(xy * k, (yy + d) * k))
        back = root.inverse
    }
}

/// One bead of a string, to push outlines out of it where a tube bends sharply.
private struct Bead: Sendable {
    var at: V2, root: simd_float2x2, back: simd_float2x2, size: Float
    init(_ r: [Ring], _ i: Int, reach: Float) {
        at = r[i].at.xy
        size = min(simd_length(r[i].side), simd_length(r[i].front))
        let way = r[min(r.count - 1, i + 1)].at - r[max(0, i - 1)].at, l = simd_length(way)
        let oval = Oval(r[i], l > 0.001 ? way / l * min(reach, size * 0.95) : .zero)
        root = oval.root
        back = oval.back
    }
    /// How far it reaches in a direction, and the point that does.
    func far(_ d: V2) -> Float { simd_dot(at, d) + simd_length(root * d) }
    func edge(_ d: V2) -> V2 { let v = root * d; return at + root * v / max(0.0001, simd_length(v)) }
    func push(_ p: V2) -> V2 {
        let u = back * (p - at), l = simd_length(u)
        return l < 0.97 && l > 0.01 ? at + (p - at) / l : p
    }
    /// How far inside a point lies, roughly.
    func depth(_ p: V2) -> Float { (1 - simd_length(back * (p - at))) * size }
}

/// The outlines of a shell, so that what's drawn on it ends where they do.
private struct Fence {
    private let edges: [(from: V2, way: V2)]

    init(_ loops: [Tracer.Loop]) {
        edges = loops.flatMap { loop in loop.points.indices.map { i in (loop.points[i].at, loop.points[(i + 1) % loop.points.count].at - loop.points[i].at) } }
    }

    /// How far a point lies inside the outlines, and negative outside them.
    func depth(_ p: V2) -> Float {
        var near = Float.infinity, round = 0
        for (a, d) in edges {
            let q = p - a, t = min(1, max(0, simd_dot(q, d) / max(0.000001, simd_length_squared(d)))), side = d.x * q.y - d.y * q.x
            near = min(near, simd_length_squared(q - d * t))
            // Inside is wherever the outline goes round.
            if a.y <= p.y, a.y + d.y > p.y, side > 0 { round += 1 } else if a.y > p.y, a.y + d.y <= p.y, side < 0 { round -= 1 }
        }
        return round == 0 ? -near.squareRoot() : near.squareRoot()
    }

    /// Where the way from a point inside to one outside first meets an outline, as a share of the way.
    func crossing(_ from: V2, _ to: V2) -> Float {
        let r = to - from
        var first: Float?
        for (a, d) in edges {
            let cross = r.x * d.y - r.y * d.x
            guard abs(cross) > 0.000001 else { continue }
            let q = a - from, t = (q.x * d.y - q.y * d.x) / cross, u = (q.x * r.y - q.y * r.x) / cross
            if t >= 0, t <= 1, u >= 0, u <= 1, t < first ?? 2 { first = t }
        }
        return first ?? 0
    }
}

/// The room a solid takes up, as a string of squashed balls.
public struct Volume: Sendable {
    private let beads: [(at: V3, s: V3, f: V3, t: V3, small: Float)]

    /// - Parameter ends: how far the round ends reach beyond the first and last ring, in half widths.
    public init(_ r: [Ring], ends: V2 = .zero) {
        let last = r[r.count - 1], from = ends.x * simd_length(r[0].side), to = ends.y * simd_length(last.side)
        beads = r.indices.compactMap { i in
            let a = simd_length(r[i].side), b = simd_length(r[i].front)
            guard a > 0.3, b > 0.3 else { return nil }
            let way = r[min(r.count - 1, i + 1)].at - r[max(0, i - 1)].at, l = simd_length(way)
            // No bead may stick out of the ends.
            let reach = max(0.5, min(a, b, simd_distance(r[i].at, r[0].at) + from, simd_distance(r[i].at, last.at) + to))
            return (r[i].at, r[i].side / (a * a), r[i].front / (b * b), l > 0.001 ? way / (l * reach) : .zero, min(a, b, reach))
        }
    }

    /// How near to us the surface is at a point of the picture. Nothing where the solid isn't.
    public func front(_ p: V2) -> Float? { surface(p)?.front }

    /// `depth` is how far behind the outline the point lies, in figure units.
    func surface(_ p: V2) -> (front: Float, depth: Float)? {
        var best: (front: Float, depth: Float)?
        for b in beads {
            let q = p - b.at.xy, x = simd_dot(q, b.s.xy), y = simd_dot(q, b.f.xy), z = simd_dot(q, b.t.xy)
            let a = b.s.z * b.s.z + b.f.z * b.f.z + b.t.z * b.t.z, h = b.s.z * x + b.f.z * y + b.t.z * z, c = x * x + y * y + z * z - 1, d = h * h - a * c
            guard d >= 0, a > 0.0000001 else { continue }
            let near = b.at.z + (d.squareRoot() - h) / a
            // Along the way to the middle the sum of squares grows from 0 to 1, and so does the distance, about as its root.
            let deep = (1 - (1 - min(1, d / a)).squareRoot()) * min(b.small, 12)
            best = (max(best?.front ?? near, near), max(best?.depth ?? 0, deep))
        }
        return best
    }
}

extension V3 { public var xy: V2 { V2(x, y) } }
extension Tracer.Rim { fileprivate func marked(_ m: Float) -> Self { var r = self; r.mark = m; return r } }
