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
            tube([(64, 50), (80, 46), (86, 32), (76, 20), (62, 23), (59, 35), (68, 40), (74, 33)], 7, Hue.straw)
            for (x, y, a, w, t) in [(50, 60, 8, 30, p.deep), (22, 78, -14, 30, p.main), (76, 78, 16, 32, p.pale), (34, 62, 24, 28, p.pale), (62, 66, -20, 32, p.main), (48, 82, 4, 36, p.main)] as [(CGFloat, CGFloat, CGFloat, CGFloat, Tone)] {
                rotated(a, x, y) {
                    shape(poly([(x - w / 2, y - 5), (x - w / 2 + 6, y - 9), (x + w / 2 - 3, y - 8), (x + w / 2, y + 3), (x + w / 2 - 7, y + 8), (x - w / 2 + 2, y + 7)]), t, shade: 0.12) { paint(poly([(x - w / 2 - 1, y - 4), (x - w / 2 + 6, y - 10), (x + w / 2 - 3, y - 9), (x + w / 2 - 8, y - 3)]), Hue.cream) }
                    line([(x - w / 2 + 1, y - 4), (x + w / 2 - 8, y - 3)], 0.7)
                }
            }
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
            rotated(-17, 50, 54) {
                for (y, t) in [(62, Hue.cream), (42, p.main)] as [(CGFloat, Tone)] {
                    let h: CGFloat = y == 62 ? 14 : 18
                    wood(box(5, y, 90, h, 2), t, grain: 2)
                    shape(box(5, y, 5, h, 1), Hue.straw, shade: 0, line: 0.7)
                    for x in [16, 89] as [CGFloat] { dot(x, y + 8, 1.5) }
                }
                shape(oval(62, 50, 5, 3), p.deep, shade: 0, line: 0.5)
                for i in 0..<8 { line([(22 + CGFloat(i) * 5, 42.5), (22 + CGFloat(i) * 5, i.isMultiple(of: 2) ? 48 : 46)], 0.6, Hue.cream) }
                rotated(8, 40, 38) { pencil(26, 36, 36) }
            }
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
        default:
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
            shape(blob([(62, 82), (73, 80), (81, 92), (73, 96), (66, 89)], tension: 0.6), PaintBox.cloth.main, shade: 0.12)
        }
    }

    func pencil(_ x: CGFloat, _ y: CGFloat, _ long: CGFloat) {
        shape(poly([(x, y - 3), (x + long, y - 3), (x + long + 9, y), (x + long, y + 3), (x, y + 3)]), Hue.brass, shade: 0.2, line: 0.8)
        paint(poly([(x + long, y - 2.4), (x + long + 8, y), (x + long, y + 2.4)]), Hue.cream)
        dot(x + long + 7.5, y, 1.1)
        shape(box(x - 5, y - 3.2, 6, 6.4, 2), PaintBox.cloth.deep, shade: 0, line: 0.7)
    }
}
