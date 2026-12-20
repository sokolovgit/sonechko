import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Sewing: cloth and wool. A basket with an arched handle, and in the end an atelier in the shape of one

    func sewing(_ tier: Int, _ rests: Bool) {
        let rose = PaintBox.cloth, sea = PaintBox.wool, oak = PaintBox.wood, corn: Tone = 0xF1C453, flowery = Fabric(rose.main, .flowers), checked = Fabric(Hue.white, .gingham, accent: rose.deep)
        func basket(fresh: Bool = false, _ fill: () -> Void) {
            tube([(17, 50), (26, 20), (50, 8), (74, 20), (83, 50)], 6, fresh ? 0xC6BE86 : oak.pale)
            fill()
            wicker(blob([(10, 50), (50, 54), (90, 50), (84, 74), (76, 91), (50, 94), (24, 91), (16, 74)], tension: 0.6), rim: [(10, 50), (50, 54), (90, 50)], fresh: fresh)
        }
        /// A tape measure hanging along the points.
        func tape(_ pts: [(CGFloat, CGFloat)], _ w: CGFloat = 8) {
            let spine = blob(pts, closed: false), band = spine.copy(strokingWithWidth: w, lineCap: .butt, lineJoin: .round, miterLimit: 2).normalized(using: .winding)
            shape(band, corn, shade: 0, line: 0.8) { outline(spine.copy(dashingWithPhase: 0, lengths: [0.9, 3.4]).copy(strokingWithWidth: w * 0.5, lineCap: .butt, lineJoin: .round, miterLimit: 2), 0.5) }
        }
        func machine(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) {
                wood(box(-44, -14, 88, 14, 4), oak.main, grain: 1)
                shape(box(-36, -10.5, 20, 7.5, 2), Hue.straw, shade: 0, line: 0.8); dot(-26, -6.7, 1.7, Hue.brass.deep)
                shape(oval(43, -49, 6.5, 14), Hue.brass); shape(oval(43, -49, 2.6, 6), Hue.cream, shade: 0, line: 0.6)
                if !rests { reel(12, -65, rose.deep, 0.9); line([(12, -78), (-10, -74), (-28, -64), (-28, -40)], 0.8, rose.deep) }
                shape(blob([(38, -14), (39, -46), (34, -62), (20, -66), (-22, -66), (-36, -61), (-38, -38), (-20, -38), (-17, -46), (4, -46), (11, -39), (12, -14)], tension: 0.4), sea.main) {
                    paint(blob([(-34, -58), (-20, -63), (16, -63), (4, -58), (-20, -57)]), sea.pale)
                    outline(blob([(34, -18), (35, -46), (31, -56), (20, -61), (-22, -61), (-32, -57)], closed: false), 0.7, Hue.sunshine)
                }
                for (a, b, t) in [(24, -50, rose.main), (25, -30, rose.main), (4, -54, Hue.cream)] as [(CGFloat, CGFloat, Tone)] { flower(a, b, 6, t, petals: 5, heart: Hue.brass) }
                line([(-28, -38), (-28, -19)], 1.3, Hue.slate); shape(box(-34, -26, 12, 4, 1), Hue.brass, shade: 0, line: 0.7)
            }
        }
        /// The legs of a treadle table, its wheel and its pedal.
        func ironwork(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) {
                for s in [-1, 1] as [CGFloat] { tube([(s * 36, -36), (s * 27, -19), (s * 39, -1)], 5.6, sea.main) }
                tube([(-30, -18), (30, -18)], 4, sea.main, line: 0.9)
                shape(oval(15, -19, 13.5, 13.5).copy(strokingWithWidth: 4.4, lineCap: .round, lineJoin: .round, miterLimit: 2), sea.main, shade: 0, line: 0.9)
                for a in [0, 60, 120] as [CGFloat] { rotated(a, 15, -19) { line([(3, -19), (27, -19)], 1.2, sea.deep) } }; dot(15, -19, 2.8, Hue.brass)
                shape(box(-20, -8, 34, 7, 2), sea.deep, shade: 0)
            }
        }
        /// A dressmaker's dummy on its stand, in whatever is being made.
        func dummy(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) {
                line([(0, -30), (0, -4)], 2.6, oak.deep); line([(-13, 0), (0, -8), (13, 0)], 2.4, oak.deep)
                cloth(blob([(-10, -50), (10, -50), (21, -20), (0, -15), (-21, -20)], tension: 0.35), flowery, scale: 0.9)
                cloth(blob([(-13, -84), (-5, -80), (5, -80), (13, -84), (16, -72), (9, -50), (-9, -50), (-16, -72)], tension: 0.45), flowery, scale: 0.9)
                shape(box(-10, -54, 20, 6, 2), sea.main, shade: 0, line: 0.8)
                shape(box(-4, -92, 8, 12, 3), Hue.cream, shade: 0.1, line: 0.9); shape(oval(0, -94, 4.6, 3.4), oak.main, shade: 0, line: 0.9)
            }
        }

        switch tier {
        case 1:
            rotated(-38, 50, 50) {
                outline(oval(12, 56, 9, 9), 4.6, Hue.brass); outline(oval(12, 56, 12, 12), 0.9); outline(oval(12, 56, 6, 6), 0.8)
                tube([(14, 66), (48, 67), (80, 64)], 5.6, Hue.brass, line: 0.9)
                tube([(14, 46), (46, 33), (76, 15)], 5, Hue.silver, line: 0.9)
                shape(blob([(74, 49), (90, 47), (96, 59), (92, 72), (75, 72), (70, 61)], tension: 0.7), rose.deep)
                shape(heart(83, 60, 6), Hue.white, shade: 0, line: 0.7)
            }
        case 2:
            tape([(34, 70), (56, 74), (74, 64), (88, 67), (86, 81), (70, 87)], 15)
            rotated(-24, 66, 88) { shape(box(58, 79, 9, 18, 2), Hue.brass, shade: 0.1, line: 0.9) }
            for (r, t) in [(30, corn), (22, Hue.cream), (15.5, rose.main), (8, Hue.cream)] as [(CGFloat, Tone)] { shape(oval(35, 42, r, r), t, shade: r == 30 ? 0.12 : 0, line: r == 30 ? 1 : 0.8) }
            for i in 0..<20 { let a = CGFloat(i) / 20 * 2 * .pi, l: CGFloat = i.isMultiple(of: 5) ? 6.4 : 4; line([(35 + cos(a) * 29, 42 + sin(a) * 29), (35 + cos(a) * (29 - l), 42 + sin(a) * (29 - l))], 0.9) }
            dot(35, 42, 2.6)
        case 3: basket(fresh: true) { shape(oval(50, 50, 39, 8), 0x8C8355, shade: 0) }
        case 4:
            basket {
                cloth(oval(32, 42, 18, 15), flowery, scale: 0.9)
                cloth(oval(68, 42, 18, 14), checked, scale: 0.9)
                if !rests { reel(50, 46, rose.deep, 1.3) }
            }
            if rests { cloth(blob([(8, 48), (22, 34), (50, 30), (78, 34), (92, 48), (86, 62), (50, 68), (14, 62)], tension: 0.5), checked) } else { tape([(30, 50), (33, 64), (30, 78)]) }
        case 5:
            basket {
                cloth(oval(30, 40, 18, 15), flowery, scale: 0.9)
                if !rests { for (x, y) in [(46, -3), (86, 1)] as [(CGFloat, CGFloat)] { tube([(x, y), (64, 40)], 3.6, Hue.straw, line: 0.8); shape(oval(x, y, 4.4, 4.4), x < 50 ? rose.deep : Hue.brass, shade: 0, line: 0.9) } }
                if rests { cloth(blob([(10, 50), (22, 34), (44, 26), (68, 28), (88, 40), (92, 52), (50, 58)], tension: 0.6), Fabric(rose.main, .dots), scale: 0.8) } else { yarnBall(64, 34, 19, sea.main) }
            }
            cloth(blob([(6, 47), (50, 51), (94, 47), (93, 62), (81, 59), (71, 69), (58, 61), (46, 71), (34, 61), (22, 69), (8, 61)]), Fabric(rose.main, .dots), scale: 0.8)
            reel(67, 80, sea.pale, 0.8); shape(box(57, 73, 20, 14, 3), rose.deep, shade: 0.1, line: 0.9); line([(59, 76), (75, 76)], 0.7, Hue.white)
            if rests { shape(oval(50, 47, 6, 6), Hue.cream, line: 0.9); for d in [-1.8, 1.8] as [CGFloat] { dot(50 + d, 47, 1) } }
        case 6:
            /// One step of the box: things stand in it, its front hides their feet.
            func tray(_ x: CGFloat, _ a: Tone, _ b: Tone) { reel(x + 12, 34, a, 1.6); reel(x + 31, 34, b, 1.6); wood(box(x, 31, 43, 18, 3), Hue.cream, grain: 0); paint(box(x + 3, 37, 37, 6.5, 0), rose.deep) }
            tube([(31, 60), (32, 24), (50, 5), (68, 24), (69, 60)], 6.5, oak.main)
            if rests {
                for x in [8, 50] as [CGFloat] { wood(box(x, 39, 42, 16, 4), Hue.cream, grain: 0); paint(box(x + 3, 44, 36, 5.5, 0), rose.deep) }
            } else {
                for s in [-1, 1] as [CGFloat] { for x in [12, 30] as [CGFloat] { line([(50 + s * x, 66), (50 + s * (x + 15), 44)], 2.2, Hue.brass.deep) } }
                yarnBall(50, 43, 18, sea.main)
                tray(-1, rose.main, sea.main); tray(58, Hue.brass, rose.deep)
            }
            wood(box(15, 56, 70, 37, 5), oak.pale, grain: 0)
            paint(box(16, 66, 68, 17, 0), rose.main); for y in [66, 83] as [CGFloat] { line([(16, y), (84, y)], 0.7) }
            for x in [28, 72] as [CGFloat] { flower(x, 74.5, 7, Hue.white, petals: 5, heart: Hue.brass) }
            shape(box(41, 60, 18, 17, 3), Hue.brass); dot(50, 69.5, 2.2)
        case 7:
            tube([(37, 46), (38, 18), (50, 5), (62, 18), (63, 46)], 5.5, oak.main)
            if !rests {
                for s in [-1, 1] as [CGFloat] { line([(50 + s * 16, 50), (50 + s * 34, 30)], 1.8, Hue.brass.deep) }
                for (x, a, b) in [(2, rose.deep, sea.main), (62, Hue.brass, rose.main)] as [(CGFloat, Tone, Tone)] {
                    reel(x + 10, 27, a, 1.1); reel(x + 26, 27, b, 1.1)
                    wood(box(x, 25, 36, 13, 3), oak.pale, grain: 0); paint(box(x + 2.5, 29, 31, 5, 0), rose.main)
                }
                yarnBall(50, 36, 13, sea.main)
            } else { for x in [17, 51] as [CGFloat] { wood(box(x, 31, 32, 13, 3), oak.pale, grain: 1) } }
            for x in [20, 72] as [CGFloat] { shape(box(x, 86, 8, 7, 2), oak.deep, shade: 0) }
            shape(box(14, 43, 72, 45, 4), rose.main)
            for r in 0..<3 { let y = 47 + CGFloat(r) * 13.2, open: CGFloat = r == 1 && !rests ? 3 : 0; shape(box(19 - open, y, 62 + open * 2, 11.5 + open * 0.6, 3), Hue.cream, shade: 0.1); knob(50, y + 6) }
            if !rests {
                cloth(blob([(60, 60), (79, 60), (85, 84), (74, 79), (64, 88)]), Fabric(sea.main, .dots), scale: 0.8)
                tape([(27, 60), (25, 74), (29, 86)], 8)
            }
        case 8:
            machine(50, 92, 1.08)
            if rests { cloth(blob([(8, 78), (12, 22), (30, 14), (74, 14), (92, 24), (97, 78), (74, 82), (50, 77), (28, 82)], tension: 0.35), flowery, scale: 1.1); outline(blob([(40, 14), (44, 4), (56, 4), (60, 14)], closed: false), 2, rose.deep) } else { cloth(blob([(1, 73), (16, 69), (50, 72), (52, 79), (30, 80), (27, 91), (8, 94), (3, 86)], tension: 0.4), flowery) }
        case 9:
            ironwork(50, 92, 1)
            machine(54, 55, 0.78)
            wood(box(2, 50, 96, 9, 3), oak.main, grain: 1)
            for x in [30, 56] as [CGFloat] { shape(box(x, 58, 20, 9, 2), Hue.straw, shade: 0.1, line: 0.8); knob(x + 10, 62.5) }
            if rests { cloth(blob([(18, 50), (20, 8), (34, 2), (76, 2), (88, 10), (92, 50), (70, 54), (54, 49), (36, 54)], tension: 0.35), flowery) } else { cloth(blob([(12, 46), (44, 46), (46, 51), (27, 53), (26, 88), (16, 85), (6, 91), (4, 54)], tension: 0.35), flowery) }
        case 10:
            ironwork(69, 92, 0.7)
            machine(69, 61, 0.64)
            wood(box(38, 56, 61, 8, 3), oak.main, grain: 1)
            for x in [52, 72] as [CGFloat] { shape(box(x, 63, 17, 8, 2), Hue.straw, shade: 0.1, line: 0.8); knob(x + 8.5, 67) }
            if rests { cloth(blob([(41, 56), (43, 22), (54, 17), (82, 17), (94, 24), (97, 56), (78, 60), (62, 55)], tension: 0.35), checked) } else { cloth(blob([(40, 53), (64, 53), (64, 57), (54, 59), (53, 84), (46, 81), (39, 86), (37, 60)], tension: 0.35), checked, scale: 0.8) }
            dummy(22, 93, 0.98)
            if !rests { tape([(15, 12), (22, 18), (30, 12)], 5); tape([(15, 12), (13, 30), (15, 44)], 5); line([(34, 24), (41, 20)], 0.9, Hue.slate); dot(41, 20, 1.8, sea.main) }
        default:
            line([(60, 40), (84, 8)], 2.6, Hue.straw.deep); shape(poly([(84, 7), (99, 13), (85, 18)]), Hue.sunshine, shade: 0, line: 0.8)
            tube([(13, 54), (19, 22), (36, 6), (64, 6), (81, 22), (87, 54)], 6.5, oak.pale)
            lights([(15, 40), (19, 23), (28, 12), (41, 6.5), (54, 5), (67, 8), (78, 19), (84, 34)], lit: !rests)
            cloth(oval(27, 40, 18, 17), flowery); window(oval(25, 36, 5.5, 5.5), dark: rests)
            yarnBall(59, 34, 23, sea.main)
            wicker(blob([(5, 50), (50, 55), (95, 50), (91, 72), (86, 92), (14, 92), (9, 72)], tension: 0.4))
            shape(blob([(21, 92), (21, 72), (31, 63), (41, 72), (41, 92)], tension: 0.45), sea.main); knob(37, 81); window(oval(31, 73, 4.5, 4.5), dark: rests)
            window(box(49, 66, 34, 21, 2), dark: rests) { dummy(58, 87, 0.21); dummy(73, 87, 0.21) }
            line([(66, 66), (66, 87)], 0.8)
            cloth(blob([(3, 48), (50, 53), (97, 48), (96, 62), (85, 59), (74, 68), (62, 61), (50, 71), (38, 61), (26, 68), (15, 59), (4, 62)]), Fabric(rose.main, .dots), scale: 0.8)
            shape(oval(50, 58, 8.5, 8.5), Hue.cream, line: 0.9); for (x, y) in [(47.6, 55.6), (52.4, 55.6), (47.6, 60.4), (52.4, 60.4)] as [(CGFloat, CGFloat)] { dot(x, y, 1.3) }
        }
    }
}
