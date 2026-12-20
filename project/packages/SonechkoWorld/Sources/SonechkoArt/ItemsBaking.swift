import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Baking: low and round, golden on top

    func bakeItem(_ tier: Int) {
        let p = PaintBox.bake
        func steam(_ x: CGFloat, _ y: CGFloat) { line([(x, y), (x + 4, y - 6), (x - 1, y - 12), (x + 3, y - 18)], 1, Hue.white) }
        /// Icing that runs down the side between two points.
        func icing(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ deep: CGFloat) {
            let n = Int((x1 - x0) / 7), drips = (0...n).reversed().map { i -> (CGFloat, CGFloat) in (x0 + (x1 - x0) * CGFloat(i) / CGFloat(n), y + (i.isMultiple(of: 2) ? 4 : deep * (i % 3 == 0 ? 0.7 : 1))) }
            shape(blob([(x0, y - 4), (x1, y - 4)] + drips, tension: 0.6), Hue.white, shade: 0, line: 0.8)
        }

        switch tier {
        case 1:
            shape(blob([(29, 34), (65, 34), (72, 58), (71, 88), (47, 91), (23, 88), (22, 58)], tension: 0.5), p.pale.mixed(Hue.cream, 0.15)) {
                for y in [43, 82] as [CGFloat] { line([(15, y), (85, y)], 0.8, p.deep) }
            }
            shape(blob([(29, 32), (31, 18), (40, 10), (50, 15), (60, 8), (67, 20), (66, 33), (48, 39)], tension: 0.8), Hue.white, shade: 0.08)
            shape(blob([(26, 32), (48, 38), (69, 32), (71, 39), (48, 46), (24, 39)], tension: 0.5), p.main, shade: 0.1)
            shape(oval(47, 64, 15, 15), Hue.white, shade: 0, line: 0.8)
            line([(47, 75), (47, 54)], 1, p.deep); for s in [-1, 1] as [CGFloat] { for y in [57, 63, 69] as [CGFloat] { rotated(s * -35, 47 + s * 5, y) { shape(oval(47 + s * 5, y, 3.6, 2), p.main, shade: 0, line: 0.4) } } }
            for (x, y, r) in [(76, 84, 7), (84, 89, 6), (72, 91, 6)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x, y, r, r * 0.7), Hue.white) }
        case 2:
            shape(blob([(22, 58), (22, 38), (34, 24), (52, 18), (69, 25), (79, 39), (78, 58), (50, 64)]), Hue.cream, shade: 0.1) { paint(blob([(29, 41), (34, 32), (45, 25), (41, 33), (34, 44)], tension: 0.8), Hue.white) }
            for s in [-1, 1] as [CGFloat] { line([(50 + s * 12 - 4, 38), (50 + s * 12, 41), (50 + s * 12 + 4, 38)], 1.1); paint(oval(50 + s * 18, 45, 4, 2.4), PaintBox.cloth.deep) }
            line([(46, 45), (50, 47.5), (54, 45)], 1)
            shape(blob([(5, 53), (50, 61), (95, 53), (88, 77), (70, 93), (30, 93), (12, 77)], tension: 0.5), p.main) {
                for (y, t) in [(70, Hue.white), (80, p.deep)] as [(CGFloat, Tone)] { line([(0, y - 3), (50, y + 3), (100, y - 3)], 1.8, t) }
            }
            tube([(6, 53), (28, 59), (50, 61), (72, 59), (94, 53)], 7, p.pale)
        case 3:
            shape(blob([(6, 70), (10, 54), (28, 41), (50, 37), (72, 41), (90, 54), (94, 70), (88, 84), (70, 90), (30, 90), (12, 84)], tension: 0.7), p.main.mixed(p.deep, 0.5), shade: 0.12) {
                paint(blob([(14, 62), (20, 50), (36, 43), (46, 43), (34, 50), (24, 62)], tension: 0.8), p.main.light)
                for (x, y) in [(27, 68), (20, 76), (36, 80), (73, 56), (80, 68), (66, 80), (50, 83), (84, 77), (34, 57), (60, 45), (72, 72), (29, 47)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 1.7, 1.3), PaintBox.curio.deep) }
            }
            // The cross has opened in the oven.
            let cross = blob([(27, 49), (50, 56), (74, 48), (59, 62), (79, 75), (51, 68), (22, 77), (42, 62)], tension: 0.3)
            shape(cross, Hue.cream, shade: 0, line: 0.9); for (x, y) in [(38, 54), (50, 60), (62, 55), (47, 64), (66, 70), (35, 71), (56, 65)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 1.8, 1.2), Hue.straw) }
            for x in [34, 50, 66] as [CGFloat] { steam(x, x == 50 ? 30 : 35) }
        case 4:
            shape(blob([(22, 50), (30, 34), (50, 30), (80, 26), (92, 34), (94, 52), (90, 74), (40, 90), (24, 86)], tension: 0.5), p.main) {
                for x in [56, 70, 84] as [CGFloat] { paint(blob([(x - 6, 52), (x - 2, 34), (x + 4, 32), (x + 1, 50)], tension: 0.8), p.pale); line([(x - 7, 52), (x - 3, 34)], 0.7, p.deep) }
            }
            func slice(_ x: CGFloat, _ y: CGFloat, _ t: Tone) {
                let s = blob([(x - 17, y + 36), (x - 18, y + 14), (x - 20, y + 5), (x - 12, y - 4), (x, y - 6), (x + 12, y - 4), (x + 20, y + 5), (x + 18, y + 14), (x + 17, y + 36)], tension: 0.4)
                shape(s, t, shade: 0)
                moved(x, y + 15.5, scale: 0.8) { paint(blob([(-17, 20.5), (-18, -1.5), (-19, -10), (-12, -19), (0, -21), (12, -19), (19, -10), (18, -1.5), (17, 20.5)], tension: 0.4), Hue.cream); for (a, b) in [(-7, -8), (6, -12), (2, 2), (-8, 10), (10, 8)] as [(CGFloat, CGFloat)] { paint(oval(a, b, 1.9, 1.4), Hue.straw) } }
            }
            slice(38, 50, p.main)
            rotated(-14, 27, 70) { slice(25, 54, p.deep) }
        case 5:
            shape(poly([(16, 66), (84, 66), (90, 94), (10, 94)]), Hue.white, shade: 0.05) {
                for y in [86, 91] as [CGFloat] { line([(0, y), (100, y)], 1, PaintBox.toy.main) }
                for i in 0..<8 { let x = 13 + CGFloat(i) * 10.5; paint(poly([(x, 76), (x + 4, 80.5), (x, 85), (x - 4, 80.5)]), PaintBox.toy.main) }
            }
            for i in 0..<11 {
                let a = CGFloat(i) / 11 * 2 * .pi - 1.2, r: CGFloat = 28
                func at(_ t: CGFloat, _ r: CGFloat) -> (CGFloat, CGFloat) { (50 + cos(t) * r, 43 + sin(t) * r * 0.92) }
                shape(blob([at(a - 0.1, r - 9), at(a + 0.14, r + 4), at(a + 0.48, r + 11), at(a + 0.92, r + 6), at(a + 0.72, r - 6), at(a + 0.32, r - 11)], tension: 0.9), i.isMultiple(of: 2) ? p.main : p.pale, shade: 0.14)
            }
            for (x, y) in [(31, 22), (70, 25), (77, 52), (25, 56), (52, 12)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.4, 1.6), Hue.cream) }
        case 6:
            shape(blob([(11, 66), (89, 66), (78, 90), (22, 90)], tension: 0.25), Hue.white) { line([(12, 81), (88, 81)], 2, PaintBox.clay.deep) }
            shape(oval(50, 62, 41, 16), PaintBox.berry.main, shade: 0) {
                for d in stride(from: CGFloat(-32), through: 32, by: 16) { for s in [-1, 1] as [CGFloat] { let strip = poly([(50 + d - s * 17 - 4, 80), (50 + d - s * 17 + 4, 80), (50 + d + s * 17 + 4, 44), (50 + d + s * 17 - 4, 44)]); paint(strip, s > 0 ? p.pale : p.main); outline(strip, 0.5) } }
            }
            for i in 0..<22 { let a = CGFloat(i) / 22 * 2 * .pi; shape(oval(50 + cos(a) * 41, 62 + sin(a) * 16.5, 5.8, 4.4), i.isMultiple(of: 2) ? p.main : p.pale, shade: 0.1, line: 0.7) }
            steam(36, 38); steam(52, 35); steam(66, 39)
        case 7:
            // A slice of honey cake, leaning as a whole.
            shape(oval(50, 88, 43, 6.5), Hue.white, shade: 0.1); outline(oval(50, 87, 34, 4.2), 0.6, PaintBox.clay.deep)
            rotated(-5, 50, 88) {
                let side = poly([(19, 35), (80, 29), (80, 83), (19, 88)])
                shape(side, p.main, shade: 0) {
                    for i in 0..<7 {
                        let y = 36.4 + CGFloat(i) * 7.6
                        paint(poly([(10, y + 4.5), (90, y - 2.5), (90, y + 0.8), (10, y + 7.8)]), Hue.white)
                        paint(poly([(10, y + 0.4), (90, y - 6.6), (90, y - 4.6), (10, y + 2.4)]), p.deep)
                    }
                }
                shape(poly([(19, 35), (58, 12), (80, 29)]), Hue.cream, shade: 0) {
                    for (x, y, r) in [(30, 32, 2.6), (40, 26, 2), (48, 30, 3), (56, 20, 2.4), (62, 27, 2.6), (72, 26, 2), (38, 32, 1.8), (54, 26, 1.8), (66, 22, 1.8), (24, 33, 1.6)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x, y, r, r * 0.75), x.truncatingRemainder(dividingBy: 4) == 0 ? p.deep : p.main) }
                }
                outline(side)
                raspberry(57, 15, 9)
            }
            for (x, y) in [(88, 84), (14, 91), (80, 91)] as [(CGFloat, CGFloat)] { dot(x, y, 1.7, p.deep) }
        case 8:
            shape(poly([(44, 84), (56, 84), (62, 93), (38, 93)]), PaintBox.party.pale); shape(oval(50, 83, 46, 7), PaintBox.party.pale, shade: 0.1)
            for (x, y, w, h) in [(10, 59, 80, 23), (26, 40, 48, 21)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                shape(box(x, y, w, h, 4), y > 50 ? p.deep : p.main)
                for i in 0..<Int(w / 13) { shape(heart(x + 8.5 + CGFloat(i) * 12.6, y + h - 6.5, 3.4), y > 50 ? PaintBox.party.pale : PaintBox.party.deep, shade: 0, line: 0.5) }
                icing(x, x + w, y + 1, 7)
            }
            for (x, t) in [(37, PaintBox.party.main), (50, PaintBox.clay.main), (63, PaintBox.green.main)] as [(CGFloat, Tone)] { shape(box(x - 2.4, 25, 4.8, 14, 1), t, shade: 0, line: 0.8); flame(x, 18, 0.6) }
        case 9: gingerbreadHouse()
        case 10: creamPuffTower()
        case 11: threeStoreyCake()
        default: korovai()
        }
    }

    private func gingerbreadHouse() {
        let p = PaintBox.bake, sweets = [PaintBox.party.main, PaintBox.clay.main, Hue.brass, PaintBox.green.main, PaintBox.toy.main]
        shape(oval(48, 91, 45, 5.6), PaintBox.wood.main, shade: 0)
        shape(box(64, 14, 10, 22, 1), p.deep) { for y in stride(from: CGFloat(12), to: 40, by: 7) { paint(poly([(62, y + 4), (76, y), (76, y + 3.4), (62, y + 7.4)]), PaintBox.toy.main) } }
        shape(frilled([(62, 11), (76, 11), (76, 16), (62, 16)], [0, 0, 3, 0], 2), Hue.white, shade: 0, line: 0.9)
        let bites = ([(79, 60, 7), (74, 69, 7), (80, 77, 6)] as [(CGFloat, CGFloat, CGFloat)]).map { oval($0, $1, $2, $2) }
        let wall = bites.reduce(poly([(19, 46), (77, 46), (77, 91), (19, 91)])) { $0.subtracting($1) }
        shape(wall, p.deep, shade: 0.08) { for b in bites { outline(b, 3.4, p.pale) } }
        paint(poly([(48, 22), (80, 53), (16, 53)]), p.deep)
        shape(frilled([(6, 51), (48, 9), (90, 51), (84, 55), (48, 19.5), (12, 55)], [0, 0, 0, 5, 5, 0], 2.6), Hue.white, shade: 0)
        for s in [-1, 1] as [CGFloat] { for i in 0..<5 { let t = CGFloat(i) / 5 + 0.12; dot(48 + s * t * 38, 15 + t * 37, 2.1, sweets[(i + (s > 0 ? 2 : 0)) % 5]) } }
        shape(heart(48, 35, 5.4), Hue.white, shade: 0, line: 0.8)
        shape(blob([(38, 91), (38, 70), (43, 63), (48, 61), (53, 63), (58, 70), (58, 91)], tension: 0.4), Hue.white, shade: 0)
        shape(blob([(41, 90), (41, 71), (48, 65), (55, 71), (55, 90)], tension: 0.4), p.pale, shade: 0, line: 0.8); dot(52, 79, 1.5, sweets[0])
        shape(box(23.5, 61, 11, 13, 1.5), PaintBox.light.main, shade: 0, line: 0.8); outline(box(23.5, 61, 11, 13, 1.5), 1.6, Hue.white); line([(29, 61), (29, 74)], 1.4, Hue.white); line([(23.5, 67.5), (34.5, 67.5)], 1.4, Hue.white)
        for (x, y) in [(84, 88), (89, 91), (80, 91)] as [(CGFloat, CGFloat)] { dot(x, y, 1.6, p.deep) }
        shape(frilled([(74, 95.5), (12, 94.5), (4, 91), (7, 88), (36, 88), (64, 88), (76, 91)], [0, 0, 0, 3, 3, 1, 0], 2.4), Hue.white, shade: 0)
        for (x, t) in [(13, sweets[0]), (26, sweets[3]), (70, sweets[1])] as [(CGFloat, Tone)] { shape(blob([(x - 5, 90), (x - 3.6, 83), (x, 81), (x + 3.6, 83), (x + 5, 90)], tension: 0.5), t, shade: 0.12, line: 0.9) }
    }

    private func creamPuffTower() {
        let p = PaintBox.bake, pink = PaintBox.party
        func puff(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
            shape(oval(x, y, r, r * 0.92), t, shade: 0.14, line: 0.95) {
                line([(x - r * 1.1, y + r * 0.14), (x - r * 0.4, y + r * 0.4), (x + r * 0.4, y + r * 0.4), (x + r * 1.1, y + r * 0.14)], 1.2, Hue.white)
                paint(oval(x - r * 0.28, y - r * 0.44, r * 0.34, r * 0.17), p.pale)
            }
        }
        shape(oval(48, 90, 42, 6), PaintBox.clay.main, shade: 0.08); shape(oval(48, 89, 35, 4), Hue.white, shade: 0, line: 0.5)
        for (row, n) in [5, 4, 4, 3, 2, 1].enumerated() {
            let y = 80 - CGFloat(row) * 12, r = 9.4 - CGFloat(row) * 0.4
            for c in 0..<n { puff(46 + (CGFloat(c) - CGFloat(n - 1) / 2) * r * 1.8, y, r, [p.main.mixed(p.pale, 0.35), p.main, p.main][(row * 2 + c) % 3]) }
        }
        shape(blob([(46, 11), (53, 14), (57, 21), (63, 28), (65, 37), (61, 40), (57.5, 33), (53, 34), (52.5, 45), (47, 48), (43.5, 42), (43, 33), (38, 33), (35.5, 42), (30.5, 41), (31, 31), (36, 22), (40, 14)], tension: 0.7), pink.pale, shade: 0.06, line: 0.95) {
            for (x, y, t) in [(43, 18, Hue.white), (50, 20, pink.deep), (46, 28, Hue.brass), (38, 27, pink.deep), (58, 30, Hue.white), (48, 40, pink.deep)] as [(CGFloat, CGFloat, Tone)] { dot(x, y, 1.2, t) }
        }
        line([(46, 13), (47, 2)], 1.1, Hue.straw.deep); shape(poly([(47, 2), (60, 5.4), (47, 9)]), Hue.brass, shade: 0, line: 0.9)
        for (x, y) in [(29, 70), (61, 60), (69, 78)] as [(CGFloat, CGFloat)] { flower(x, y, 4.6, Hue.white, petals: 5, heart: pink.main) }
        puff(87.5, 85, 7.6, p.main)
    }

    private func threeStoreyCake() {
        let p = PaintBox.bake, chocolate: Tone = 0x603D31, mid: CGFloat = 49
        func storey(_ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ walls: () -> Void = {}) {
            let r = w / 2, flat = w * 0.085, drips: [CGFloat] = [8, 12, 7, 10, 13]
            func rim(_ t: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: mid - cos(t * .pi) * r, y: y + sin(t * .pi) * flat) }
            let side = path { c in
                c.move(to: rim(0, y - h)); c.addLine(to: rim(0, y))
                for k in 1...12 { c.addLine(to: rim(CGFloat(k) / 12, y)) }
                c.addLine(to: rim(1, y - h)); c.closeSubpath()
            }
            shape(side, p.main, shade: 0.07, inside: walls)
            let n = Int(w / 7.5), glaze = path { c in
                c.move(to: rim(0, y - h))
                for k in 0..<n {
                    let a = rim(CGFloat(k) / CGFloat(n), y - h), b = rim(CGFloat(k + 1) / CGFloat(n), y - h), deep = drips[k % 5]
                    c.addCurve(to: b, control1: CGPoint(x: a.x, y: a.y + deep), control2: CGPoint(x: b.x, y: b.y + deep))
                }
                for k in (0..<12).reversed() { let a = rim(CGFloat(k) / 12, y - h); c.addLine(to: CGPoint(x: a.x, y: 2 * (y - h) - a.y)) }
                c.closeSubpath()
            }
            shape(glaze, chocolate, shade: 0)
            let beads = Int(w / 6)
            for k in 0...beads { let a = rim(CGFloat(k) / CGFloat(beads), y); shape(oval(a.x, a.y - 1, 2.8, 2.5), Hue.white, shade: 0, line: 0.7) }
        }
        func berry(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(oval(x, y, r, r), PaintBox.berry.main, shade: 0.16, line: 0.85); dot(x - r * 0.34, y - r * 0.36, r * 0.24, Hue.white) }
        shape(oval(mid, 88, 45, 6.4), Hue.white, shade: 0.06)
        storey(85, 76, 22) { for x in [22, 34] as [CGFloat] { shape(blob([(x - 3.4, 84), (x - 3.4, 78), (x, 75), (x + 3.4, 78), (x + 3.4, 84)], tension: 0.4), PaintBox.light.main, shade: 0, line: 0.8) } }
        storey(60, 54, 20); storey(38, 34, 17)
        for i in 0..<5 { let x = 48 + CGFloat(i) * 5.4, y = 91 - CGFloat(i) * 5.2; shape(box(x, y - 6, 8, 7, 1), Hue.straw, shade: 0.06, line: 0.85); line([(x + 1.6, y - 3), (x + 6.4, y - 3)], 0.5, Hue.straw.deep) }
        berry(40, 17, 5); berry(59, 17, 5)
        shape(blob([(41.5, 20), (44, 14), (49, 7.5), (54, 14), (56.5, 20), (49, 22)], tension: 0.7), Hue.white, shade: 0.1); berry(49.4, 6, 3.6)
        for (a, b) in [((63, 59), (57.6, 56.6)), ((65, 59), (70.6, 55)), ((63, 62), (61.8, 66.6)), ((65, 62), (67, 66.4))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { tube([a, b], 3.4, p.deep, line: 0.8) }
        shape(oval(64, 60, 3.6, 4.4), p.deep, shade: 0, line: 0.8); shape(oval(64, 52, 4.4, 4.2), p.deep, shade: 0, line: 0.8)
        for x in [62.4, 65.6] as [CGFloat] { dot(x, 51.4, 0.7, Hue.white) }
        line([(62.2, 53.4), (64, 54.4), (65.8, 53.4)], 0.6, Hue.white)
    }

    private func korovai() {
        let p = PaintBox.bake, red = PaintBox.toy.main, green = PaintBox.green
        func ear(_ x: CGFloat, _ y: CGFloat, _ tilt: CGFloat) {
            rotated(tilt, x, y) {
                line([(x, y + 34), (x, y)], 1.4, Hue.brass.deep)
                for k in 0..<4 { for s in [-1, 1] as [CGFloat] { rotated(s * 28, x + s * 2.4, y + CGFloat(k) * 5) { shape(oval(x + s * 2.4, y + CGFloat(k) * 5, 1.9, 3.6), Hue.brass, shade: 0, line: 0.7) } } }
                shape(oval(x, y - 4, 1.9, 3.6), Hue.brass, shade: 0, line: 0.7)
            }
        }
        func braid(_ y: CGFloat, _ n: Int, _ size: CGFloat) {
            for i in 0..<n {
                let t = (CGFloat(i) + 0.5) / CGFloat(n) * 2 - 1, x = 50 + sin(t * 1.45) * 40, v = y + 8 * cos(t * 1.5), odd = !i.isMultiple(of: 2)
                rotated(odd ? -32 : 32, x, v) { shape(oval(x, v, size * (0.55 + 0.45 * cos(t * 1.4)), size * 0.5), odd ? p.pale : p.main, shade: 0.12, line: 0.9) }
            }
        }
        for s in [-1, 1] as [CGFloat] { ear(50 + s * 33, 14, s * 22); ear(50 + s * 41, 25, s * 36) }
        shape(frilled([(8, 77), (92, 77), (96, 94), (4, 94)], [0, 0, 12, 0], 1.6), Hue.white, shade: 0.05) {
            for y in [85.6, 91] as [CGFloat] { line([(0, y), (100, y)], 1, red) }
            for i in 0..<13 { let x = 6 + CGFloat(i) * 7.4; paint(poly([(x, 85.8), (x + 2.5, 88.3), (x, 90.8), (x - 2.5, 88.3)]), red) }
        }
        shape(blob([(9, 74), (10, 54), (21, 39), (50, 32), (79, 39), (90, 54), (91, 74), (78, 83), (50, 86), (22, 83)], tension: 0.6), p.main) { paint(blob([(20, 46), (34, 37), (52, 35), (40, 41), (28, 49)]), p.pale) }
        braid(73, 13, 8); braid(54.5, 13, 7)
        for s in [-1, 1] as [CGFloat] {
            for (dx, y, a) in [(17, 37, 24), (24, 41, 2), (21, 33, -30)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(50 + s * dx, y, s > 0 ? a : 180 - a, 12, green.deep) }
            for (dx, y) in [(19, 42), (23, 38.6), (24.6, 43.4)] as [(CGFloat, CGFloat)] { shape(oval(50 + s * dx, y, 2.7, 2.7), red, shade: 0, line: 0.7); dot(50 + s * dx - 0.8, y - 0.9, 0.7, Hue.white) }
        }
        for (x, y, r) in [(38.5, 46, 6.2), (61.5, 46, 6.2), (50, 43, 8)] as [(CGFloat, CGFloat, CGFloat)] {
            shape(wavy(x, y, r, r * 0.92, 6, dip: 0.88), p.pale, shade: 0.1, line: 0.9)
            line([(x - r * 0.6, y + r * 0.1), (x - r * 0.1, y - r * 0.55), (x + r * 0.5, y - r * 0.1), (x + r * 0.15, y + r * 0.45), (x - r * 0.3, y + r * 0.2), (x, y - r * 0.12)], 0.8, p.deep)
        }
        for s in [-1, 1] as [CGFloat] { moved(50 + s * 12.6, 27, scale: 0.9) { bird(0, 0, -s, p.main) } }
        for k in 0..<8 { let a = CGFloat(k) * .pi / 4; line([(50 + cos(a) * 4.6, 12 + sin(a) * 4.6), (50 + cos(a) * 7.4, 12 + sin(a) * 7.4)], 1.5, Hue.brass.deep) }
        shape(oval(50, 12, 3.8, 3.8), Hue.brass, shade: 0, line: 0.9)
    }
}
