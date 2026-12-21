import Foundation
import HearthFigure
import Testing
import simd

/// A head twice as wide as deep, with an eye on it, seen from different sides.
@Suite struct TracerTests {
    private enum Paper: Int, CaseIterable { case skin, eye, other, hair, ink, line }

    private func tracer() -> Tracer {
        // Every drawing in a column of its own, so a strip can be told by where it comes from.
        var t = Tracer(corner: .zero, size: V2(1, 1), tiles: Paper.allCases.map { Tile(corner: V2(Float($0.rawValue), 0), size: V2(0.99, 1)) })
        t.pitch = 0
        return t
    }
    private let skull = Profile([V2(0, 20), V2(14, 14), V2(20, 0), V2(14, -14), V2(0, -20)], rows: 13, depth: 0.5)

    private func head(_ turn: Float, hair: Bool = false) -> [Solid] {
        var s = Solid(0, .egg, skull.rings(Frame().turned(turn)), order: 0, fill: Paper.skin.rawValue)
        s.patches = [skull.patch(Paper.eye.rawValue, -8, 2, 3, 3), skull.patch(Paper.other.rawValue, 8, 2, 3, 3)]
        guard hair else { return [s] }
        // Covers the back down to the neck and leaves the face free.
        let mass = Profile([V2(0, 23), V2(16, 16), V2(23, 0), V2(16, -16), V2(0, -23)], rows: 13, depth: 0.6)
        let edge = [(-180, -18), (-100, -18), (-70, 0), (-40, 12), (40, 12), (70, 0), (100, -18)].map { V3(Float($0.0).radians, mass.row(Float($0.1)), 0) }
        return [s] + [Cut.Half.far, .near].map { half in
            var h = Solid(half == .far ? 1 : 2, .egg, mass.rings(Frame().turned(turn)), order: half == .far ? -5 : 5, fill: Paper.hair.rawValue)
            h.cut = Cut(edge, half: half)
            return h
        }
    }

    /// Left, right and area of everything cut from one paper.
    private func box(_ solids: [Solid], _ paper: Paper) -> (left: Float, right: Float, area: Float) {
        var t = tracer(), out: (left: Float, right: Float, area: Float) = (.infinity, -.infinity, 0)
        t.trace(solids)
        let s = t.strips
        for row in 0..<s.rows {
            let q = [0, 1, 3, 2].map { row * 2 + $0 }
            guard q.allSatisfy({ Int(s.source[$0].x) == paper.rawValue }) else { continue }
            let p = q.map { s.target[$0] }
            var area: Float = 0
            for i in 0..<4 { area += p[i].x * p[(i + 1) % 4].y - p[i].y * p[(i + 1) % 4].x }
            guard abs(area) > 0.0001 else { continue }
            out = (min(out.left, p.map(\.x).min()!), max(out.right, p.map(\.x).max()!), out.area + abs(area) / 2)
        }
        return out
    }

    @Test func fromTheFront() {
        let skin = box(head(0), .skin), eye = box(head(0), .eye)
        #expect(abs(skin.right - 20) < 0.8 && abs(skin.left + 20) < 0.8)
        #expect(abs((eye.left + eye.right) / 2 + 8) < 0.5 && abs(eye.right - eye.left - 6) < 0.6)
    }

    @Test func fromTheSide() {
        // Turned to our right, the face is at the right edge. The near eye is narrow and the other one is gone.
        let skin = box(head(90), .skin), eye = box(head(90), .eye), front = box(head(0), .eye)
        #expect(abs(skin.right - 10) < 0.8 && abs(skin.left + 10) < 0.8)
        #expect(eye.area > 0 && eye.area < front.area * 0.6)
        #expect(eye.left > 6)
        #expect(box(head(90), .other).area == 0)
    }

    @Test func fromBehind() {
        let skin = box(head(180), .skin), eye = box(head(180), .eye)
        #expect(abs(skin.right - 20) < 0.8 && abs(skin.left + 20) < 0.8)
        #expect(eye.area == 0)
    }

    @Test func hairLeavesTheFaceFree() {
        let whole: Float = .pi * 20 * 20
        #expect(box([head(0, hair: true)[2]], .hair).area < whole * 0.45)
        #expect(box([head(180, hair: true)[2]], .hair).area > whole * 0.9)
        #expect(box([head(180, hair: true)[1]], .hair).area < whole * 0.45)
    }

    @Test func turnsWithoutAPop() {
        var last = box(head(0, hair: true), .skin)
        for turn in stride(from: Float(2), through: 360, by: 2) {
            let now = box(head(turn, hair: true), .skin)
            #expect(abs(now.left - last.left) < 0.9 && abs(now.right - last.right) < 0.9, "at \(turn) degrees")
            last = now
        }
    }

    @Test func aLineClosesWithoutANotch() {
        let round = Profile([V2(0, 20), V2(14, 14), V2(20, 0), V2(14, -14), V2(0, -20)], rows: 13).rings(Frame()), ink = Paper.hair.rawValue
        var seam: Float = 0, rest: Float = 0
        for seed in 0..<60 {
            var t = tracer(), ball = Solid(0, .egg, round, order: 0, fill: Paper.skin.rawValue), last: V2?
            ball.ink = .init(ink, width: 2, seed: seed)
            t.trace([ball])
            for i in stride(from: 0, to: t.strips.source.count, by: 2) where Int(t.strips.source[i].x) == ink {
                let at: V2 = (t.strips.target[i] + t.strips.target[i + 1]) / 2
                defer { last = at }
                guard let last, simd_distance(at, last) > 0.5 else { continue }
                let step: Float = abs(simd_length(at) - simd_length(last))
                // It closes at the top.
                if last.x < 0, at.x > -0.1, at.y > 0 { seam += step } else { rest += step / 47 }
            }
        }
        #expect(seam < rest * 1.6, "\(seam / 60) where it closes, \(rest / 60) elsewhere")
    }

    @Test func aTubeCanPointAtUs() {
        for end in [V3(0, -30, 0), V3(0, -20, 20), V3(0, -2, 30), V3(0, 0, 30), V3(1, 1, -30)] {
            let arm = Solid(0, .tube, .along([.zero, end / 2, end], [V2(5, 5), V2(5, 5), V2(4, 4)], cuts: 3, side: V3(1, 0, 0)), order: 0, fill: Paper.skin.rawValue)
            let b = box([arm], .skin)
            #expect(b.area.isFinite && b.area > 55, "towards \(end)")
            #expect(b.right - b.left > 8 && b.right - b.left < 13)
        }
    }

    /// Everything cut from one paper, as triangles.
    private func pieces(_ solids: [Solid], _ paper: Paper) -> [[V2]] {
        var t = tracer()
        t.trace(solids)
        let s = t.strips
        return (0..<s.rows).flatMap { row -> [[V2]] in
            let q = [0, 1, 3, 2].map { row * 2 + $0 }
            guard q.allSatisfy({ Int(s.source[$0].x) == paper.rawValue }) else { return [] }
            let p = q.map { s.target[$0] }
            return [[p[0], p[1], p[2]], [p[0], p[2], p[3]]]
        }
    }
    private func area(_ t: [V2]) -> Float { ((t[1].x - t[0].x) * (t[2].y - t[0].y) - (t[1].y - t[0].y) * (t[2].x - t[0].x)) / 2 }
    /// How far it reaches to both sides at a height.
    private func reach(_ pieces: [[V2]], at y: Float) -> (left: Float, right: Float) {
        let cuts = pieces.filter { abs(area($0)) > 0.0001 }.flatMap { t in
            (0..<3).compactMap { i -> Float? in
                let a = t[i], b = t[(i + 1) % 3]
                return (a.y - y) * (b.y - y) < 0 ? a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y) : nil
            }
        }
        return (cuts.min() ?? 0, cuts.max() ?? 0)
    }

    @Test func aFringeIsFilledAndNothingBesideIt() {
        let mass = Profile([V2(0, 26), V2(18, 18), V2(26, 0), V2(20, -14), V2(27, -30), V2(0, -40)], rows: 16, depth: 0.8)
        // Locks of different lengths over the face, and locks that stand up.
        let edge = [(-180, -38), (-100, -36), (-80, -30), (-70, 2), (-52, -8), (-40, 10), (-22, -2), (-8, 12), (10, -6), (26, 11), (44, 0), (60, 8), (80, -30), (100, -36)].map { V3(Float($0.0).radians, mass.row(Float($0.1)), 0.6) }
        for turn in stride(from: Float(0), to: 360, by: 7) {
            for nod in [-20, 0, 35] as [Float] {
                for half in [Cut.Half.near, .far] {
                    let f = Frame().turned(turn, nod: nod)
                    var hair = Solid(0, .egg, mass.rings(f), order: 0, fill: Paper.hair.rawValue)
                    hair.cut = Cut(edge, half: half, hug: 0.9)
                    hair.tufts = [-60, 10, 70, 170].map { (a: Float) in Tuft(f.axes * V3(sin(a.radians) * 0.5, 0.8, cos(a.radians) * 0.5), height: 11, spread: 24) }
                    let all = pieces([hair], .hair).map(area), wrong = min(all.filter { $0 > 0 }.reduce(0, +), -all.filter { $0 < 0 }.reduce(0, +))
                    #expect(wrong < 0.02 * all.reduce(0) { $0 + abs($1) } + 0.5, "turned by \(turn), bent by \(nod)")
                }
            }
        }
    }

    @Test func linesOnAShellEndAtItsOutline() {
        let mass = Profile([V2(0, 23), V2(16, 16), V2(23, 0), V2(16, -16), V2(0, -23)], rows: 13, depth: 0.8)
        // The face is free below the border, which comes down steeply beside it, where the shell hugs the head most.
        let edge = [(-180, -18, 0.4), (-100, -14, 0.5), (-80, -2, 1), (-60, 6, 1), (-30, 12, 1), (30, 12, 1), (60, 6, 1), (80, -2, 1), (100, -14, 0.5)].map { V3(Float($0.0).radians, mass.row(Float($0.1)), Float($0.2)) }
        // Combed from the crown down past the border, so that some of them would end on the face.
        let combed = stride(from: Float(-165), through: 165, by: 30).map { a in
            Stroke(Paper.line.rawValue, width: 1, (0...6).map { k in let t = Float(k) / 6; return V2((a * (0.4 + 0.6 * t)).radians, mass.row(20 - 26 * t)) }, lift: 0.1)
        }
        func covers(_ t: [V2], _ q: V2) -> Bool { let x = area([t[0], t[1], q]), y = area([t[1], t[2], q]), z = area([t[2], t[0], q]); return min(x, y, z) > -0.02 || max(x, y, z) < 0.02 }
        for turn in stride(from: Float(0), to: 360, by: 6) {
            for nod in [-12, 0, 20] as [Float] {
                var hair = Solid(0, .egg, mass.rings(Frame().turned(turn, nod: nod)), order: 0, fill: Paper.hair.rawValue)
                (hair.cut, hair.strokes, hair.ink) = (Cut(edge, half: .near, hug: 0.9), combed, .init(Paper.ink.rawValue, width: 2, seed: 3))
                // Whatever the fill or the ink line covers is inside.
                let paint = (pieces([hair], .hair) + pieces([hair], .ink)).filter { abs(area($0)) > 0.001 }
                let out = pieces([hair], .line).filter { abs(area($0)) > 0.001 }.joined().filter { q in !paint.contains { covers($0, q) } }
                #expect(out.isEmpty, "turned by \(turn), bent by \(nod): \(out.count) corners of the lines lie outside")
            }
        }
    }

    @Test func whatIsNarrowInTheMiddleIsSoOnBothSides() {
        let wavy = Profile([V2(0, 34), V2(30, 14), V2(36, 0), V2(26, -20), V2(37, -40), V2(0, -54)], rows: 18)
        for turn in [0, 40, 90, 200] as [Float] {
            let all = pieces([Solid(0, .egg, wavy.rings(Frame().turned(turn)), order: 0, fill: Paper.skin.rawValue)], .skin)
            for (y, wide) in [(0, 36), (-20, 26), (-38, 37)] as [(Float, Float)] {
                let r = reach(all, at: y)
                #expect(abs(r.left + wide) < 2 && abs(r.right - wide) < 2, "\(r) at \(y), turned by \(turn)")
            }
        }
    }

    @Test func aSkirtOnALapIsCoveredToItsEdges() {
        // The lower, the further forward it lies.
        var skirt = Solid(0, .tube, (0..<8).map { i in let t = Float(i) / 7; return Ring(V3(0, 40 - 24 * t, 16 * t * t), side: V3(18 + 12 * t, 0, 0), front: V3(0, 0, 15 + 14 * t)) }, order: 0, fill: Paper.skin.rawValue)
        (skirt.wrap, skirt.open, skirt.ends) = (Paper.hair.rawValue, true, .zero)
        let hem = reach(pieces([skirt], .hair), at: 18)
        #expect(hem.left < -28.6 && hem.right > 28.6)
        // What's open isn't filled, and one can look inside and see the back of it.
        #expect(pieces([skirt], .skin).isEmpty)
        func middle(_ s: Solid) -> Float {
            var t = tracer()
            t.trace([s])
            let i = t.strips.target.indices.min { abs(t.strips.target[$0].x) + abs(t.strips.target[$0].y - 30) < abs(t.strips.target[$1].x) + abs(t.strips.target[$1].y - 30) }!
            return t.strips.source[i].x - Float(Paper.hair.rawValue)
        }
        #expect(abs(middle(skirt) - 0.5) < 0.1)
        skirt.inside = true
        #expect(abs(middle(skirt) - 0.5) > 0.4)
    }

    @Test func nearlyEqualDepthsKeepTheirOrder() {
        var t = tracer()
        func top(_ depth: Float) -> Int {
            var a = head(0)[0], b = a
            (a.id, b.id, b.fill, b.patches, a.patches) = (1, 2, Paper.hair.rawValue, [], [])
            b.order = depth
            t.trace([a, b])
            return Int(t.strips.source.last!.x)
        }
        #expect(top(1) == Paper.hair.rawValue)
        #expect(top(-0.3) == Paper.hair.rawValue)
        #expect(top(-1) == Paper.skin.rawValue)
        #expect(top(0.3) == Paper.skin.rawValue)
    }

    @Test func staysWithinWhatSpriteKitCanDraw() {
        var t = tracer()
        t.trace((0..<60).map { var s = head(0)[0]; s.id = $0; s.wrap = Paper.hair.rawValue; return s })
        #expect(t.strips.rows <= Strips.limit + 4)
        #expect(t.strips.source.count == t.strips.target.count)
    }
}
