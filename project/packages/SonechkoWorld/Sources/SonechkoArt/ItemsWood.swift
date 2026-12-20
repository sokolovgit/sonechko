import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Wood: straight edges, air between the legs

    func woodItem(_ tier: Int) {
        let p = PaintBox.wood
        func leg(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, lean: CGFloat = 0, w: CGFloat = 7, _ t: Tone? = nil) {
            wood(poly([(x, y), (x + w, y), (x + w - 1 + lean, y + h), (x + 1 + lean, y + h)]), t ?? p.main, grain: 0)
        }
        func handle(_ x: CGFloat, _ y: CGFloat) { shape(oval(x, y, 2.4, 2.4), Hue.brass, shade: 0, line: 0.6) }

        switch tier {
        case 1:
            // One long curl that the plane has left on the chip.
            let curl = (0...30).map { i -> (CGFloat, CGFloat) in let t = CGFloat(i) / 30, a = 1.9 - t * 11.4, r = 27 - t * 19; return (54 + cos(a) * r, 35 + sin(a) * r * 0.94) }
            tube([(30, 72), (46, 66)] + curl, 11, p.pale)
            line([(30, 72), (46, 66)] + curl.dropLast(3), 0.6, p.deep)
            shape(poly([(5, 78), (22, 65), (40, 67), (60, 61), (84, 64), (95, 73), (95, 81), (80, 91), (56, 87), (30, 94), (8, 87)]), p.deep, shade: 0)
            wood(poly([(5, 78), (22, 65), (40, 67), (60, 61), (84, 64), (95, 73), (78, 82), (54, 79), (29, 86)]), p.main, grain: 0, shade: 0)
            for l in [[(18, 76), (36, 74), (58, 69), (84, 71)], [(32, 80), (54, 74), (74, 76)]] as [[(CGFloat, CGFloat)]] { line(l, 0.7, p.deep) }
        case 2:
            shape(poly([(12, 52), (40, 38), (90, 44), (62, 60)]), p.pale, shade: 0)
            shape(poly([(62, 60), (90, 44), (90, 74), (62, 92)]), Hue.straw, shade: 0.06) {
                for k in [1, 0.68, 0.36] as [CGFloat] { outline(blob([(76, 68 - 17 * k), (76 + 11 * k, 62 - 8 * k), (76 + 11 * k, 66 + 8 * k), (76, 69 + 15 * k), (76 - 11 * k, 73 + 8 * k), (76 - 11 * k, 72 - 8 * k)], tension: 0.8), 0.6, p.pale) }
            }
            wood(poly([(12, 52), (62, 60), (62, 92), (12, 82)]), p.main, grain: 2)
            line([(26, 66), (38, 79)], 1.2, Hue.straw)
            line([(38, 68), (26, 77)], 1.2, Hue.straw)
            line([(50, 49), (49, 36), (43, 24)], 2.2, Hue.slate)
            line([(37, 27), (49, 20)], 2.6, Hue.slate)
        case 3:
            /// Along the board, from the near end to the far one, and across it.
            func at(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) { (5 + u * 60 + v * (30 - u * 3), 66 - u * 46 + v * (12 - u * 2)) }
            shape(poly([at(0, 1), at(1, 1), (at(1, 1).0, at(1, 1).1 + 9), (35, 90)]), p.deep, shade: 0)
            shape(poly([at(0, 0), at(1, 0), at(1, 1), at(0, 1)]), p.main, shade: 0) {
                for v in [0.2, 0.42, 0.8] as [CGFloat] { line((0...10).map { at(CGFloat($0) / 10, v + 0.07 * sin(CGFloat($0) * 1.3 + v * 9)) }, 0.75, p.deep) }
                for (u, v) in [(0.3, 0.58), (0.74, 0.5)] as [(CGFloat, CGFloat)] { let (x, y) = at(u, v); rotated(-34, x, y) { paint(oval(x, y, 10, 4.6), p.pale); outline(oval(x, y, 8, 3.6), 0.6, p.deep); shape(oval(x, y, 4.6, 2.2), p.deep, shade: 0, line: 0.6) } }
            }
            shape(poly([at(0, 0), at(0, 1), (35, 90), (5, 78)]), Hue.straw, shade: 0.06) { for r in [8, 14, 20, 27] as [CGFloat] { outline(oval(20, 98, r, r * 0.86), 0.7, p.pale) } }
        case 4:
            leg(45, 48, 34, w: 8, p.deep)
            leg(24, 48, 42, lean: -6, w: 8)
            leg(68, 48, 42, lean: 6, w: 8)
            line([(27, 74), (73, 74)], 1.8, p.deep)
            wood(blob([(16, 38), (84, 38), (84, 46), (70, 53), (50, 55), (30, 53), (16, 46)], tension: 0.4), p.main, grain: 0)
            shape(oval(50, 38, 32, 9.5), Hue.cream, shade: 0) { for k in [0.72, 0.44, 0.18] as [CGFloat] { outline(oval(48, 38, 34 * k, 10.5 * k), 0.6, p.pale) } }
        case 5:
            leg(25, 64, 28, lean: -2, w: 10)
            leg(65, 64, 28, lean: 2, w: 10)
            line([(30, 78), (70, 78)], 2, p.deep)
            for x in [25, 66] as [CGFloat] { wood(box(x, 8, 10, 56, 3), p.main, grain: 0) }
            for (y, h) in [(12, 13), (29, 10), (43, 10)] as [(CGFloat, CGFloat)] { wood(box(32, y, 37, h, 3), p.main, grain: 0) }
            shape(heart(45, 18.5, 4), Hue.cream, shade: 0, line: 0.6)
            wood(box(19, 60, 62, 9, 3), p.main, grain: 0)
            shape(blob([(22, 54), (50, 52), (78, 54), (80, 60), (50, 63), (20, 60)]), Hue.cream) { for x in stride(from: CGFloat(22), to: 84, by: 10) { paint(box(x, 50, 4, 24, 0), Hue.straw) } }
            let knitwear = PaintBox.wool
            shape(blob([(79, 10), (87, 15), (90, 32), (88, 44), (81, 44), (82, 28)], tension: 0.5), knitwear.main)
            shape(box(79.5, 39, 10, 7, 2), Hue.cream, shade: 0, line: 0.8)
            shape(blob([(57, 8), (66, 3), (78, 5), (84, 14), (83, 41), (70, 44), (59, 41), (58, 20)], tension: 0.5), knitwear.main) { for y in [17, 29] as [CGFloat] { line([(50, y + 1), (90, y)], 1.4, Hue.cream) } }
        case 6:
            wood(blob([(18, 58), (18, 26), (32, 16), (50, 11), (68, 16), (82, 26), (82, 58)], tension: 0.35), p.main, grain: 0)
            outline(blob([(25, 56), (25, 30), (37, 22), (50, 18), (63, 22), (75, 30), (75, 56)], tension: 0.35), 0.6, p.deep)
            shape(heart(50, 27, 4.6), Hue.cream, shade: 0, line: 0.7)
            for x in [36, 64] as [CGFloat] { shape(blob([(x - 12, 38), (x, 35), (x + 12, 38), (x + 13, 49), (x, 51), (x - 13, 49)]), Hue.white, shade: 0.12) }
            shape(blob([(21, 47), (50, 45), (79, 47), (90, 76), (10, 76)], tension: 0.2), Hue.cream, shade: 0.05) {
                for k in -3...3 { let x = CGFloat(k); paint(poly([(50 + x * 10 - 2, 44), (50 + x * 10 + 2, 44), (50 + x * 14 + 3, 78), (50 + x * 14 - 3, 78)]), Hue.straw) }
                paint(poly([(10, 44), (90, 44), (90, 52), (10, 52)]), Hue.white)
                line([(16, 52.5), (84, 52.5)], 0.6)
            }
            wood(box(8, 70, 84, 17, 2), p.main, grain: 0)
            for x in [5, 86] as [CGFloat] { wood(box(x, 60, 9, 32, 2), p.deep, grain: 0); shape(oval(x + 4.5, 56, 5.2, 5.2), p.main) }
        case 7:
            for (x, l) in [(13, -3), (79, 3)] as [(CGFloat, CGFloat)] { leg(x, 52, 40, lean: l, w: 8) }
            wood(box(15, 50, 70, 13, 2), p.deep, grain: 0)
            wood(box(4, 41, 92, 11, 5), p.main, grain: 1)
            shape(poly([(36, 41), (62, 41), (63, 63), (49.5, 71), (35, 63)]), Hue.white, shade: 0.06) {
                for x in stride(from: CGFloat(38), to: 64, by: 6) { paint(poly([(x, 52), (x + 3, 56), (x, 60), (x - 3, 56)]), PaintBox.toy.main) }
            }
            shape(blob([(42, 41), (39, 31), (43, 24), (55, 24), (59, 31), (56, 41)], tension: 0.5), Hue.cream)
            for (x, y, a) in [(45, 12, -12), (51, 8, 0), (57, 13, 14)] as [(CGFloat, CGFloat, CGFloat)] { line([(49 + a * 0.2, 24), (x, y)], 0.8, PaintBox.green.deep); shape(oval(x, y, 4.4, 4.4), PaintBox.bloom.main, shade: 0.1, line: 0.7); dot(x, y, 1.3, Hue.brass) }
            shape(box(72, 29, 13, 12, 3), PaintBox.clay.main, line: 0.8)
            outline(oval(87, 35, 3.6, 3.8), 1.2)
        case 8:
            leg(14, 80, 12); leg(79, 80, 12)
            wood(box(8, 40, 84, 43, 3), p.main, grain: 0)
            shape(box(13, 46, 25, 32, 2), p.deep, shade: 0)
            shape(box(17, 50, 17, 24, 2), PaintBox.clay.pale, shade: 0.1, line: 0.7)
            shape(box(62, 46, 25, 32, 1), p.deep, shade: 0)
            line([(62, 62), (87, 62)], 1, p.pale)
            for y in [56, 72] as [CGFloat] { for x in [68, 75, 82] as [CGFloat] { shape(oval(x, y, 3.2, 4.6), Hue.white, shade: 0, line: 0.5) } }
            shape(poly([(87, 45), (97, 49), (97, 83), (87, 79)]), p.pale, shade: 0)
            for y in [46, 57, 68] as [CGFloat] { wood(box(42, y, 16, 10, 2), Hue.straw, grain: 0); handle(50, y + 5) }
            handle(35.8, 62)
            wood(box(4, 33, 92, 9, 3), p.main, grain: 1)
            outline(oval(33, 23, 4, 4.4), 1.3)
            shape(blob([(16, 33), (14, 24), (18, 14), (30, 14), (33, 24), (30, 33)], tension: 0.5), Hue.cream) { paint(box(8, 20, 34, 5, 0), PaintBox.clay.main) }
            shape(box(62, 18, 20, 15, 2), Hue.brass); shape(box(65, 21, 14, 9, 1), Hue.white, shade: 0, line: 0.5)
        case 9:
            for x in [25, 75] as [CGFloat] { shape(oval(x, 91, 6, 4.5), p.deep, shade: 0) }
            wood(box(18, 14, 64, 75, 3), p.main, grain: 0)
            wood(blob([(13, 18), (15, 11), (35, 11), (50, 3), (65, 11), (85, 11), (87, 18)], tension: 0.35), p.deep, grain: 0)
            shape(oval(50, 12, 4, 3.4), Hue.brass, shade: 0, line: 0.7)
            for x in [22, 51] as [CGFloat] {
                wood(box(x, 23, 27, 61, 2), p.pale, grain: 0)
                shape(blob([(x + 4.5, 77), (x + 4.5, 36), (x + 13.5, 29), (x + 22.5, 36), (x + 22.5, 77)], tension: 0.35), Hue.cream, shade: 0.08, line: 0.7)
                let m = x + 13.5
                line([(m, 72), (m + 1, 58), (m, 44)], 0.9, PaintBox.green.deep)
                for (dy, s) in [(64, 1), (58, -1)] as [(CGFloat, CGFloat)] { leafAt(m, dy, s > 0 ? -30 : 210, 8, PaintBox.green.main) }
                flower(m, 42, 7, PaintBox.toy.main, petals: 5, heart: Hue.brass)
            }
            handle(46.5, 54); handle(53.5, 54)
            // Somebody's striped sleeve is caught in the door.
            let sleeve = blob([(49, 61), (51, 60), (64, 70), (74, 82), (64, 92), (54, 80)], tension: 0.35)
            shape(sleeve, PaintBox.cloth.main, shade: 0.12) { for d in [0, 9, 18, 27] as [CGFloat] { line([(45 + d, 74 + d * 0.5), (63 + d, 58 + d * 0.8)], 2.4, Hue.white) } }
            rotated(-43, 71, 89) { shape(box(62.5, 85, 17, 9, 2), Hue.white, shade: 0.1); dot(66.5, 89.5, 1.7, PaintBox.toy.main) }
        case 10: fourPosterBed()
        case 11: windingStaircase()
        default: treeHouse()
        }
    }

    private func fourPosterBed() {
        let p = PaintBox.wood
        func post(_ x: CGFloat) {
            wood(blob([(x - 2.6, 22), (x + 2.6, 22), (x + 2.6, 50), (x + 5, 59), (x + 2.6, 66), (x + 5, 70), (x + 5, 94), (x - 5, 94), (x - 5, 70), (x - 2.6, 66), (x - 5, 59), (x - 2.6, 50)], tension: 0.3), p.main, grain: 0)
            line([(x - 4, 66), (x + 4, 66)], 0.8)
        }
        func curtain(_ side: CGFloat) {
            func at(_ dx: CGFloat, _ y: CGFloat) -> (CGFloat, CGFloat) { (48 + side * dx, y) }
            shape(blob([at(43, 24), at(17, 24), at(22, 35), at(34, 49), at(31, 60), at(35, 72), at(43, 72), at(40, 50)], tension: 0.45), Hue.cream, shade: 0.12) {
                for d in [36, 28] as [CGFloat] { line([at(d, 26), at(38, 48)], 0.6, Hue.straw.deep) }
            }
            tube([at(42, 49), at(33, 50)], 4, Hue.brass, line: 0.8)
        }
        func slipper(_ x: CGFloat, _ y: CGFloat) {
            shape(blob([(x - 7, y + 2), (x - 6, y - 3), (x, y - 5), (x + 6, y - 1), (x + 6, y + 3)], tension: 0.6), PaintBox.cloth.main, shade: 0.1, line: 0.9)
            shape(oval(x - 1, y - 4.5, 2.4, 2.2), Hue.white, shade: 0, line: 0.7)
        }

        wood(blob([(12, 80), (12, 45), (17, 37), (23, 37), (27, 45), (27, 80)], tension: 0.5), p.deep, grain: 0)
        rotated(-24, 32, 52) { shape(blob([(20, 46), (32, 44), (44, 46), (45, 53), (43, 60), (32, 61), (21, 60), (19, 53)], tension: 0.8), Hue.white, shade: 0.12) }
        shape(box(16, 61, 70, 18, 3), Hue.white, shade: 0.08)
        shape(blob([(40, 60), (54, 55), (74, 55), (86, 60), (88, 80), (78, 77), (68, 81), (58, 77), (48, 81), (38, 78)], tension: 0.5), PaintBox.wool.main) {
            for (x, y) in [(56, 63), (69, 62), (81, 65), (52, 73), (63, 71), (75, 73)] as [(CGFloat, CGFloat)] { star(x, y, 3.8, Hue.cream, line: 0) }
        }
        shape(poly([(39, 60), (45, 57.5), (44, 80), (37, 78)]), Hue.cream, shade: 0.08)
        wood(box(10, 78, 76, 9, 2), p.main, grain: 1)
        curtain(-1); curtain(1)
        post(8); post(88)
        for i in 0..<7 { let x = 13 + CGFloat(i) * 10; shape(blob([(x, 22), (x + 10, 22), (x + 10, 28), (x + 5, 33), (x, 28)], tension: 0.4), PaintBox.wool.main, shade: 0.06, line: 0.8) }
        wood(blob([(16, 16), (26, 14), (34, 7), (48, 4), (62, 7), (70, 14), (80, 16)], tension: 0.4), p.deep, grain: 0)
        star(48, 10.2, 5.2, Hue.brass, line: 0.8)
        wood(box(3, 14, 90, 10, 3), p.main, grain: 1)
        shape(oval(8, 10.5, 4, 4), p.pale)
        shape(blob([(79, 11), (82, 3), (89, 3), (94, 10), (94, 20), (90, 13)], tension: 0.7), PaintBox.toy.main) { for x in [83.5, 90] as [CGFloat] { line([(x + 1, 0), (x, 16)], 1.8, Hue.cream) } }
        shape(box(78, 10, 13, 5.5, 2), Hue.white, shade: 0, line: 0.8)
        shape(oval(92.5, 21, 2.8, 2.8), Hue.white, shade: 0, line: 0.8)
        slipper(38, 93); slipper(54, 94)
    }

    private func windingStaircase() {
        let p = PaintBox.wood, n = 9, high: CGFloat = 6.7, wide = 2 * CGFloat.pi / 10
        func turn(_ step: CGFloat) -> CGFloat { 2.1 - step * wide }
        /// On step `i`, `k` of the way along it and `out` of the way from the post to the rim.
        func on(_ i: Int, _ k: CGFloat, out: CGFloat = 1, down: CGFloat = 0) -> (CGFloat, CGFloat) {
            let a = turn(CGFloat(i) + k)
            return (50 + cos(a) * 39 * out, 75.5 - CGFloat(i) * high + sin(a) * 14 * out + down)
        }
        func tread(_ i: Int) {
            let along: [CGFloat] = [0, 0.25, 0.5, 0.75, 1.04], thick: CGFloat = 5, rim = along.map { on(i, $0) }
            func side(_ k: CGFloat, _ deep: CGFloat) {
                shape(poly([on(i, k, out: 0), on(i, k), on(i, k, down: deep), on(i, k, out: 0, down: deep)]), p.deep, shade: 0, line: 0.8)
                paint(poly([on(i, k, out: 0.4), on(i, k, out: 0.78), on(i, k, out: 0.78, down: deep), on(i, k, out: 0.4, down: deep)]), PaintBox.toy.deep)
            }
            if cos(turn(CGFloat(i))) > 0.05 { side(0, high) }
            if cos(turn(CGFloat(i) + 1)) < -0.05 { side(1.04, thick) }
            if sin(turn(CGFloat(i) + 0.5)) > 0 { shape(poly(rim + along.reversed().map { on(i, $0, down: thick) }), p.main, shade: 0, line: 0.8) }
            let top = poly([on(i, 0, out: 0)] + rim)
            shape(top, p.pale, shade: 0, line: 0) { paint(poly(along.map { on(i, $0, out: 0.78) } + along.reversed().map { on(i, $0, out: 0.4) }), PaintBox.toy.main) }
            outline(top, 0.8)
            line([on(i, 0.5), on(i, 0.5, down: -14)], 1.3, p.deep)
        }
        func depth(_ i: Int) -> CGFloat { sin(turn(CGFloat(i) + 0.5)) }
        func rail(_ steps: ClosedRange<Int>) { tube(steps.flatMap { i in [0, 0.5].map { on(i, $0, down: -15 - $0 * high) } }, 3.6, Hue.brass, line: 0.9) }
        let order = (0..<n).sorted { depth($0) < depth($1) }
        for i in order where depth(i) < 0 { tread(i) }
        rail(0...8)
        wood(box(46.5, 8, 7, 74, 2), p.deep, grain: 0)
        shape(oval(50, 6.5, 4.4, 4.4), Hue.brass)
        for i in order where depth(i) >= 0 { tread(i) }
        // The last step turns into a landing that rests on the post.
        tube([(48, 46), (36, 40), (27, 29)], 4, p.deep, line: 0.9)
        let edge = stride(from: CGFloat(0), through: 1.75, by: 0.25).map { on(n - 1, $0) }, floor = [(47, 13), (47, 24)] as [(CGFloat, CGFloat)]
        shape(poly(edge + [floor[1]] + [(floor[1].0, floor[1].1 + 6)] + edge.reversed().map { ($0.0, $0.1 + 6) }), p.main, shade: 0)
        shape(poly([floor[0]] + edge + [floor[1]]), p.pale, shade: 0)
        rail(0...2)
        wood(box(28, 68, 6.5, 24, 1.5), p.main, grain: 0)
        tube([(22, 64), (27, 66), (36, 66)], 4.6, Hue.cream, line: 0.9)
        for d in [0, 3.4] as [CGFloat] { line([(20.5 + d, 63), (18 + d, 57)], 0.8) }
        shape(oval(33, 60, 7, 6.6), Hue.brass, shade: 0.12)
        line([(30, 63), (28.6, 59), (32, 55.8), (36.4, 58), (35.8, 62), (32.6, 62.6), (31.8, 60), (33.6, 59.2)], 0.8)
    }

    private func treeHouse() {
        let p = PaintBox.wood
        let crown = ([(21, 39, 18), (30, 20, 15), (52, 15, 14), (72, 20, 15), (80, 39, 17), (11, 53, 8), (89, 53, 7), (50, 40, 26)] as [(CGFloat, CGFloat, CGFloat)]).map { wavy($0, $1, $2, $2 * 0.94, 8, dip: 0.88) }
        shape(crown.dropFirst().reduce(crown[0]) { $0.union($1) }, 0x97995A, shade: 0.06) {
            for (x, y, r, t) in [(84, 48, 15, 0x7F8A52), (15, 50, 13, 0x7F8A52), (24, 32, 12, 0xC8B95A), (35, 15, 10, 0xD9C56E), (56, 9, 10, 0xD9C56E), (77, 22, 11, 0xC8B95A), (86, 36, 8, 0xC98A3C), (10, 42, 6, 0xC98A3C), (67, 12, 6, 0xC98A3C)] as [(CGFloat, CGFloat, CGFloat, Tone)] { paint(wavy(x, y, r, r * 0.9, 7, dip: 0.86), t) }
            for (x, y) in [(17, 31), (27, 24), (33, 11), (45, 8), (60, 9), (74, 15), (82, 25), (88, 36), (12, 45), (90, 49), (24, 42), (77, 42)] as [(CGFloat, CGFloat)] { line([(x - 3, y + 1.6), (x, y - 1.6), (x + 3, y + 1.6)], 0.8, Hue.ink.alpha(0.7)) }
        }
        wood(blob([(33, 95), (41, 85), (43, 72), (38, 62), (62, 62), (58, 72), (59, 85), (67, 95), (50, 92)], tension: 0.4), p.deep, grain: 0)
        for s in [-1, 1] as [CGFloat] { tube([(50 + s * 24, 66), (50 + s * 8, 79)], 4, p.deep, line: 0.9) }
        for x in [72, 81] as [CGFloat] { line([(x, 64), (x + 1, 95)], 1.2, Hue.straw.deep) }
        for y in [70, 76.5, 83, 89.5] as [CGFloat] { wood(box(69.5, y, 14.5, 3.4, 1), p.pale, grain: 0) }
        line([(22, 65), (21, 74), (22.5, 82)], 0.9)
        shape(box(18.6, 81, 8, 8.5, 1.5), Hue.silver, shade: 0.16, line: 0.9); paint(box(19.4, 83.6, 6.4, 3, 0), PaintBox.toy.main)

        rotated(-2, 48, 60) {
            shape(box(62, 18, 7, 14, 1), p.pale, line: 0.9)
            wood(box(27, 38, 43, 23, 1), p.main, grain: 0)
            for y in [44, 50, 56] as [CGFloat] { line([(27, y), (70, y)], 0.6, p.deep) }
            shape(blob([(32, 61), (32, 49), (38.5, 43), (45, 49), (45, 61)], tension: 0.4), p.pale)
            shape(box(34.5, 50, 8, 4.6, 1), Hue.ink.deep, shade: 0, line: 0.6); for x in [36.8, 40.4] as [CGFloat] { dot(x, 52.4, 1.3, Hue.white) }
            shape(box(51, 45, 14, 11, 1.5), Hue.sunshine, shade: 0); line([(58, 45), (58, 56)], 0.8); line([(51, 50.5), (65, 50.5)], 0.8)
            shape(poly([(17, 42), (26, 32), (48, 16), (71, 32), (81, 42)]), p.deep, shade: 0.06) { for r in 0..<4 { for c in 0..<9 { outline(oval(12 + CGFloat(c) * 9 + CGFloat(r % 2) * 4.5, 18 + CGFloat(r) * 7, 4.5, 4.2), 0.5, p.pale.alpha(0.7)) } } }
            shape(oval(48, 31, 4.8, 4.8), Hue.sunshine, shade: 0, line: 0.9); line([(48, 26.4), (48, 35.6)], 0.6); line([(43.4, 31), (52.6, 31)], 0.6)
            line([(48, 17), (48, 8)], 1.3); star(48, 7, 5.4, Hue.brass, line: 0.9)
        }
        wood(box(12, 60, 76, 6.5, 2), p.pale, grain: 1)
        for (a, b) in [(14, 27), (69, 86)] as [(CGFloat, CGFloat)] { for x in stride(from: a, through: b, by: (b - a) / 2) { line([(x, 60), (x, 52)], 1.4, p.deep) }; line([(a - 1, 52), (b + 1, 52)], 1.6, p.deep) }
    }

    func pencil(_ x: CGFloat, _ y: CGFloat, _ long: CGFloat) {
        shape(poly([(x, y - 3), (x + long, y - 3), (x + long + 9, y), (x + long, y + 3), (x, y + 3)]), Hue.brass, shade: 0.2, line: 0.8)
        paint(poly([(x + long, y - 2.4), (x + long + 8, y), (x + long, y + 2.4)]), Hue.cream)
        dot(x + long + 7.5, y, 1.1)
        shape(box(x - 5, y - 3.2, 6, 6.4, 2), PaintBox.cloth.deep, shade: 0, line: 0.7)
    }
}
