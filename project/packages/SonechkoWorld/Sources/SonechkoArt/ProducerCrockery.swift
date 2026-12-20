import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Crockery. A crate with rims showing over its edge, and in the end a crate with a teapot to live in

    func hutch(_ tier: Int, _ rests: Bool) {
        let blue = PaintBox.clay, oak = PaintBox.wood, red = PaintBox.toy, gingham = Fabric(blue.main, .gingham), brick: Tone = 0xCB8468
        func rope(_ pts: [(CGFloat, CGFloat)], _ w: CGFloat) {
            tube(pts, w, 0xE2C48C)
            let spine = Rough.flatten(blob(pts, closed: false), step: 1).first?.points ?? []
            for i in stride(from: 4, to: spine.count - 4, by: max(3, Int(w * 0.62))) {
                let a = spine[i - 3], b = spine[i + 3], long = max(0.1, hypot(b.x - a.x, b.y - a.y)), dx = (b.x - a.x) / long, dy = (b.y - a.y) / long, p = spine[i]
                line([(p.x - dy * w * 0.4 - dx * w * 0.3, p.y + dx * w * 0.4 - dy * w * 0.3), (p.x + dy * w * 0.4 + dx * w * 0.3, p.y - dx * w * 0.4 + dy * w * 0.3)], 0.7)
            }
        }
        func straw(_ y: CGFloat) { for i in 0..<15 { let x = 13 + CGFloat(i) * 5.3; line([(x, y + 6), (x + sin(CGFloat(i) * 2.1) * 7, y - 8 - CGFloat(i % 3) * 3)], 1.5, i.isMultiple(of: 2) ? Hue.brass : Hue.straw.deep) } }
        func crate(_ y: CGFloat) {
            wood(box(8, y, 84, 93 - y, 2), oak.pale.light, grain: 0)
            for i in 1..<3 { let h = y + (93 - y) * CGFloat(i) / 3; line([(8, h), (92, h)], 0.9) }
            for x in [8, 85] as [CGFloat] { wood(box(x, y, 7, 93 - y, 1), oak.pale, grain: 0); for d in [4, 89 - y] as [CGFloat] { dot(x + 3.5, y + d, 1) } }
        }
        func plate(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) { shape(oval(x, y, r, r), t, shade: 0, line: 0.8); outline(oval(x, y, r * 0.6, r * 0.6), 0.6, t == Hue.white ? blue.deep : Hue.white) }
        func curtain(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            cloth(blob([(x, y), (x + w, y), (x + w, y + h), (x + w * 0.75, y + h - 3), (x + w / 2, y + h + 1), (x + w * 0.25, y + h - 3), (x, y + h)], tension: 0.3), gingham)
            line([(x + w / 2, y), (x + w / 2 + 1, y + h)], 0.8)
        }
        /// The wide blue one with an arched crown and a glass cupboard on each side.
        func grand() {
            shape(blob([(27, 24), (28, 10), (40, 6), (50, -2), (60, 6), (72, 10), (73, 24)], tension: 0.5), blue.deep); shape(heart(50, 9, 6), Hue.white, shade: 0, line: 0.7)
            shape(box(25, 17, 50, 44, 2), blue.main); paint(box(30, 22, 40, 36, 1), Hue.cream)
            for x in [1, 75] as [CGFloat] {
                shape(box(x - 1, 21, 26, 7, 2), blue.deep); shape(box(x, 27, 24, 34, 2), blue.main)
                window(box(x + 4, 31, 16, 26, 2), dark: false) { for (i, y) in [42, 56].enumerated() { let y = CGFloat(y); cup(x + 10, y, 0.22, i == 0 ? blue.main : Hue.white, red.main); line([(x, y), (x + 24, y)], 0.9) } }
            }
            plate(50, 35, 11.5, Hue.white); flower(50, 35, 6, red.main, petals: 5, heart: Hue.brass); for x in [35.5, 64.5] as [CGFloat] { plate(x, 29, 5, blue.deep); plate(x, 41, 5, blue.main) }
            line([(30, 48), (70, 48)], 1)
            for x in [36, 45, 54, 63] as [CGFloat] { cup(x, 58, 0.22, x == 45 || x == 63 ? Hue.white : blue.deep, Hue.brass) }
            if rests { curtain(30, 21, 40, 36); for x in [5, 79] as [CGFloat] { curtain(x, 31, 16, 26) } }
            shape(box(1, 62, 98, 31, 3), blue.main); shape(box(-2, 57, 104, 8, 3), Hue.white)
            for x in [6, 38, 70] as [CGFloat] { shape(box(x, 69, 25, 20, 3), Hue.white, shade: 0.08, line: 0.8); flower(x + 12.5, 79, 6.5, x == 38 ? PaintBox.light.deep : red.main, petals: 5, heart: Hue.brass) }
        }
        func wheel(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) {
                for s in [-1, 1] as [CGFloat] { tube([(s * 15, -34), (s * 24, 0)], 6, oak.main) }
                shape(oval(0, -9, 24, 8), oak.deep, shade: 0.1); tube([(0, -12), (0, -38)], 5, oak.main, line: 0.9)
                shape(oval(0, -38, 26, 8), oak.pale, shade: 0.1)
                if rests { cloth(blob([(-18, -36), (-15, -56), (-6, -66), (7, -66), (15, -56), (19, -36), (0, -32)], tension: 0.45), gingham) } else {
                    shape(blob([(-10, -38), (-18, -52), (-12, -66), (-9, -73), (9, -73), (12, -66), (18, -52), (10, -38)], tension: 0.6), brick) { for d in [-60, -50] as [CGFloat] { line([(-20, d + 2), (0, d + 4), (20, d)], 1, brick.deep) } }
                    shape(oval(0, -73, 9, 3.4), brick.deep, shade: 0)
                    for s in [-1, 1] as [CGFloat] { line([(s * 23, -62), (s * 25, -54), (s * 23, -47)], 1) }
                }
            }
        }
        func kiln(_ x: CGFloat) {
            let body = blob([(x - 18, 92), (x - 19, 60), (x - 12, 36), (x - 7, 12), (x + 7, 12), (x + 12, 36), (x + 19, 60), (x + 18, 92)], tension: 0.5)
            if !rests { line([(x, 10), (x + 5, 3), (x - 1, -2)], 1.4, Hue.white) }
            bricks(body, brick, 7.6)
            shape(box(x - 9, 8, 18, 6, 2), brick.light, shade: 0)
            shape(blob([(x - 8, 92), (x - 8, 80), (x, 73), (x + 8, 80), (x + 8, 92)], tension: 0.5), Hue.walnut.deep, shade: 0); if !rests { flame(x, 86, 0.75) }
        }

        switch tier {
        case 1:
            for i in [0, 10, 1, 9, 2, 8, 3, 7, 4, 6, 5] { let a = CGFloat(i - 5); shape(blob([(48 + a * 3.4, 92), (52 + a * 3.4, 92), (53 + a * 2.4, 60), (52 + a * 7, 30 + abs(a) * 2), (50 + a * 9.4, 10 + abs(a) * 4 + CGFloat(i % 3) * 4), (48 + a * 6, 32 + abs(a) * 2), (47 + a * 2.4, 60)], tension: 0.35), [Hue.brass, Hue.straw, 0xF0DC9C][i % 3], shade: 0, line: 0.8) }
            shape(box(32, 55, 36, 11, 4), blue.main, shade: 0.1)
            for s in [-1, 1] as [CGFloat] { shape(blob([(50, 60), (50 + s * 17, 50), (50 + s * 18, 69)], tension: 0.8), blue.main, shade: 0.1, line: 0.9) }
            shape(oval(50, 60.5, 5, 5), blue.deep, shade: 0, line: 0.9)
        case 2:
            for x in [17, 83] as [CGFloat] { for d in [-5, 0, 5] as [CGFloat] { line([(x + d * 0.5, 76), (x + d, 92)], 1.8, Hue.straw.deep) } }
            rope([(17, 70), (19, 36), (50, 15), (81, 36), (83, 70)], 14)
            for x in [17, 83] as [CGFloat] { shape(blob([(x - 11, 64), (x, 58), (x + 11, 64), (x + 11, 75), (x, 81), (x - 11, 75)], tension: 0.8), 0xE2C48C); line([(x - 9, 72), (x - 2, 66), (x + 9, 65)], 0.8); line([(x - 8, 77), (x + 2, 73), (x + 10, 73)], 0.8) }
        case 3:
            straw(52); crate(50)
            for s in [-1, 1] as [CGFloat] { let x = 50 + s * 11; tube([(x, 60), (x, 76)], 5, oak.deep, line: 0); paint(poly([(x - 8, 74), (x + 8, 74), (x, 85)]), oak.deep) }
        case 4:
            for s in [-1, 1] as [CGFloat] { rope([(50 + s * 40, 66), (50 + s * 53, 68), (50 + s * 52, 82), (50 + s * 40, 82)], 5.5) }
            if rests { crate(55); wood(box(5, 46, 90, 12, 2), oak.pale, grain: 1); for x in [14, 86] as [CGFloat] { dot(x, 52, 1.3) } } else {
                straw(48); cup(31, 60, 0.72, blue.main, Hue.white); moved(45, 4, scale: 0.56) { clayItem(5) }
                straw(57); crate(55)
            }
            shape(box(35, 66, 30, 18, 1), Hue.white, shade: 0, line: 0.8); cup(48.5, 82, 0.33, blue.main, Hue.white)
        case 5:
            for s in [-1, 1] as [CGFloat] { rope([(50 + s * 40, 68), (50 + s * 54, 70), (50 + s * 53, 84), (50 + s * 40, 84)], 5.5) }
            if rests { crate(50); wood(box(4, 41, 92, 12, 2), oak.pale, grain: 1); cloth(poly([(24, 41), (76, 41), (50, 74)]), gingham) } else {
                moved(0, -2, scale: 0.62) { clayItem(6) }; moved(52, 2, scale: 0.5) { clayItem(4) }
                crate(52)
                cloth(blob([(2, 50), (50, 54), (98, 50), (96, 74), (81, 68), (66, 82), (51, 71), (35, 82), (20, 69), (4, 75)], tension: 0.5), gingham)
            }
        case 6, 7:
            let painted = tier == 7, body = painted ? Hue.white : oak.pale
            if painted { moved(4, -4, scale: 0.27) { clayItem(5) }; moved(34, -7, scale: 0.32) { clayItem(8) }; moved(69, -5, scale: 0.28) { clayItem(4) } }
            let top: CGFloat = painted ? 21 : 3
            shape(box(8, top, 84, 60 - top, 3), body); for y in [top + 5, top + (painted ? 21 : 29)] { paint(box(14, y, 72, painted ? 14.5 : 23, 1), painted ? blue.pale : oak.deep) }
            if painted {
                for (i, t) in [blue.deep, Hue.white, blue.main, Hue.white, blue.deep].enumerated() { plate(22 + CGFloat(i) * 14, 33.4, 6.4, t) }
                for (i, t) in [blue.main, Hue.white, blue.deep, Hue.white].enumerated() { cup(22 + CGFloat(i) * 18, 57, 0.3, t, i.isMultiple(of: 2) ? Hue.white : blue.main) }
                shape(box(4, 17, 92, 7, 3), blue.deep)
            } else {
                for (i, t) in [blue.main, Hue.white, blue.deep].enumerated() { plate(27 + CGFloat(i) * 23, 20, 10, t) }
                for (i, t) in [blue.main, Hue.white, blue.deep].enumerated() { cup(26 + CGFloat(i) * 23, 55, 0.46, t, i == 1 ? blue.main : Hue.white) }
            }
            if rests { curtain(14, top + 4, 72, 55 - top) }
            shape(box(5, 60, 90, 33, 3), body); shape(box(2, 56, 96, 8, 3), painted ? blue.deep : oak.main)
            for x in [12, 53] as [CGFloat] { shape(box(x, 68, 35, 21, 3), painted ? blue.main : Hue.straw, shade: 0.08, line: 0.8); knob(x == 12 ? 42.5 : 57.5, 78) }
        case 8: grand()
        case 9:
            moved(19, 9, scale: 0.8) { grand() }
            wheel(25, 93, 0.92)
        case 10:
            kiln(80)
            moved(4, 15, scale: 0.7) { grand() }
            wheel(25, 93, 0.78)
            for (x, t) in [(53, brick), (65, blue.main)] as [(CGFloat, Tone)] { shape(blob([(x - 4, 93), (x - 7, 85), (x - 2.5, 77), (x + 2.5, 77), (x + 7, 85), (x + 4, 93)], tension: 0.6), t, line: 0.9); shape(box(x - 4.5, 73, 9, 4.5, 2), t, shade: 0, line: 0.9) }
        default:
            if !rests { line([(6, 14), (10, 7), (4, 1), (8, -5)], 1.6, Hue.white) }
            handle(86, 34, 11, 13, 6, blue.main)
            tube([(22, 46), (10, 38), (7, 20)], 11, blue.main); shape(oval(6, 16, 6, 3.8), Hue.white, shade: 0, line: 0.8)
            let belly = blob([(50, 8), (78, 16), (87, 38), (74, 62), (26, 62), (13, 38), (22, 16)])
            shape(belly, Hue.white) {
                paint(box(0, 0, 100, 20, 0), blue.main); paint(box(0, 50, 100, 20, 0), blue.main); for y in [20, 50] as [CGFloat] { line([(0, y), (100, y)], 0.8, blue.deep) }
            }
            for x in [27, 61] as [CGFloat] { window(blob([(x, 46), (x, 31), (x + 6, 25), (x + 12, 31), (x + 12, 46)], tension: 0.4), dark: rests); line([(x + 6, 25), (x + 6, 46)], 0.7); line([(x, 36), (x + 12, 36)], 0.7); shape(box(x - 1.5, 45, 15, 3.4, 1), blue.deep, shade: 0, line: 0.7) }
            flower(50, 36, 9, red.main, petals: 6, heart: Hue.brass); for s in [-1, 1] as [CGFloat] { leafAt(50 + s * 5, 44, s > 0 ? 30 : 150, 8, PaintBox.green.main) }
            shape(blob([(29, 12), (38, 4), (50, 1), (62, 4), (71, 12), (50, 16)], tension: 0.6), blue.deep); shape(oval(50, -1, 5, 4.6), Hue.brass)
            for s in [-1, 1] as [CGFloat] { rope([(50 + s * 41, 70), (50 + s * 49.5, 72), (50 + s * 49, 84), (50 + s * 41, 84)], 5) }
            straw(62); crate(61)
            shape(blob([(38, 93), (38, 77), (50, 68), (62, 77), (62, 93)], tension: 0.45), blue.deep); window(oval(50, 78, 4.4, 4.4), dark: rests); knob(57, 86)
            for x in [16, 69] as [CGFloat] { window(box(x, 72, 15, 12, 2), dark: rests); line([(x + 7.5, 72), (x + 7.5, 84)], 0.7) }
        }
    }
}
