import HearthFigure
import simd

/// How clothes lie on each other. What's worn over something presses it down, so nothing can poke through,
/// and straps, belts and aprons lie on whatever is there.
struct Fitting {
    /// In the order the garments are worn.
    private(set) var bodies: [Profile?] = [], trims: [[Profile]] = [], sleeves: [Garment.Tube?] = []
    /// Bare shoulders, if nothing covers them.
    private(set) var shoulders: Profile?
    /// What's worn under something closed can't be seen, so it isn't drawn.
    private(set) var isHidden: [Bool] = [], sleeveIsHidden: [Bool] = []

    private typealias Layer = (place: Int, shape: Profile, low: Float)

    init(_ wearing: [Garment], _ frame: PersonLook.Body) {
        func plain(_ b: Garment.Body, straight: Bool = false) -> Profile {
            // What goes on into the legs gets as thin as they are.
            Profile(b.widths.map { frame.widened($0) }, rows: Self.rows(b), depth: { b.hem ? b.depth : b.depth - 0.28 * ramp($0, 32, 20) }, ahead: { _ in 0 }, straight: straight || !b.hem)
        }
        let torso = Profile([V2(8.5, 67), V2(14.5, 63), V2(17.5, 52), V2(18, 40), V2(18, 24)].map { frame.widened($0) }, rows: 8, depth: 0.8)
        let firm = wearing.enumerated().compactMap { i, g -> Layer? in
            guard let b = g.body, !b.hugs, g.drapes == nil else { return nil }
            return (i, plain(b), b.edge.map(\.y).max() ?? b.widths.last!.y)
        }
        for (i, g) in wearing.enumerated() {
            let over = firm.filter { $0.place > i }
            func fitted(_ b: Garment.Body, straight: Bool) -> Profile { b.hugs ? Self.lying(b, on: [torso] + bodies.compactMap { $0 }) : Self.tucked(plain(b, straight: straight), b, under: over) }
            bodies.append(g.body.map { fitted($0, straight: false) })
            trims.append(g.trims.map { fitted($0, straight: $0.base == .sheer || $0.widths[0].y < 60) })
            var sleeve = g.sleeve
            for o in wearing[(i + 1)...].compactMap(\.sleeve) where o.reach > (sleeve?.reach ?? 2) - 0.1 {
                sleeve!.wide = simd_min(sleeve!.wide, o.wide - 0.7)
                sleeve!.middle = sleeve!.middle.map { min($0, (o.middle ?? (o.wide.x + o.wide.y) / 2) - 0.7) }
            }
            sleeves.append(sleeve)
            let closed = wearing[(i + 1)...].filter { $0.drapes == nil && $0.body.map { $0.base?.a != 0 && $0.edge.isEmpty && $0.hem && $0.widths[0].y > 66 } ?? false }
            isHidden.append(closed.contains { $0.body!.widths.last!.y < (g.body?.widths.last!.y ?? 99) + 0.5 })
            sleeveIsHidden.append(wearing[(i + 1)...].contains { ($0.sleeve?.reach ?? 0) >= (sleeve?.reach ?? 2) })
        }
        if !wearing.contains(where: { $0.drapes == nil && ($0.body?.widths[0].y ?? 0) > 64 && $0.body?.base != .sheer }) { shoulders = Self.tucked(torso, Garment.Body(widths: [], rows: 8), under: firm) }
    }

    private static func tucked(_ p: Profile, _ b: Garment.Body, under over: [Layer]) -> Profile {
        // Below the hem of what presses it down it gets its own width back little by little.
        func most(_ y: Float) -> Float { over.filter { y < $0.shape.rows[0].y + 0.5 }.map { $0.shape.wide(max(y, $0.low)) - 0.8 + max(0, $0.low - y) * 0.6 }.min() ?? .infinity }
        guard p.rows.contains(where: { $0.wide > most($0.y) }) else { return p }
        let top = p.rows[0].y, low = p.rows.last!.y
        return Profile((0...16).map { let y = top + (low - top) * Float($0) / 16; return V2(min(p.wide(y), most(y)), y) }, rows: max(12, rows(b)), depth: { b.hem ? b.depth : b.depth - 0.28 * ramp($0, 32, 20) }, ahead: { _ in 0 })
    }

    /// It hangs down from the widest point above.
    private static func lying(_ b: Garment.Body, on under: [Profile]) -> Profile {
        let top = b.widths[0].y, low = b.widths.last!.y
        var most: Float = 0
        return Profile((0...10).map { k in
            let y = top + (low - top) * Float(k) / 10
            most = max(most, under.filter { y < $0.rows[0].y + 0.5 && y > $0.rows.last!.y }.map { $0.wide(y) }.max() ?? 0)
            return V2(most + b.widths.map { V2($0.y, $0.x) }.height(at: y), y)
        }, rows: rows(b), depth: b.depth, straight: true)
    }

    private static func rows(_ b: Garment.Body) -> Int { b.rows ?? max(4, min(10, Int((b.widths[0].y - b.widths.last!.y) / 5) + 3)) }
}

extension Array where Element == V2 {
    /// The second number where the first one is `x`, straight from point to point.
    func height(at x: Float) -> Float {
        guard let i = indices.dropLast().first(where: { (self[$0].x - x) * (self[$0 + 1].x - x) <= 0 && self[$0].x != self[$0 + 1].x }) else { return (abs(x - self[0].x) < abs(x - self[count - 1].x) ? self[0] : self[count - 1]).y }
        let a = self[i], b = self[i + 1]
        return a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x)
    }
}

extension Hairdo {
    /// With something on the head. It's pressed down, buns and curls disappear, and what hangs begins below the border. A hood takes in all of it.
    func under(_ shells: [Garment.Shell]) -> Hairdo {
        var h = self
        for s in shells {
            let roof = Profile(s.mass, rows: 14), low = s.edge.map(\.y).min()!, border = s.edge.map { V2($0.x, $0.y) }
            let own = Profile(h.mass, rows: 20), k = min(1, (s.mass[0].y - 1.5) / own.rows[0].y)
            (h.locks, h.knots, h.cloud, h.garland, h.back) = ([], [], nil, nil, min(h.back, s.back))
            h.mass = own.rows.map { r in
                let y = r.y > 0 ? r.y * k : r.y
                return V2(y > low ? min(r.wide, max(0, roof.wide(y) - 1.6)) : r.wide, y)
            }
            if low < -20 {
                h.mass = h.mass.filter { $0.y > low + 2 } + [V2(0, low + 1.5)]
                h.edge = h.edge.map { V3($0.x, max($0.y, low + 5), $0.z) }
                h.fall = nil
            }
            h.tails = h.tails.compactMap { t in
                let root = t.path[0], end = border.height(at: atan2(root.x, root.z).degrees) - 2, down = root.y - end
                guard down > 0 else { return t }
                // It comes out again if it's long enough, and from a hood only in front.
                guard down < 30, low > -20 || t.path.last!.z >= 0 else { return nil }
                var t = t
                let shorter = 1 - 0.5 * down / simd_distance(root, t.path.last!)
                t.path = t.path.map { V3(root.x, end, root.z) + ($0 - root) * shorter }
                return t
            }
        }
        return h
    }
}
