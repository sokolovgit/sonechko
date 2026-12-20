import Foundation
import HearthFigure
import Testing
import simd

/// A head twice as wide as deep, with an eye on it, seen from different sides.
@Suite struct TracerTests {
    private enum Paper: Int, CaseIterable { case skin, eye, other, hair }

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
