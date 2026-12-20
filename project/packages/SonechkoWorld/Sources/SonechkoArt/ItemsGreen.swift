import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Green things: a crown of leaves on a plain clay pot

    func greenItem(_ tier: Int) {
        let p = PaintBox.green, clay: Tone = 0xD9B08C
        /// An arching frond with rounded leaflets, drawn as one shape so that the ink doesn't swallow it.
        func frond(_ x: CGFloat, _ y: CGFloat, _ reach: CGFloat, _ lift: CGFloat, _ drop: CGFloat, _ t: Tone) {
            func at(_ k: CGFloat) -> (CGFloat, CGFloat) { (x + reach * k, y - lift * sin(k * 2.4) + drop * k * k) }
            let spine = (0...8).map { at(CGFloat($0) / 8) }
            var leaf = blob(spine, closed: false).copy(strokingWithWidth: 3, lineCap: .round, lineJoin: .round, miterLimit: 2).normalized(using: .winding)
            for i in 2...8 {
                let k = CGFloat(i) / 8, a = at(k - 0.02), b = at(k + 0.02), turn = atan2(b.1 - a.1, b.0 - a.0), size = 8.6 * (1.25 - k * 0.75)
                for s in [-1, 1] as [CGFloat] {
                    let way = turn + s * 1.05
                    var place = CGAffineTransform(translationX: a.0 + cos(way) * size * 0.75, y: a.1 + sin(way) * size * 0.75).rotated(by: way)
                    leaf = leaf.union(CGPath(ellipseIn: CGRect(x: -size, y: -size * 0.42, width: size * 2, height: size * 0.84), transform: &place))
                }
            }
            shape(leaf, t, shade: 0, line: 0.75)
            line(spine, 0.6, t.deep)
        }

        switch tier {
        case 1:
            tube([(52, 46), (49, 32), (56, 20)], 5.5, p.main, line: 0.9)
            leafAt(56, 22, -30, 30, p.main)
            leafAt(54, 26, 208, 24, p.deep)
            shape(blob([(48, 42), (68, 48), (76, 66), (66, 84), (46, 90), (28, 80), (24, 62), (34, 47)]), p.main)
            shape(blob([(30, 52), (38, 60), (38, 70), (50, 78), (64, 86), (46, 91), (28, 81), (23, 64)], tension: 0.5), Hue.straw, shade: 0.14) { line([(30, 66), (36, 78), (48, 86)], 0.7, Hue.straw.deep) }
        case 2:
            shape(blob([(20, 88), (34, 76), (50, 73), (66, 76), (80, 88), (50, 93)]), Hue.walnut, shade: 0.1)
            for (x, y) in [(36, 84), (62, 86), (50, 80)] as [(CGFloat, CGFloat)] { dot(x, y, 1.6, Hue.bark) }
            tube([(50, 78), (48, 62), (50, 48)], 5, p.deep, line: 0.9)
            leafAt(50, 50, -32, 44, p.main)
            leafAt(50, 50, 206, 40, p.main)
            paint(oval(72, 34, 4, 2.2), p.pale)
            shape(blob([(27, 33), (31, 39), (27, 42), (23, 39)], tension: 0.7), PaintBox.clay.pale, shade: 0, line: 0.7)
        case 3:
            tube([(60, 78), (65, 30)], 4.4, Hue.straw, line: 0.85)
            tube([(46, 78), (47, 60), (55, 42), (66, 22)], 3.6, p.deep, line: 0.8)
            leafAt(47, 62, 196, 24, p.main); leafAt(50, 54, -8, 22, p.pale)
            leafAt(57, 39, 204, 21, p.pale); leafAt(62, 31, -14, 22, p.main)
            leafAt(66, 24, 226, 15, p.main); leafAt(66, 23, -62, 16, p.deep)
            line([(52, 46), (60, 49), (66, 45)], 1.7, PaintBox.toy.main); for s in [-1, 1] as [CGFloat] { line([(63, 47), (63 + s * 4, 54)], 1.2, PaintBox.toy.main) }
            pot(52, 94, 34, 21, clay); shape(oval(52, 74, 14.5, 3.4), Hue.walnut, shade: 0, line: 0.8)
        case 4:
            shape(wavy(50, 51, 45, 21, 13, dip: 0.82), p.main) {
                for (x, y, a) in [(18, 46, 30), (32, 36, -20), (48, 30, 20), (66, 36, -30), (27, 58, -10), (44, 48, 10), (62, 56, 40), (82, 50, 100)] as [(CGFloat, CGFloat, CGFloat)] { rotated(a, x, y) { paint(oval(x, y, 7.5, 4.6), p.deep); line([(x - 6, y), (x + 6, y)], 0.5, p.pale) } }
            }
            leafAt(20, 36, 215, 13, p.main); leafAt(56, 33, -55, 14, p.main)
            shape(blob([(14, 72), (86, 72), (79, 92), (21, 92)], tension: 0.2), clay)
            shape(box(9, 65, 82, 10, 4), Hue.cream)
            line((0...10).map { (19 + CGFloat($0) * 6.2, $0.isMultiple(of: 2) ? 86 : 80) }, 1.8, Hue.white, smooth: false)
            line([(72, 70), (79, 44)], 1.4, Hue.bark)
            rotated(10, 80, 40) { shape(box(68, 32, 25, 14, 2), Hue.straw, shade: 0.08, line: 0.8); line([(72, 37), (89, 37)], 0.6); line([(72, 41), (83, 41)], 0.6) }
        case 5:
            for (reach, lift, drop, t) in [(-27, 58, 12, p.deep), (30, 54, 14, p.deep), (6, 55, -4, p.deep), (-40, 46, 32, p.main), (40, 44, 34, p.main), (-38, 22, 30, p.pale), (39, 22, 32, p.pale)] as [(CGFloat, CGFloat, CGFloat, Tone)] { frond(50, 68, reach, lift, drop, t) }
            pot(50, 94, 31, 25, clay)
        case 6:
            for s in [-1, 1] as [CGFloat] { line([(50, 7), (50 + s * 23, 42)], 1.1, Hue.straw.deep) }
            shape(oval(50, 7, 3.4, 3.4), Hue.brass, shade: 0, line: 0.8)
            for (x, y) in [(34, 36), (48, 30), (62, 32)] as [(CGFloat, CGFloat)] { leafAt(x, y + 8, -110 + (x - 34) * 1.5, 24, p.main) }
            for (x, long, way) in [(32, 34, -1), (43, 46, 1), (57, 38, -1), (69, 46, 1)] as [(CGFloat, CGFloat, CGFloat)] {
                line([(x, 46), (x + way * 5, 46 + long * 0.5), (x - way * 2, 46 + long * 0.9)], 1.1, p.deep)
            }
            shape(blob([(25, 40), (75, 40), (69, 55), (50, 60), (31, 55)], tension: 0.35), clay) { line([(20, 47), (80, 47)], 1.6, Hue.cream) }
            for (x, long, way) in [(32, 34, -1), (43, 46, 1), (57, 38, -1), (69, 46, 1)] as [(CGFloat, CGFloat, CGFloat)] {
                for (i, d) in stride(from: CGFloat(16), through: long, by: 11).enumerated() {
                    let px = x + way * 5 * sin(d / long * 3), side: CGFloat = i.isMultiple(of: 2) ? 1 : -1
                    shape(heart(px + side * 4, 46 + d, 6.4), i.isMultiple(of: 3) ? p.pale : p.main, shade: 0.12, line: 0.8)
                }
            }
        case 7:
            shape(blob([(16, 91), (34, 86), (66, 86), (84, 91), (50, 96)]), Hue.walnut, shade: 0)
            for (x, d) in [(38, -8), (50, 1), (62, 8)] as [(CGFloat, CGFloat)] { tube([(50 + (x - 50) * 0.5, 92), (x + d * 0.5, 70)], 3.4, PaintBox.wood.main, line: 0.8) }
            for (x, y, r, t) in [(50, 23, 19, p.deep), (25, 39, 19, p.main), (75, 38, 19, p.main), (50, 46, 22, p.pale), (31, 63, 20, p.main), (69, 63, 20, p.main)] as [(CGFloat, CGFloat, CGFloat, Tone)] {
                shape(leafy(oval(x, y, r, r * 0.9)), t, shade: 0.12)
                leaves([(x - r * 0.5, y - r * 0.3), (x + r * 0.1, y - r * 0.5), (x + r * 0.5, y + r * 0.1), (x - r * 0.3, y + r * 0.4), (x + r * 0.2, y + r * 0.5)], t == p.pale ? p.main : t.mixed(p.pale, 0.6))
            }
            for (x, y) in [(45, 18), (20, 35), (78, 31), (48, 42), (33, 60), (70, 62), (54, 60)] as [(CGFloat, CGFloat)] {
                raspberry(x - 4, y + 2, 6); raspberry(x + 5.5, y, 5.6)
            }
        case 8:
            line([(50, 72), (48, 60), (51, 46)], 3.6, Hue.bark)
            shape(wavy(50, 30, 34, 26, 9, dip: 0.88), p.main) { for (x, y) in [(34, 20), (56, 14), (70, 30), (30, 38), (50, 30)] as [(CGFloat, CGFloat)] { line([(x - 5, y + 2), (x, y - 2), (x + 5, y + 2)], 0.7, p.deep) } }
            for (x, y, a) in [(30, 44, 12), (54, 38, -8), (72, 46, 14)] as [(CGFloat, CGFloat, CGFloat)] {
                rotated(a, x, y) { shape(blob([(x, y - 10), (x + 7, y - 4), (x + 7, y + 5), (x, y + 11), (x - 7, y + 5), (x - 7, y - 4)]), 0xF8DC7C, shade: 0.16, line: 0.9); leafAt(x, y - 9, -20, 11, p.deep) }
            }
            pot(50, 94, 46, 28, clay)
        case 9: topiaryCat()
        case 10: vineArbour()
        case 11: winterGarden()
        default: oldAppleTree()
        }
    }

    /// The same outline, grown over with small round leaves.
    private func leafy(_ p: CGPath, _ step: CGFloat = 7, _ bulge: CGFloat = 1.8) -> CGPath {
        path { out in
            for line in Rough.flatten(p, step: 1) {
                let n = max(3, Int(CGFloat(line.points.count) / step)), pts = (0..<n).map { line.points[$0 * line.points.count / n] }
                let area = pts.indices.reduce(0) { let a = pts[$1], b = pts[($1 + 1) % n]; return $0 + a.x * b.y - b.x * a.y }
                out.addPath(frilled(pts.map { ($0.x, $0.y) }, [1], area > 0 ? bulge : -bulge))
            }
        }
    }

    /// Little strokes that make a green shape look like leaves.
    private func leaves(_ spots: [(CGFloat, CGFloat)], _ t: Tone, _ size: CGFloat = 4) {
        for (i, (x, y)) in spots.enumerated() { rotated(CGFloat(i * 47 % 90) - 45, x, y) { paint(oval(x, y, size, size * 0.5), t) } }
    }

    private func topiaryCat() {
        let p = PaintBox.green
        let parts = [
            poly([(31, 32), (30, 7), (48, 18)]), poly([(69, 32), (70, 7), (52, 18)]),
            blob([(36, 40), (64, 40), (74, 60), (74, 78), (26, 78), (26, 60)]),
            blob([(68, 74), (84, 70), (89, 56), (82, 47)], closed: false).copy(strokingWithWidth: 9, lineCap: .round, lineJoin: .round, miterLimit: 2).normalized(using: .winding),
        ]
        let cat = parts.reduce(oval(50, 32, 22, 17)) { $0.union($1) }
        pot(50, 95, 52, 19, 0xD9B08C)
        shape(leafy(cat), p.main, shade: 0.07) {
            leaves([(34, 22), (64, 20), (40, 45), (58, 50), (34, 60), (66, 64), (48, 64), (40, 73), (58, 74), (78, 66), (84, 54)], p.deep)
            leaves([(38, 30), (50, 20), (62, 34), (32, 70), (50, 54), (64, 72)], p.pale)
        }
        for s in [-1, 1] as [CGFloat] {
            shape(oval(50 + s * 9, 31, 2.6, 3.4), Hue.ink.deep, shade: 0, line: 0.6); dot(50 + s * 9 - 0.8, 29.8, 0.9, Hue.white)
            for d in [-2, 2] as [CGFloat] { line([(50 + s * 13, 38 + d * 0.4), (50 + s * 23, 37 + d * 1.6)], 0.8) }
        }
        shape(poly([(47.5, 36), (52.5, 36), (50, 39)]), PaintBox.party.main, shade: 0, line: 0.7)
        line([(46, 41), (48.5, 42), (50, 39.5), (51.5, 42), (54, 41)], 0.9)
        tube([(36, 49), (50, 53), (64, 49)], 4, PaintBox.toy.main, line: 0.8); shape(oval(50, 55, 3.4, 3.4), Hue.brass, shade: 0.1, line: 0.8)
        moved(52, 11, scale: 0.62) { bird(0, 0, 1, PaintBox.clay.main) }
        leafAt(14, 93, -20, 9, p.main); leafAt(84, 94, 12, 10, p.deep)
    }

    private func vineArbour() {
        let p = PaintBox.green, oak = PaintBox.wood
        func grapes(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            line([(x, y - 5 * k), (x, y)], 1, p.deep)
            for (row, n) in [(0, 3), (1, 4), (2, 3), (3, 2), (4, 1)] { for c in 0..<n { let cx = x + (CGFloat(c) - CGFloat(n - 1) / 2) * 5 * k, cy = y + CGFloat(row) * 4.2 * k; shape(oval(cx, cy, 3.1 * k, 3.1 * k), PaintBox.bloom.deep, shade: 0.15, line: 0.7); dot(cx - 0.9 * k, cy - 1 * k, 0.8 * k, PaintBox.bloom.pale) } }
        }
        for x in [13, 87] as [CGFloat] { wood(box(x - 3.5, 26, 7, 68, 1), oak.pale, grain: 0) }
        for x in [32, 66] as [CGFloat] { wood(box(x - 2.5, 79, 5, 15, 1), oak.main, grain: 0) }
        for y in [60, 67] as [CGFloat] { wood(box(26, y, 48, 5, 2), oak.pale, grain: 0) }
        cloth(blob([(29, 63), (36, 64.5), (44, 62.5), (43.5, 69), (45, 76), (36, 75), (28.5, 76.5), (29.5, 70)], tension: 0.6), Fabric(Hue.white, .gingham, accent: PaintBox.toy.main), scale: 0.8)
        wood(box(23, 75, 54, 6, 2), oak.pale, grain: 0)
        for s in [-1, 1] as [CGFloat] { line([(50 + s * 40, 92), (50 + s * 34, 78), (50 + s * 40, 64), (50 + s * 34, 48), (50 + s * 38, 34)], 1.6, p.deep); for (y, a) in [(84, 30), (72, -30), (58, 20), (48, -40)] as [(CGFloat, CGFloat)] { leafAt(50 + s * 37, y, s > 0 ? a : 180 - a, 10, y > 70 ? p.deep : p.main) } }
        for (x, y, k) in [(27, 40, 0.95), (44, 38, 1), (61, 40, 0.9), (76, 37, 0.85)] as [(CGFloat, CGFloat, CGFloat)] { grapes(x, y, k) }
        let roof = blob([(6, 30), (7, 16), (22, 9), (38, 11), (52, 6), (70, 10), (84, 9), (93, 18), (94, 30), (86, 37), (72, 32), (58, 36), (44, 32), (30, 37), (16, 34)], tension: 0.7)
        shape(leafy(roof, 8, 2.4), p.main, shade: 0.07) { leaves([(12, 22), (26, 28), (34, 18), (48, 26), (60, 16), (70, 26), (82, 18), (88, 28)], p.deep, 5); leaves([(20, 16), (42, 14), (54, 20), (76, 14), (64, 30), (16, 30)], p.pale, 5) }
    }

    /// Snow outside, July inside.
    private func winterGarden() {
        let p = PaintBox.green, glass = p.pale.mixed(p.main, 0.3)
        func at(_ s: CGFloat, _ dx: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: 50 + s * dx, y: y) }
        func bar(_ pts: [(CGFloat, CGFloat)], _ w: CGFloat = 2.4) { tube(pts, w, Hue.white, line: 0.7) }
        func palm(_ x: CGFloat, _ y: CGFloat, _ long: CGFloat, _ list: [(CGFloat, Tone)]) {
            for (angle, t) in list {
                let a = angle * .pi / 180, tip = (x + cos(a) * long, y + sin(a) * long * 0.8 + long * 0.3), top = (x + cos(a) * long * 0.55, y + sin(a) * long * 0.75 - 2)
                shape(blob([(x, y), (top.0, top.1), (tip.0, tip.1), (top.0, top.1 + long * 0.26)], tension: 0.7), t, shade: 0, line: 0.8)
            }
        }
        let wings = [-1, 1].map { s in path { c in
            c.move(to: at(s, 44, 90)); c.addLine(to: at(s, 44, 62)); c.addCurve(to: at(s, 22, 45), control1: at(s, 43, 51), control2: at(s, 32, 46)); c.addLine(to: at(s, 22, 90)); c.closeSubpath()
        } }
        let hall = path { c in
            c.move(to: at(-1, 24, 90)); c.addLine(to: at(-1, 24, 38)); c.addCurve(to: at(1, 0, 11), control1: at(-1, 24, 22), control2: at(-1, 12, 13))
            c.addCurve(to: at(1, 24, 38), control1: at(1, 12, 13), control2: at(1, 24, 22)); c.addLine(to: at(1, 24, 90)); c.closeSubpath()
        }
        for (i, wing) in wings.enumerated() {
            let x: CGFloat = i == 0 ? 16 : 84
            shape(wing, glass, shade: 0.08) {
                paint(leafy(oval(x, 88, 17, 20)), p.main)
                for (d, t) in [(-6, p.deep), (6, p.deep), (0, p.main)] as [(CGFloat, Tone)] { leafAt(x + d, 93, -90 + d * 5, 24, t) }
                flower(x + (i == 0 ? -4 : 4), 82, 5.4, PaintBox.party.main, petals: 5, heart: Hue.brass); if i == 1 { flower(78, 74, 4.6, Hue.white, petals: 5, heart: Hue.brass) }
            }
            bar([(x + (i == 0 ? 1 : -1), 51), (x + (i == 0 ? 1 : -1), 90)])
        }
        shape(hall, glass, shade: 0.06) {
            paint(leafy(oval(34, 88, 15, 24)), p.main); paint(leafy(oval(66, 90, 15, 20)), p.main)
            tube([(49, 92), (51, 64), (50, 40)], 4, PaintBox.wood.pale, line: 0.8)
            palm(50, 38, 25, [(-200, p.deep), (20, p.deep), (-160, p.main), (-20, p.main), (-125, p.deep), (-55, p.main), (-90, p.main)])
            for (x, a, t) in [(32, -100, p.deep), (68, -80, p.deep), (35, -60, p.main), (65, -120, p.main)] as [(CGFloat, CGFloat, Tone)] { leafAt(x, 92, a, 26, t) }
        }
        for s in [-1, 1] as [CGFloat] { bar([(50 + s * 12, 90), (50 + s * 12, 38), (50 + s * 9, 22), (50, 12)]) }
        bar([(27, 38), (73, 38)], 3.4); bar([(7, 62), (27, 62)], 3); bar([(73, 62), (93, 62)], 3)
        shape(blob([(40, 91), (40, 68), (50, 59), (60, 68), (60, 91)], tension: 0.4), Hue.white, shade: 0)
        shape(blob([(44, 91), (44, 70), (50, 64), (56, 70), (56, 91)], tension: 0.4), PaintBox.clay.deep, shade: 0.1, line: 0.9); dot(53.6, 79, 1.2, Hue.brass)
        palm(66, 27, 24, [(-75, p.main), (-42, p.deep), (-8, p.main)])
        shape(blob([(33, 20), (40, 11), (50, 7), (60, 11), (66, 19), (60, 17), (55, 20), (49, 16.5), (43, 20), (38, 17.5)], tension: 0.7), Hue.white, shade: 0)
        line([(50, 8), (50, 4)], 1.2); shape(oval(50, 5, 2.3, 2.3), Hue.brass, shade: 0, line: 0.8)
        for s in [-1, 1] as [CGFloat] { shape(blob([(50 + s * 25, 44), (50 + s * 34, 45), (50 + s * 42, 53), (50 + s * 45, 61), (50 + s * 40, 57), (50 + s * 36, 53), (50 + s * 31, 51)], tension: 0.7), Hue.white, shade: 0, line: 0.9) }
        shape(blob([(4, 91), (11, 87), (20, 89), (30, 86), (39, 90.5), (61, 90.5), (70, 86), (82, 89), (90, 87), (95, 91), (91, 94), (50, 95), (8, 94)], tension: 0.7), Hue.white, shade: 0) { paint(blob([(0, 100), (20, 92), (50, 94), (80, 92), (100, 100)]), PaintBox.clay.pale) }
    }

    private func oldAppleTree() {
        let p = PaintBox.green, oak = PaintBox.wood
        func apple(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, gold: Bool = false) {
            if gold { glow(x, y, r * 2.6, Hue.sunshine, 0.7) }
            shape(blob([(x, y - r * 0.8), (x + r * 0.7, y - r), (x + r, y), (x + r * 0.5, y + r), (x - r * 0.5, y + r), (x - r, y), (x - r * 0.7, y - r)], tension: 0.7), gold ? Hue.sunshine : PaintBox.toy.main, shade: 0.16, line: 0.9)
            line([(x, y - r * 0.7), (x + r * 0.3, y - r * 1.6)], 0.9); paint(oval(x - r * 0.45, y - r * 0.3, r * 0.2, r * 0.34), Hue.white.alpha(0.9))
        }
        shape(leafy(blob([(8, 91), (30, 85), (55, 83), (80, 86), (93, 92), (50, 95)], tension: 0.7), 6, 1.2), p.deep, shade: 0)
        let trunk = blob([(34, 92), (42, 80), (43, 66), (36, 54), (32, 44), (44, 50), (50, 38), (56, 50), (70, 42), (62, 56), (57, 66), (58, 80), (66, 92), (50, 89)], tension: 0.5)
        shape(trunk, oak.main) { paint(poly([(30, 66), (70, 63), (70, 98), (30, 98)]), Hue.white); for (x, y) in [(47, 74), (53, 80), (49, 86)] as [(CGFloat, CGFloat)] { line([(x - 2, y), (x + 3, y - 0.6)], 0.7, Hue.silver.deep) } }
        shape(oval(50, 59, 3.4, 4.4), Hue.ink.deep, shade: 0, line: 0.8)
        let crown = ([(21.5, 36, 15.5), (32, 21, 16), (52, 16.5, 14), (70, 21, 15), (79, 36, 15), (66, 42, 14), (36, 44, 14)] as [(CGFloat, CGFloat, CGFloat)]).map { oval($0, $1, $2, $2 * 0.9) }
        shape(leafy(crown.reduce(oval(50, 30, 26, 18)) { $0.union($1) }, 8, 2.2), p.main, shade: 0.06) {
            for (x, y, r) in [(24, 28, 12), (54, 10, 11), (76, 20, 10), (42, 36, 9)] as [(CGFloat, CGFloat, CGFloat)] { paint(leafy(oval(x, y, r, r * 0.75), 5, 1.4), p.pale.mixed(p.main, 0.35)) }
            for (x, y, r) in [(86, 46, 11), (14, 46, 10), (62, 48, 10)] as [(CGFloat, CGFloat, CGFloat)] { paint(leafy(oval(x, y, r, r * 0.7), 5, 1.4), p.deep) }
        }
        for i in 0..<6 { let t = CGFloat(i) / 6 + 0.08; tube([(70 - t * 10, 93 - t * 61), (80 - t * 10, 93 - t * 61)], 2.6, oak.pale, line: 0.7) }
        for x in [0, 10] as [CGFloat] { tube([(70 + x, 93), (60 + x, 32)], 2.8, Hue.straw, line: 0.8) }
        paint(leafy(oval(66, 31, 10, 6), 5, 1.4), p.main); leaves([(61, 31), (71, 32)], p.deep)
        for (x, y) in [(16, 34), (28, 20), (30, 42), (42, 26), (48, 12), (80, 26), (87, 40), (74, 12)] as [(CGFloat, CGFloat)] { apple(x, y, 4.4) }
        for (x, y) in [(56, 24), (20, 48), (77, 46)] as [(CGFloat, CGFloat)] { apple(x, y, 4.6, gold: true) }
        for x in [46, 87] as [CGFloat] { flower(x, 93, 3.4, Hue.white, petals: 5, heart: Hue.brass) }

        let spines = (0...14).map { i -> (CGFloat, CGFloat) in let a = .pi + CGFloat(i) / 14 * .pi, r: CGFloat = i.isMultiple(of: 2) ? 10.5 : 13.5; return (21 + cos(a) * r, 94 + sin(a) * r * 0.95) }
        shape(poly(spines), oak.deep, shade: 0) { for (x, y) in [(14, 90), (18, 86), (19, 91), (24, 87)] as [(CGFloat, CGFloat)] { line([(x, y + 2), (x - 1, y - 2)], 0.9, oak.pale) } }
        shape(blob([(27, 94), (26.5, 87), (31, 86), (38, 91), (36, 94)], tension: 0.5), Hue.cream, shade: 0, line: 0.9); dot(37.6, 90.8, 1.5); dot(31.6, 89, 1.1)
        shape(oval(27, 86.5, 2, 2.2), Hue.cream, shade: 0, line: 0.8)
        apple(17, 79.5, 3.8)
    }
}
