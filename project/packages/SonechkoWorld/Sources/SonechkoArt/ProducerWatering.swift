import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Watering can: green things and flowers. A spout and a handle, and in the end a palm house with both

    func wateringCan(_ tier: Int, _ rests: Bool) {
        let green = PaintBox.green, lavender = PaintBox.bloom, water = PaintBox.clay, oak = PaintBox.wood, pink = PaintBox.party, earthen: Tone = 0xD9B08C
        func drops(_ list: [(CGFloat, CGFloat)], _ k: CGFloat = 1) { for (x, y) in list { shape(blob([(x, y - 6 * k), (x + 3.4 * k, y + 1 * k), (x, y + 4.4 * k), (x - 3.4 * k, y + 1 * k)], tension: 0.7), water.main, shade: 0, line: 0.7) } }
        /// The part that stays: a spout on the left, a handle on the right. `body` fills the middle.
        func can(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, _ body: (CGPath) -> Void) {
            moved(x, y, scale: k) {
                tube([(-8, -50), (6, -73), (34, -68), (41, -42), (29, -20)], 6.4, t.deep, line: 0.9)
                tube([(-24, -16), (-38, -36), (-46, -58)], 9, t); rotated(-12, -47, -62) { shape(oval(-47, -62, 13, 7.5), t.light, shade: 0.1); for d in [-6, 0, 6] as [CGFloat] { dot(-47 + d, -62.5, 1, t.deep) } }
                body(blob([(-26, -52), (28, -52), (32, 0), (-30, 0)], tension: 0.18))
                shape(oval(1, -52, 27, 7), t.deep, shade: 0)
            }
        }
        func tin(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) { can(x, y, k, Hue.silver) { b in shape(b, Hue.silver) { paint(blob([(-22, -44), (-16, -44), (-18, -8), (-23, -8)], tension: 0.4), Hue.white); for d in [-40, -10] as [CGFloat] { line([(-40, d), (40, d)], 1, Hue.silver.deep) } } } }
        func painted(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            can(x, y, k, green.main) { b in
                shape(b, green.main)
                for (dx, dy, p) in [(-12, -30, Hue.white), (14, -34, lavender.main), (2, -13, lavender.main), (21, -12, Hue.white)] as [(CGFloat, CGFloat, Tone)] { flower(dx, dy, 9, p, petals: 5, heart: Hue.brass) }
            }
        }
        /// Nobody hurries when it rests.
        func snail(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            guard rests else { return }
            moved(x, y, scale: k) {
                shape(blob([(-14, 0), (-12, -5), (2, -5), (9, -13), (15, -12), (15, -5), (9, 0)], tension: 0.6), Hue.straw, shade: 0, line: 0.9)
                for d in [10, 15] as [CGFloat] { line([(d, -12), (d + 2, -18)], 0.9) }
                shape(oval(-2, -10, 9, 9), lavender.main, line: 0.9); outline(blob([(-2, -10), (1, -11), (0, -14), (-5, -13), (-6, -8), (-1, -5), (4, -8)], closed: false), 0.8, lavender.deep)
            }
        }
        func potted(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ kind: Int) {
            moved(x, y, scale: k) {
                switch kind {
                case 0: for a in [-150, -120, -60, -30] as [CGFloat] { leafAt(0, -14, a, 24, abs(a + 90) < 40 ? green.main : green.deep) }
                case 1: line([(0, -14), (0, -30)], 1.8, green.deep); leafAt(0, -18, -20, 11, green.main); leafAt(0, -18, 200, 11, green.main); flower(0, -35, 13, lavender.main, petals: 6, heart: Hue.brass)
                case 2: shape(wavy(0, -27, 15, 14, 8), green.main, shade: 0.12); for (a, b) in [(-6, -31), (5, -27), (-1, -21), (3, -36)] as [(CGFloat, CGFloat)] { dot(a, b, 2, pink.main) }
                default: line([(0, -14), (0, -30)], 1.8, green.deep); leafAt(0, -20, 200, 11, green.main); flower(0, -35, 12, pink.main, petals: 5, heart: Hue.brass)
                }
                pot(0, 0, 22, 17, earthen)
            }
        }
        func pane(_ p: CGPath) { shape(p, rests ? Tone(0xB9BECF, 0.9) : Tone(0xD8ECE4, 0.85), shade: 0.06) }
        func bars(_ list: [((CGFloat, CGFloat), (CGFloat, CGFloat))], _ t: Tone, _ w: CGFloat = 3.6) { for (a, b) in list { tube([a, b], w, t, line: 0.75) } }
        func blind(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { if rests { cloth(box(x, y, w, h, 1), Fabric(Hue.cream, .stripes, accent: green.pale), shade: 0.08, line: 0.8) } }
        func greenhouse() {
            pane(poly([(5, 40), (50, 4), (95, 40)])); pane(box(8, 40, 84, 48, 2))
            potted(24, 86, 0.95, 2); potted(50, 86, 1.1, 1); potted(76, 86, 0.95, 0)
            for x in [9, 37, 65] as [CGFloat] { blind(x, 41, 26, 30) }
            bars([((8, 40), (8, 88)), ((36, 40), (36, 88)), ((64, 40), (64, 88)), ((92, 40), (92, 88)), ((36, 40), (50, 4)), ((64, 40), (50, 4))], Hue.white)
            bars([((3, 41), (50, 4)), ((97, 41), (50, 4)), ((5, 41), (95, 41))], green.deep, 4.4)
            for (x, y, t) in [(12, 36, lavender.main), (24, 26, pink.main), (36, 17, lavender.main), (88, 36, lavender.main), (76, 26, pink.main), (64, 17, lavender.main)] as [(CGFloat, CGFloat, Tone)] { flower(x, y, 7, t, petals: 5, heart: Hue.brass) }
            shape(oval(50, 4, 5, 5), Hue.brass); shape(box(3, 85, 94, 9, 2), green.deep)
        }

        switch tier {
        case 1:
            rotated(34, 50, 44) {
                tube([(50, 2), (50, 22)], 13, Hue.slate); shape(box(40, 20, 20, 9, 3), Hue.brass, shade: 0.1)
                shape(poly([(41, 29), (59, 29), (82, 54), (18, 54)]), green.deep)
                shape(oval(50, 55, 33, 10), Hue.white, shade: 0.06); for (i, d) in ([-22, -11, 0, 11, 22, -15, -5, 6, 16] as [CGFloat]).enumerated() { dot(50 + d, i < 5 ? 53 : 58, 1.9) }
            }
            drops([(15, 72), (30, 82), (46, 90), (24, 92), (8, 88)], 1.25)
        case 2:
            wood(box(60, 6, 22, 88, 3), oak.pale, grain: 2, vertical: true); shape(box(57, 4, 28, 8, 3), green.main, shade: 0.1)
            shape(box(54, 28, 8, 22, 3), Hue.brass)
            tube([(56, 39), (34, 39), (25, 44), (24, 58)], 12, Hue.brass); shape(box(16, 55, 16, 6, 2), Hue.brass, shade: 0.1)
            line([(42, 34), (42, 22)], 3.4, Hue.brass.deep); shape(oval(42, 20, 15, 5.5), green.main); shape(oval(42, 19, 4, 2.4), Hue.brass, shade: 0, line: 0.8)
            drops([(24, 74)], 1.4); shape(oval(26, 91, 20, 4.6), water.main, shade: 0, line: 0.9); outline(oval(26, 91, 9, 1.8), 0.7, Hue.white)
        case 3:
            tube([(20, 38), (50, 3), (80, 38)], 3, Hue.iron, line: 0.7); tube([(40, 10), (60, 10)], 6, oak.main)
            shape(blob([(16, 38), (84, 38), (74, 92), (26, 92)], tension: 0.15), Hue.silver) { paint(box(0, 52, 100, 22, 0), green.deep) }
            for y in [52, 74] as [CGFloat] { line([(18, y), (82, y)], 0.8) }
            for x in [34, 50, 66] as [CGFloat] { flower(x, 63, 6, Hue.white, petals: 5, heart: Hue.brass) }
            shape(oval(50, 38, 34, 9), Hue.silver.shade, shade: 0); paint(oval(50, 40, 28, 6), water.main)
        case 4:
            tin(54, 92, 1); if !rests { drops([(2, 46), (10, 52), (3, 60)]) }; snail(54, 41, 1.6)
        case 5:
            shape(blob([(-4, 93), (4, 86), (18, 85), (28, 93)], tension: 0.7), Hue.walnut, shade: 0.06)
            painted(60, 92, 0.98)
            if !rests { drops([(8, 46), (16, 54), (6, 60)]) }
            for (x, h, t) in [(3, 72, pink.main), (14, 66, Hue.white), (25, 76, lavender.main)] as [(CGFloat, CGFloat, Tone)] { line([(x, 90), (x, h)], 1.8, green.deep); leafAt(x, 86, -30, 9, green.main); flower(x, h, 9, t, petals: 5, heart: Hue.brass) }
            snail(60, 42, 1.6)
        case 6, 7:
            let framed = tier == 7, top: CGFloat = framed ? 65 : 60
            if framed {
                pane(rests ? poly([(30, 50), (34, 36), (94, 36), (98, 50)]) : poly([(30, 48), (36, 8), (92, 8), (98, 48)]))
                if !rests { bars([((30, 48), (36, 8)), ((53, 48), (55, 8)), ((75, 48), (73, 8)), ((98, 48), (92, 8)), ((36, 8), (92, 8)), ((33, 28), (95, 28))], Hue.white); for (x, k) in [(42, 3), (58, 1), (72, 2), (87, 3)] as [(CGFloat, Int)] { potted(x, 60, 0.78, k) } } else { blind(34, 36, 60, 13) }
                wood(box(27, 47, 73, 18, 2), Hue.white, grain: 1); for x in [40, 63, 86] as [CGFloat] { shape(heart(x, 56, 4), green.main, shade: 0, line: 0.7) }
                painted(24, 65, 0.5)
            } else {
                painted(36, 60, 0.72); potted(70, 60, 1.15, 0); potted(90, 60, 0.95, 1)
                if rests { for (x, w, h) in [(69, 17, 47), (90, 11, 45)] as [(CGFloat, CGFloat, CGFloat)] { shape(arch(x - w, 61 - h, w * 2, h, rise: 20), Tone(0xDDEBEC, 0.72), shade: 0.08); line([(x - w * 0.6, 48), (x - w * 0.6, 61 - h + 18)], 1.6, Hue.white); shape(oval(x, 60 - h, 3.4, 3), Hue.white, shade: 0, line: 0.8) } }
            }
            for x in [8, 82] as [CGFloat] { wood(box(x, top + 8, 10, 85 - top, 1), oak.deep, grain: 0) }
            shape(blob([(28, 92), (30, 80), (40, 76), (52, 77), (60, 83), (62, 92)], tension: 0.5), oak.pale); shape(oval(45, 78, 12, 3.4), Hue.walnut, shade: 0, line: 0.8); leafAt(44, 78, -70, 12, green.main); leafAt(46, 78, -20, 10, green.main)
            wood(box(0, top, 100, 11, 2), oak.main, grain: 1)
            snail(framed ? 62 : 37, framed ? top : 23, framed ? 1.1 : 1.15)
        case 8: greenhouse(); painted(22, 94, 0.45); snail(60, 85, 1.2)
        case 9:
            planks(box(19, 40, 62, 53, 1), green.pale, 7)
            shape(box(44, 53, 25, 40, 1), lavender.main, shade: 0.08); line([(46, 90), (67, 57)], 1.6, lavender.deep); for y in [57, 89] as [CGFloat] { line([(46, y), (67, y)], 1.6, lavender.deep) }
            shape(heart(56.5, 65, 5), rests ? Hue.silver : Hue.sunshine, shade: 0, line: 0.8); knob(48.5, 75)
            window(box(25, 56, 14, 15, 1), dark: rests); line([(32, 56), (32, 71)], 0.8); shape(box(22.5, 71, 19, 7, 1.5), oak.pale, shade: 0.08, line: 0.9)
            for (x, t) in [(26, pink.main), (32, lavender.main), (38, pink.main)] as [(CGFloat, Tone)] { flower(x, 69.5, 5, t, petals: 5, heart: Hue.brass) }
            shingles(poly([(8, 46), (24, 15), (76, 15), (92, 46)]), green.deep, 10)
            for (x, y, t) in [(20, 24, green.main), (74, 17, green.main), (88, 41, green.main)] as [(CGFloat, CGFloat, Tone)] { for a in [-150, -90, -30] as [CGFloat] { leafAt(x, y, a, 12, t) } }
            for (x, y, t) in [(20, 23, lavender.main), (70, 15, Hue.white), (79, 18, lavender.main), (87, 40, lavender.main)] as [(CGFloat, CGFloat, Tone)] { flower(x, y, 6.4, t, petals: 5, heart: Hue.brass) }
            tube([(11, 93), (7, 34)], 3.8, Hue.straw, line: 0.85); line([(-3, 33), (16, 31)], 2.8, Hue.slate, smooth: false); for i in 0..<5 { let d = CGFloat(i) * 4.5; line([(-2.4 + d, 33 - d * 0.1), (-3.4 + d, 23 - d * 0.1)], 1.8, Hue.slate) }
            line([(8.4, 50), (13, 55)], 0.8, pink.deep); rotated(14, 15, 62) { shape(box(10, 55, 11, 13, 1.5), Hue.white, shade: 0, line: 0.8); shape(heart(15.5, 61.6, 3), pink.main, shade: 0, line: 0.5) }
            snail(46, 14, 1.15)
        case 10:
            for (a, t) in [(-154, green.main), (-26, green.main)] as [(CGFloat, Tone)] { leafAt(50, 44, a, 52, t) }
            tube([(50, 50), (51, 34), (48, 18)], 6, green.deep, line: 0.9)
            shape(blob([(48, -8), (58, 2), (57, 15), (48, 22), (39, 15), (38, 2)], tension: 0.8), lavender.main, shade: 0.1); for s in [-1, 1] as [CGFloat] { line([(48 + s * 4, 18), (48 + s * 3, 4)], 0.8, lavender.deep); leafAt(48, 22, s > 0 ? -58 : -122, 13, green.deep) }
            shape(blob([(17, 56), (83, 56), (73, 93), (27, 93)], tension: 0.15), green.main)
            for (x, y, t) in [(28, 67, Hue.white), (75, 68, lavender.main), (33, 83, lavender.main), (70, 84, Hue.white)] as [(CGFloat, CGFloat, Tone)] { flower(x, y, 6.6, t, petals: 5, heart: Hue.brass) }
            shape(arch(40, 64, 20, 30), lavender.main); window(oval(50, 74, 4.2, 4.2), dark: rests); knob(56, 83)
            shape(box(12, 44, 76, 15, 4), green.deep, shade: 0.1)
            for (x, k) in [(6, 1.0), (92, 1.0), (79, 0.86)] as [(CGFloat, CGFloat)] { moved(x, 95, scale: k) { line([(0, -10), (0, -18)], 1.8, green.deep); for a in [205, -25] as [CGFloat] { leafAt(0, -17, a, 10, green.main) }; pot(0, 0, 14, 12, earthen) } }
            if !rests { drops([(88, 22), (94, 32)], 1.1) }
            snail(26, 44, 1.2)
        default:
            func palm(_ x: CGFloat, _ y: CGFloat) {
                tube([(x - 1, 41), (x + 2, 30), (x, y)], 6, oak.pale)
                for (dx, dy, t) in [(-8, -16, green.deep), (10, -16, green.deep), (-22, -7, green.main), (23, -7, green.main), (-24, 9, green.main), (25, 9, green.main), (1, -20, green.main)] as [(CGFloat, CGFloat, Tone)] {
                    shape(blob([(x, y), (x + dx * 0.5 - dy * 0.12, y + dy * 0.5 - 7), (x + dx, y + dy), (x + dx * 0.5 + dy * 0.1, y + dy * 0.5 + 1)], tension: 0.8), t, shade: 0.12, line: 0.85)
                }
            }
            if !rests { for (x, l) in [(4, 32), (10, 40), (16, 36)] as [(CGFloat, CGFloat)] { line([(x + 1, 34), (x - 1, 34 + l)], 2, water.main) }; drops([(2, 58), (15, 56), (8, 68)]) }
            can(59, 92, 1, green.deep) { b in
                pane(b)
                clipped(b) {
                    shape(blob([(-30, 2), (-26, -24), (-8, -34), (8, -24), (12, 2)], tension: 0.7), green.main); for (a, d) in [(-18, -20), (-6, -26), (2, -14), (-14, -8)] as [(CGFloat, CGFloat)] { flower(a, d, 6, pink.main, petals: 5, heart: Hue.brass) }
                    for a in [-120, -85, -50] as [CGFloat] { leafAt(22, 0, a, 34, green.deep) }
                    if rests { blind(-28, -52, 60, 30) }
                }
                bars([((-12, -52), (-13, 0)), ((14, -52), (15, 0)), ((-28, -26), (30, -26))], Hue.white, 3.2); outline(b, 1.6, green.deep); outline(b, 0.8)
                shape(blob([(-9, 1), (-9, -18), (1, -26), (11, -18), (11, 1)], tension: 0.45), green.deep); window(oval(1, -14, 4.4, 4.4), dark: rests); dot(7, -7, 1.6, Hue.brass)
            }
            palm(56, 17)
            for (x, y, t) in [(79, 19, pink.main), (89, 25, lavender.main), (96, 37, pink.main), (96, 52, lavender.main), (90, 66, pink.main)] as [(CGFloat, CGFloat, Tone)] { flower(x, y, 7, t, petals: 5, heart: Hue.brass) }
            shape(blob([(1, 94), (5, 85), (18, 83), (30, 94)], tension: 0.7), Hue.walnut, shade: 0.06)
            for (x, h, t) in [(7, 77, pink.main), (15, 72, Hue.white), (23, 79, lavender.main)] as [(CGFloat, CGFloat, Tone)] { line([(x, 92), (x, h)], 1.8, green.deep); flower(x, h, 8, t, petals: 5, heart: Hue.brass) }
            snail(42, 93, 1.15)
        }
    }
}
