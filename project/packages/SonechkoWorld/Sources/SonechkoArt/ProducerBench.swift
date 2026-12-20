import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Workbench: wood and toys. A table on legs, and in the end a mill on the same legs in a stream

    func workbench(_ tier: Int, _ rests: Bool) {
        let oak = PaintBox.wood, red = PaintBox.toy, canvas = Fabric(Hue.cream, .stripes, accent: Hue.straw.shade)
        func saw(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ turn: CGFloat) {
            moved(x, y, scale: k) {
                rotated(turn, 0, 0) {
                    let teeth = (0...14).map { i -> (CGFloat, CGFloat) in let d = CGFloat(i); return (62 - d * 4.4, (i.isMultiple(of: 2) ? 5 : 9) + d * 0.5) }
                    shape(poly([(0, -13), (62, -6)] + teeth), Hue.silver, shade: 0.12)
                    shape(blob([(6, -15), (4, 13), (-8, 17), (-20, 13), (-25, 2), (-22, -11), (-10, -18)], tension: 0.6), red.main)
                    shape(blob([(-5, -8), (-6, 7), (-14, 8), (-17, 0), (-14, -8)], tension: 0.7), red.deep.deep, shade: 0, line: 0.8)
                }
            }
        }
        /// Standing on its head at (x, y).
        func mallet(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ lean: CGFloat) {
            moved(x, y, scale: k) {
                rotated(lean, 0, -8) { tube([(0, -10), (0, -40)], 5, oak.pale, line: 0.9) }
                wood(box(-17, -17, 34, 17, 4), oak.main, grain: 1); for d in [-17, 10] as [CGFloat] { shape(box(d, -17, 7, 17, 3), red.main, shade: 0.1, line: 0.9) }
            }
        }
        func hammer(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) { tube([(0, 2), (0, 30)], 4.4, oak.pale, line: 0.8); shape(blob([(-13, -5), (8, -6), (13, -1), (13, 4), (-13, 4)], tension: 0.3), Hue.slate, line: 0.9) }
        }
        func brush(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) { tube([(0, 14), (0, 30)], 5, Hue.brass, line: 0.8); shape(box(-7, 8, 14, 7, 1), Hue.slate.light, shade: 0, line: 0.8); shape(blob([(-7, 8), (7, 8), (8, -5), (0, -9), (-8, -5)], tension: 0.5), red.main, line: 0.8) }
        }
        /// The rocking horse in the making, its rockers at (x, y).
        func horse(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) { moved(x - 50 * k, y - 91 * k, scale: k) { toyItem(7) } }
        func table(_ top: CGFloat, drawers: Int = 0) {
            for x in [12, 77] as [CGFloat] { wood(box(x, top + 8, 12, 84 - top, 1), oak.deep, grain: 0) }
            wood(box(20, 79, 60, 6, 1), oak.deep, grain: 0)
            for i in 0..<drawers { shape(box(27 + CGFloat(i) * 24, top + 11, 22, 14, 2), Hue.straw, shade: 0.1, line: 0.8); knob(38 + CGFloat(i) * 24, top + 18) }
            wood(box(3, top, 94, 12, 3), oak.main, grain: 1)
        }
        /// Two oak jaws at the front of a table whose top is at `y`, with a board between them. The screw points at us, its handle is red.
        func vice(_ x: CGFloat, _ y: CGFloat) {
            if !rests {
                wood(box(x - 13, y - 47, 26, 60, 2), Hue.straw, grain: 2, vertical: true)
                outline(heart(x, y - 29, 7.5), 1.1, red.main)
            }
            wood(box(x - 22, y - 3, 44, 32, 4), oak.pale, grain: 2)
            for s in [-1, 1] as [CGFloat] { dot(x + s * 17, y + 3, 1.4, oak.deep) }
            shape(oval(x, y + 14, 9, 9), Hue.silver); shape(oval(x, y + 14, 5.4, 5.4), Hue.slate.light, shade: 0, line: 0.8)
            tube([(x - 17, y + 25), (x + 17, y + 3)], 4.6, red.main)
            for s in [-1, 1] as [CGFloat] { shape(oval(x + s * 17.5, y + 14 - s * 11.3, 4.4, 4.4), red.main, shade: 0.1) }
        }
        /// A plane with a curl of wood coming out of it.
        func plane(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) {
                tube([(-4, -12), (-12, -22), (-24, -18), (-24, -7), (-15, -8)], 5, Hue.straw, line: 0.9)
                wood(blob([(-18, 0), (-18, -11), (14, -11), (20, -7), (20, 0)], tension: 0.2), oak.pale, grain: 1)
                shape(poly([(-5, -10), (3, -10), (8, -21), (2, -23)]), Hue.silver, shade: 0, line: 0.9); shape(oval(13, -14, 4.4, 4.4), red.main)
            }
        }
        /// The end of a trunk with its rings.
        func log(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            shape(oval(x, y, r, r), oak.deep, shade: 0); shape(oval(x, y, r * 0.8, r * 0.8), Hue.straw, shade: 0.1, line: 0.6)
            for k in [0.5, 0.2] as [CGFloat] { outline(oval(x - r * 0.06, y, r * k, r * k), 0.6, oak.pale) }
        }
        func shed() {
            planks(box(11, 36, 78, 50, 1), Hue.straw, 7)
            if !rests {
                glow(50, 50, 34, Hue.sunshine, 0.75); line([(50, 36), (50, 45)], 1); shape(blob([(45, 45), (55, 45), (60, 54), (40, 54)], tension: 0.2), red.main, shade: 0.1, line: 0.9)
                saw(27, 51, 0.42, 72)
            }
            for x in [6, 86] as [CGFloat] { wood(box(x, 36, 9, 57, 1), oak.deep, grain: 0) }
            for x in [21, 69] as [CGFloat] { wood(box(x, 72, 10, 20, 1), oak.deep, grain: 0) }
            horse(60, 69, 0.4); wood(box(12, 66, 76, 10, 2), oak.main, grain: 1)
            if rests { for x in [14, 50] as [CGFloat] { planks(box(x, 40, 36, 52, 1), oak.pale, 3); shape(heart(x + 18, 60, 5), oak.deep, shade: 0, line: 0.8) }; knob(46, 68); knob(54, 68) }
            shingles(poly([(-1, 42), (50, 4), (101, 42)]), red.main, 9)
            tube([(0, 42), (50, 5), (100, 42)], 5.5, Hue.cream)
            window(oval(50, 27, 7.5, 7.5), dark: rests); line([(50, 19.5), (50, 34.5)], 0.8); line([(42.5, 27), (57.5, 27)], 0.8)
        }
        /// A log lying away from us, its end at (x, y).
        func trunk(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            let back = CGPoint(x: r * 2.2, y: -r * 0.75), side = path { p in
                p.move(to: CGPoint(x: x - r * 0.3, y: y - r * 0.95)); p.addLine(to: CGPoint(x: x - r * 0.3 + back.x, y: y - r * 0.95 + back.y))
                p.addQuadCurve(to: CGPoint(x: x + r * 0.3 + back.x, y: y + r * 0.95 + back.y), control: CGPoint(x: x + r * 1.9 + back.x, y: y - r * 0.2 + back.y))
                p.addLine(to: CGPoint(x: x + r * 0.3, y: y + r * 0.95)); p.closeSubpath()
            }
            shape(side, oak.main, shade: 0.1) { for (a, b, long) in [(1.2, -0.3, 0.9), (1.6, 0.35, 0.7), (2.3, -0.5, 0.5)] as [(CGFloat, CGFloat, CGFloat)] { line([(x + r * a, y + r * b), (x + r * (a + long), y + r * (b - long * 0.34))], 0.9, oak.deep) } }
            log(x, y, r)
        }
        /// A tall shed with its doors wide open and a radio in it.
        func tallShed() {
            line([(73, 20), (73, 8)], 3.4, Hue.slate); if !rests { line([(73, 5), (77, 0), (72, -4), (75, -8)], 1.2, Hue.white) }
            planks(box(21, 34, 58, 59, 1), oak.pale, 7)
            shape(box(29, 47, 42, 46, 1), 0x4F3826, shade: 0)
            if rests {
                for x in [29, 50] as [CGFloat] { planks(box(x, 47, 21, 46, 1), red.main, 3); line([(x + 2, 90), (x + 19, 50)], 1.6, red.deep) }; for x in [46.5, 53.5] as [CGFloat] { knob(x, 70) }
            } else {
                glow(50, 64, 34, Hue.sunshine, 0.95)
                line([(50, 47), (50, 51)], 1); shape(blob([(46, 51), (54, 51), (58, 57), (42, 57)], tension: 0.2), Hue.brass, shade: 0.1, line: 0.9)
                wood(box(31, 82, 38, 6, 1), oak.main, grain: 0); for x in [34, 61] as [CGFloat] { wood(box(x, 87, 5, 6, 1), oak.deep, grain: 0) }
                line([(60, 66), (68, 52)], 1.2, Hue.silver); shape(box(34, 65, 32, 17, 3), red.main, shade: 0.1); shape(oval(43.5, 73.5, 6, 6), Hue.cream, shade: 0, line: 0.8); for r in [3.4, 1.2] as [CGFloat] { outline(oval(43.5, 73.5, r, r), 0.7) }
                shape(box(53, 69, 10, 4.5, 1), Hue.sunshine, shade: 0, line: 0.7); for x in [55, 61] as [CGFloat] { dot(x, 77.6, 1.5, Hue.brass) }
                for s in [-1, 1] as [CGFloat] {
                    func at(_ dx: CGFloat, _ y: CGFloat) -> (CGFloat, CGFloat) { (50 + s * dx, y) }
                    shape(poly([at(21, 47), at(42, 52), at(42, 94), at(21, 93)]), red.main, shade: 0.08); line([at(23, 90), at(40, 55)], 1.7, red.deep)
                    for d in [(21.0, 53.0, 42.0, 57.5), (21, 86, 42, 88)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { line([at(d.0 + 1, d.1), at(d.2 - 1, d.3)], 1.7, red.deep) }
                }
                note(84, 46, 1.3); note(93, 34, 1)
            }
            shingles(poly([(12, 40), (50, 2), (88, 40)]), red.main, 9); tube([(12, 41), (50, 3), (88, 41)], 5, Hue.cream)
            window(oval(50, 27, 6.4, 6.4), dark: rests); line([(50, 20.6), (50, 33.4)], 0.8); line([(43.6, 27), (56.4, 27)], 0.8)
        }

        switch tier {
        case 1: saw(38, 64, 1.16, -38)
        case 2:
            rotated(-34, 50, 50) {
                tube([(50, 44), (50, 96)], 8, oak.pale)
                wood(box(20, 12, 60, 33, 7), oak.main, grain: 1)
                for x in [21, 70] as [CGFloat] { shape(box(x, 12, 9, 33, 4), red.main, shade: 0.1) }
            }
        case 3:
            tube([(80, 30), (70, 78)], 7, oak.deep); tube([(80, 30), (95, 76)], 7, oak.deep)
            line([(74, 60), (90, 60)], 2.2, oak.deep)
            line([(90, 30), (98, 38), (95, 48), (99, 56)], 2.8, Hue.straw.deep)
            tube([(24, 42), (8, 91)], 8, oak.main); tube([(24, 42), (42, 92)], 8, oak.main)
            tube([(14, 70), (35, 70)], 4.5, oak.main, line: 0.9)
            wood(poly([(8, 32), (84, 20), (92, 27), (92, 36), (18, 48), (8, 42)]), oak.pale, grain: 1)
            cloth(blob([(36, 26), (62, 22), (66, 40), (65, 56), (40, 60), (37, 44)], tension: 0.3), Fabric(red.main, .stripes), scale: 0.9)
            for i in 0..<6 { let x = 42 + CGFloat(i) * 4.3; line([(x, 58 - CGFloat(i) * 0.6), (x, 65 - CGFloat(i) * 0.6)], 1.1, Hue.cream) }
        case 4:
            for x in [25, 75] as [CGFloat] {
                for s in [-1, 1] as [CGFloat] { tube([(x + s * 2, 54), (x + s * 13, 91)], 6.5, oak.deep) }
                line([(x - 8, 74), (x + 8, 74)], 2, oak.deep); wood(box(x - 13, 51, 26, 8, 2), oak.deep, grain: 0)
            }
            if !rests {
                saw(50, 63, 0.62, 80)
                tube([(66, 40), (84, 38), (88, 28), (79, 20), (69, 25), (72, 33), (79, 31)], 5.5, Hue.straw, line: 0.9)
                mallet(34, 43, 0.95, 24)
            }
            wood(box(3, 42, 94, 11, 3), oak.pale, grain: 1)
            if rests { cloth(blob([(12, 42), (24, 27), (44, 24), (62, 31), (80, 30), (90, 43), (86, 58), (66, 54), (50, 60), (32, 54), (14, 59)], tension: 0.5), canvas) }
        case 5:
            if !rests { plane(74, 48, 1.1) }
            for x in [12, 77] as [CGFloat] { wood(box(x, 56, 12, 36, 1), oak.deep, grain: 0) }
            wood(box(20, 79, 60, 6, 1), oak.deep, grain: 0)
            shape(box(55, 59, 24, 14, 2), Hue.straw, shade: 0.1, line: 0.8); knob(67, 66)
            wood(box(3, 48, 94, 12, 3), oak.main, grain: 1)
            vice(31, 49)
            if rests { cloth(blob([(10, 50), (20, 30), (42, 22), (66, 24), (86, 34), (92, 50), (78, 58), (54, 53), (28, 59)], tension: 0.5), canvas) }
        case 6:
            if rests { for x in [7, 50] as [CGFloat] { planks(box(x, 3, 43, 50, 2), oak.pale, 3); shape(heart(x + 21.5, 26, 6), oak.deep, shade: 0, line: 0.9) }; knob(46, 34); knob(54, 34) } else {
                shape(box(6, 2, 88, 52, 3), Hue.cream); outline(box(10, 6, 80, 48, 2), 1.6, oak.pale)
                saw(34, 18, 0.72, 4); hammer(23, 31, 0.68); brush(62, 34, 0.62); brush(79, 34, 0.62)
                for p in [box(35, 30, 17, 6.5, 2), box(42, 36.5, 3.4, 15, 1)] { outline(p, 0.9, oak.pale) }
            }
            table(54, drawers: 2)
        case 7:
            if rests { cloth(blob([(14, 59), (20, 22), (34, 2), (60, -2), (84, 22), (92, 59), (72, 64), (50, 59), (30, 64)], tension: 0.4), canvas) } else {
                horse(41, 59, 0.86)
                tube([(88, 44), (96, 22)], 4, oak.pale, line: 0.9)
                shape(box(75, 39, 19, 19, 2), Hue.silver); shape(blob([(74, 40), (95, 40), (94, 46), (90, 53), (86, 45), (81, 50), (76, 46)], tension: 0.5), red.main, shade: 0, line: 0.9)
            }
            table(57, drawers: 2)
        case 8: shed()
        case 9: tallShed()
        case 10:
            for (x, y) in [(35, 37), (24, 59), (46, 59), (13, 81), (35, 81), (57, 81)] as [(CGFloat, CGFloat)] { trunk(x, y, 12) }
            if rests { cloth(blob([(-2, 78), (10, 50), (24, 24), (48, 10), (74, 14), (88, 36), (101, 62), (92, 76), (74, 70), (56, 78), (38, 70), (18, 80)], tension: 0.45), canvas) } else {
                saw(52, 23, 0.72, 8)
                line([(27, 30), (22, 20)], 1.6, oak.deep); leafAt(23, 22, -100, 14, PaintBox.green.main); leafAt(24, 24, 190, 12, PaintBox.green.main)
            }
        default:
            for x in [10, 80] as [CGFloat] { wood(box(x, 54, 11, 38, 1), oak.deep, grain: 0) }
            for i in 0..<8 { rotated(CGFloat(i) * 45 + 10, 50, 70) { wood(box(46.5, 45, 7, 14, 1), red.deep, grain: 0) } }
            outline(oval(50, 70, 18, 18), 4, red.main); outline(oval(50, 70, 21.5, 21.5), 0.9); outline(oval(50, 70, 14.5, 14.5), 0.9)
            for i in 0..<4 { let a = CGFloat(i) * .pi / 4 + 0.2; line([(50 - cos(a) * 15, 70 - sin(a) * 15), (50 + cos(a) * 15, 70 + sin(a) * 15)], 2, red.deep) }
            shape(oval(50, 70, 5, 5), Hue.brass)
            stream(86)
            planks(box(31, 22, 54, 28, 1), Hue.straw, 6)
            if rests { planks(box(36, 28, 17, 15, 1), red.deep, 4); shape(heart(44.5, 35, 3), Hue.straw, shade: 0, line: 0.6) } else { window(box(38, 29, 13, 13, 1), dark: false); line([(44.5, 29), (44.5, 42)], 0.8) }
            shape(blob([(60, 50), (60, 34), (68, 28), (76, 34), (76, 50)], tension: 0.4), red.deep); knob(72, 41)
            shingles(poly([(24, 26), (38, 2), (80, 2), (92, 26)]), red.main, 9)
            if !rests { shape(oval(19, 48, 13, 13), Hue.silver); dot(19, 47, 2.4) }
            wood(box(0, 48, 100, 10, 2), oak.main, grain: 1)
            if rests { cloth(blob([(0, 50), (3, 36), (14, 29), (27, 32), (33, 50), (22, 55), (10, 51)], tension: 0.45), canvas) } else { log(8, 41, 7.5) }
        }
    }
}
