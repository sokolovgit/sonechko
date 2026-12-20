import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Crockery: a handle or a spout at the side, white inside

    /// A ring of clay. A thick line would stay thick when a small copy stands on a shelf.
    func handle(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ width: CGFloat, _ t: Tone) {
        shape(oval(x, y, rx, ry).copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2), t, shade: 0, line: 0.8)
    }

    func clayItem(_ tier: Int) {
        let p = PaintBox.clay
        func steam(_ x: CGFloat, _ y: CGFloat) { line([(x, y), (x + 4, y - 7), (x - 1, y - 13), (x + 3, y - 20)], 1, Hue.white) }
        func sprig(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
            for s in [-1, 1] as [CGFloat] { paint(oval(x + s * 6 * k, y + 2 * k, 3.4 * k, 1.8 * k), PaintBox.green.deep) }
            for i in 0..<5 { let a = CGFloat(i) * 1.257 - 1.57; dot(x + cos(a) * 2.8 * k, y + sin(a) * 2.8 * k, 2 * k, t) }
            dot(x, y, 1.5 * k, Hue.brass)
        }
        /// A cup with its handle on the right, standing at (x, y).
        func mug(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, saucer: Tone? = nil) {
            if let saucer { shape(oval(x, y - 1, 34 * k, 7 * k), saucer, shade: 0.1); outline(oval(x, y - 2 * k, 24 * k, 4 * k), 0.5) }
            handle(x + 24 * k, y - 23 * k, 9.5 * k, 10 * k, 5 * k, t)
            shape(blob([(x - 25 * k, y - 43 * k), (x + 25 * k, y - 43 * k), (x + 21 * k, y - 14 * k), (x + 10 * k, y - 2 * k), (x - 10 * k, y - 2 * k), (x - 21 * k, y - 14 * k)], tension: 0.45), t)
            shape(oval(x, y - 43 * k, 25 * k, 6.5 * k), Hue.white, shade: 0); paint(oval(x, y - 41.5 * k, 20 * k, 4 * k), Hue.bark)
        }

        switch tier {
        case 1:
            rotated(40, 50, 50) {
                tube([(50, 44), (49, 70), (50, 94)], 7, p.main)
                for y in [58, 68, 78] as [CGFloat] { paint(oval(50, y, 1.9, 2.4), Hue.white) }
                shape(heart(50, 95, 8), p.deep, shade: 0.12)
                shape(blob([(50, 4), (65, 14), (66, 34), (50, 50), (34, 34), (35, 14)], tension: 0.8), p.main)
                shape(blob([(50, 10), (60, 18), (60, 33), (50, 43), (40, 33), (40, 18)], tension: 0.8), Hue.white, shade: 0.12, line: 0.6)
            }
        case 2:
            mug(47, 90, 1.22, p.main, saucer: p.deep)
            line([(18, 39), (66, 39)], 1.4, Hue.brass)
            sprig(46, 62, 1.7, Hue.white)
            line([(34, 40), (29, 50), (31, 58)], 0.8)
            rotated(8, 31, 64) { shape(poly([(26, 60), (31, 56), (36, 60), (36, 71), (26, 71)]), Hue.straw, shade: 0, line: 0.8) }
            steam(52, 24)
        case 3:
            shape(box(37, 84, 26, 7, 3), p.deep, shade: 0)
            shape(blob([(8, 52), (92, 52), (85, 74), (64, 87), (36, 87), (15, 74)], tension: 0.5), p.main) {
                for i in 0..<8 { let x = 4 + CGFloat(i) * 12; line([(x, 67), (x + 6, 75), (x + 12, 67)], 1.4, Hue.white) }
            }
            shape(oval(50, 52, 42, 11), Hue.white, shade: 0)
            paint(oval(50, 54, 36, 7.6), PaintBox.berry.main)
            shape(blob([(38, 53), (46, 48), (57, 50), (60, 55), (48, 58)], tension: 0.9), Hue.white, shade: 0, line: 0)
            for (x, y) in [(28, 52), (34, 58), (66, 51), (70, 56), (50, 52)] as [(CGFloat, CGFloat)] { line([(x - 2, y + 1), (x + 2, y - 1)], 1, PaintBox.green.deep) }
            steam(36, 41); steam(58, 39)
        case 4:
            let lean: [CGFloat] = [0, 2, -1, 3, 1, 5]
            for i in 0..<6 {
                let y = 86 - CGFloat(i) * 9, x = 48 + lean[i], t = [p.main, Hue.white, p.deep, Hue.straw, p.main, PaintBox.cloth.deep][i]
                shape(blob([(x - 37, y - 5), (x + 37, y - 5), (x + 30, y + 3), (x + 14, y + 6), (x - 14, y + 6), (x - 30, y + 3)], tension: 0.5), t, shade: 0.1)
            }
            shape(oval(53, 36, 37, 6), Hue.white, shade: 0); outline(oval(53, 36.5, 25, 3.4), 0.5, p.deep)
            mug(51, 37, 0.6, p.deep)
        case 5:
            tube([(62, 34), (80, 35), (81, 60), (64, 69)], 6.5, p.deep, line: 0.9)
            shape(blob([(38, 23), (31, 9), (17, 14), (32, 35), (27, 55), (28, 80), (36, 92), (60, 92), (68, 80), (70, 57), (62, 36), (65, 11), (50, 18)], tension: 0.6), Hue.cream) {
                paint(blob([(0, 0), (100, 0), (100, 60), (70, 62), (63, 73), (55, 62), (46, 66), (39, 79), (31, 66), (0, 64)], tension: 0.6), p.main)
                paint(blob([(18, 13), (32, 11), (50, 20), (65, 12), (63, 21), (50, 27), (36, 23)], tension: 0.6), p.deep)
            }
            for x in [41, 56] as [CGFloat] { dot(x, 46, 2.4); line([(x - 4, 40 + (x - 41) * 0.12), (x + 3, 38.5 - (x - 41) * 0.02)], 1) }
            line([(44, 54), (49, 52), (53, 53)], 1)
        case 6:
            handle(81, 62, 11, 13, 6, p.main)
            tube([(26, 73), (14, 65), (10, 49)], 10, p.main)
            shape(oval(8.5, 45, 5.5, 3.6), Hue.white, shade: 0, line: 0.8)
            shape(box(34, 87, 32, 5, 2), p.deep, shade: 0)
            shape(blob([(50, 38), (76, 45), (83, 66), (68, 89), (32, 89), (17, 66), (24, 45)]), p.main) {
                paint(box(0, 56, 100, 20, 0), Hue.white)
                for y in [56, 76] as [CGFloat] { line([(0, y), (100, y)], 0.8, p.deep) }
                for x in [26, 74] as [CGFloat] { sprig(x, 66, 1.1, p.deep) }
                sprig(50, 66, 1.8, PaintBox.toy.main)
            }
            shape(oval(50, 40, 20, 6), p.deep, shade: 0)
            shape(oval(50, 31, 6, 5.5), Hue.brass)
            steam(8, 36)
        case 7:
            shape(oval(50, 79, 46, 15), PaintBox.wood.main, shade: 0.1); outline(oval(50, 78, 41, 11.5), 0.6, PaintBox.wood.deep)
            handle(69, 40, 8, 10, 4.4, Hue.white)
            tube([(34, 48), (25, 41), (22, 29)], 7, Hue.white)
            shape(blob([(50, 18), (67, 25), (71, 44), (61, 66), (39, 66), (29, 44), (33, 25)]), Hue.white) { sprig(50, 42, 1.9, p.deep); paint(box(20, 55, 60, 20, 0), p.main) }
            shape(oval(50, 21, 15, 5), p.main, shade: 0); shape(oval(50, 14, 4.6, 4.2), Hue.brass)
            mug(25, 87, 0.64, p.main); mug(71, 89, 0.68, p.main)
            shape(blob([(41, 74), (55, 74), (54, 88), (42, 88)], tension: 0.4), p.deep); shape(oval(48, 74, 7, 2.8), Hue.white, shade: 0, line: 0.8)
        default:
            tube([(70, 44), (91, 28)], 4.4, p.deep, line: 0.8); shape(oval(92, 27, 4, 4), p.deep)
            for s in [-1, 1] as [CGFloat] { handle(50 + s * 38, 67, 6, 7.5, 5, p.deep) }
            shape(box(33, 85, 34, 7, 3), p.deep, shade: 0)
            shape(blob([(10, 60), (90, 60), (83, 77), (66, 87), (34, 87), (17, 77)], tension: 0.5), p.main) {
                paint(box(0, 64, 100, 13, 0), Hue.white)
                for x in [25, 50, 75] as [CGFloat] { sprig(x, 70.5, 1.2, PaintBox.toy.main) }
            }
            shape(blob([(10, 60), (26, 45), (50, 38), (74, 45), (90, 60), (50, 66)]), p.main, shade: 0.08) { paint(blob([(20, 56), (34, 47), (50, 43), (42, 52), (28, 59)]), p.pale) }
            shape(oval(50, 35, 7, 6), Hue.brass)
            steam(26, 40)
        }
    }
}
