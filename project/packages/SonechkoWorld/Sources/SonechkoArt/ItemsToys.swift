import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Toys: built from circles, painted red

    func toyItem(_ tier: Int) {
        let p = own(.toy)
        func wheel(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            shape(oval(x, y, r, r), p.deep)
            shape(oval(x, y, r * 0.45, r * 0.45), Hue.brass, shade: 0, line: 0.7)
        }

        switch tier {
        case 1:
            let thread = Hue.brass
            tube([(5, 19), (10, 35), (20, 48)], 3.6, thread, line: 0.85)
            shape(oval(50, 57, 35, 33), p.main, shade: 0.12) {
                for (x, y, r) in [(28, 47, 5.4), (45, 34, 5), (31, 70, 5.4), (50, 57, 6), (52, 79, 5.2), (70, 73, 5), (17, 60, 4)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x, y, r, r), Hue.cream) }
                paint(blob([(23, 43), (29, 33), (39, 28), (35, 35), (28, 44)], tension: 0.8), p.pale.light)
            }
            // Through the hole on this side, out again behind.
            rotated(24, 73, 45) { shape(oval(73, 45, 8.4, 12), p.pale, shade: 0); shape(oval(73.6, 45, 5.2, 8.4), p.deep.deep, shade: 0, line: 0.7) }
            tube([(95, 17), (89, 32), (74, 45)], 3.6, thread, line: 0.85)
        case 2:
            rotated(32, 50, 50) {
                tube([(50, 48), (50, 80)], 7, Hue.straw)
                outline(oval(50, 90, 8, 8), 3, Hue.straw); outline(oval(50, 90, 10, 10), 0.8); outline(oval(50, 90, 6, 6), 0.7)
                for s in [-1, 1] as [CGFloat] { shape(blob([(50, 55), (50 + s * 15, 48), (50 + s * 16, 61)], tension: 0.9), Hue.cream, shade: 0.1, line: 0.9) }
                shape(oval(50, 27, 25, 24), p.main) { paint(box(20, 21, 60, 12, 0), Hue.cream); for x in [32, 44, 56, 68] as [CGFloat] { dot(x, 27, 2.6, p.deep) } }
            }
            for l in [[(92, 12), (97, 22), (96, 34)], [(44, 8), (36, 12), (32, 20)]] as [[(CGFloat, CGFloat)]] { line(l, 1) }
        case 3:
            func block(_ x: CGFloat, _ y: CGFloat, _ t: Tone, _ tilt: CGFloat, _ letter: () -> Void) {
                rotated(tilt, x, y) {
                    shape(box(x - 18, y - 18, 36, 36, 5), t, shade: 0.1)
                    shape(box(x - 12.5, y - 12.5, 25, 25, 3), Hue.cream, shade: 0, line: 0.5)
                    letter()
                }
            }
            block(25, 72, p.main, 0) { line([(18, 80), (25, 63), (32, 80)], 1.9, p.deep, smooth: false); line([(21, 75), (29, 75)], 1.7, p.deep) }
            block(66, 73, p.pale, 3) { line([(72, 67), (66, 64), (60, 70), (61, 78), (67, 81), (73, 79)], 1.9, p.deep); line([(61, 73), (69, 73)], 1.7, p.deep) }
            block(45, 33, p.main, -11) { line([(45, 31), (45, 42)], 2, p.deep); for s in [-1, 1] as [CGFloat] { dot(45 + s * 4.4, 25.5, 2.1, p.deep) } }
        case 4:
            rotated(11, 50, 60) {
                tube([(50, 8), (50, 34)], 5, Hue.straw, line: 0.9)
                shape(oval(50, 8, 6.5, 5.5), p.main)
                shape(blob([(50, 26), (74, 33), (88, 46), (76, 62), (50, 92), (24, 62), (12, 46), (26, 33)], tension: 0.4), p.main) {
                    paint(blob([(0, 36), (50, 45), (100, 36), (100, 48), (50, 60), (0, 48)]), Hue.cream)
                    for x in [20, 35, 50, 65, 80] as [CGFloat] { dot(x, 52.5 - abs(x - 50) * 0.18, 3.2, PaintBox.wool.main) }
                    paint(blob([(0, 58), (50, 70), (100, 58), (100, 63), (50, 76), (0, 63)]), Hue.brass)
                }
            }
            for l in [[(8, 62), (4, 72), (10, 80)], [(90, 72), (93, 82), (86, 89)]] as [[(CGFloat, CGFloat)]] { line(l, 1) }
        case 5:
            for s in [-1, 1] as [CGFloat] {
                shape(oval(50 + s * 23, 82, 14, 11), p.main); shape(oval(50 + s * 24, 83, 7.5, 6), Hue.cream, shade: 0, line: 0.5)
                rotated(s * 24, 50 + s * 25, 58) { shape(oval(50 + s * 25, 58, 8.5, 14), p.main) }
                shape(oval(50 + s * 19, 13, 10, 10), p.main); paint(oval(50 + s * 19, 14, 5.6, 5.6), Hue.cream)
            }
            shape(oval(50, 68, 24, 24), p.main) { paint(oval(50, 72, 15, 16), Hue.cream) }
            shape(oval(50, 32, 27, 23), p.main, shade: 0.1); paint(oval(50, 40, 12.5, 9), Hue.cream)
            for s in [-1, 1] as [CGFloat] { dot(50 + s * 10, 29, 2.7, Hue.ink.deep); paint(oval(50 + s * 17, 37, 4, 2.4), p.pale) }
            paint(oval(50, 36, 3.8, 2.7), Hue.ink.deep); line([(46, 43), (50, 45), (54, 43)], 0.8)
            for s in [-1, 1] as [CGFloat] { shape(blob([(50, 55), (50 + s * 14, 49), (50 + s * 14, 62)], tension: 0.7), PaintBox.clay.main, shade: 0, line: 0.9) }
            shape(oval(50, 55.5, 4, 3.6), PaintBox.clay.deep, shade: 0, line: 0.8)
            for (x, y) in [(60, 74), (64, 80)] as [(CGFloat, CGFloat)] { line([(x - 3, y), (x + 3, y - 1)], 0.8, p.deep) }
        case 6:
            for (x, y, r) in [(22, 18, 6), (34, 10, 8), (50, 8, 6)] as [(CGFloat, CGFloat, CGFloat)] { shape(oval(x, y, r, r * 0.85), Hue.white, shade: 0.1, line: 0.8) }
            shape(box(50, 34, 40, 42, 4), p.main); shape(box(58, 42, 22, 17, 3), Hue.cream, shade: 0, line: 0.8); line([(69, 42), (69, 59)], 0.7)
            shape(box(45, 26, 50, 9, 4), PaintBox.wool.main)
            shape(blob([(14, 50), (58, 50), (58, 76), (14, 76), (9, 63)], tension: 0.35), p.main) { for x in [26, 42] as [CGFloat] { paint(box(x, 46, 4.5, 34, 0), Hue.brass) } }
            shape(oval(13, 63, 6, 11), Hue.cream, shade: 0, line: 0.8)
            shape(blob([(20, 50), (16, 28), (36, 28), (32, 50)], tension: 0.25), Hue.brass)
            shape(box(4, 74, 90, 7, 3), p.deep, shade: 0)
            wheel(22, 83, 9); wheel(42, 83, 9); wheel(74, 80, 12)
        case 7: rockingHorse(52.5, 92, 0.92, coat: p.main, mane: Hue.cream, rocker: Hue.brass, cloth: Fabric(Hue.cream, .dots, accent: PaintBox.wool.main))
        case 8: dollsHouse()
        case 9: puppetTheatre()
        default: toyVillage()
        }
    }

    func dollsHouse(of home: Likeness? = nil) {
        let p = own(.toy)
        shape(box(66, 12, 10, 22, 1), p.deep, shade: 0)
        shape(box(13, 40, 74, 50, 2), p.main)
        shape(poly([(5, 43), (50, 6), (95, 43)]), p.deep, shade: 0.08) { for r in 0..<5 { for c in 0..<11 { outline(oval(0 + CGFloat(c) * 10 + CGFloat(r % 2) * 5, 8 + CGFloat(r) * 8, 5, 4.4), 0.5, p.pale) } } }
        shape(oval(50, 29, 7.5, 7.5), Hue.cream, shade: 0, line: 0.9); line([(50, 22), (50, 36)], 0.6); line([(43, 29), (57, 29)], 0.6)
        var rooms: [(CGFloat, CGFloat, Tone)] = [(18, 46, Hue.cream), (52, 46, PaintBox.light.main), (18, 69, PaintBox.clay.pale), (52, 69, PaintBox.curio.main)]
        // Below are the first room and the kitchen, above them the nursery and the attic, as at home.
        if let home { for (i, room) in [2, 3, 0, 1].enumerated() where home.rooms.indices.contains(room) { rooms[i].2 = home.rooms[room] } }
        for (x, y, t) in rooms { shape(box(x, y, 30, 19, 1.5), t, shade: 0.06, line: 0.9) }
        shape(box(21, 56, 18, 7, 2), PaintBox.wood.pale, shade: 0, line: 0.6); shape(box(21, 53, 7, 5, 2), Hue.white, shade: 0, line: 0.6)
        line([(67, 46), (67, 52)], 0.6); shape(poly([(62, 57), (72, 57), (69, 51), (65, 51)]), Hue.white, shade: 0, line: 0.6)
        shape(box(25, 79, 16, 2.6, 1), PaintBox.wood.main, shade: 0, line: 0.6); line([(33, 81), (33, 87)], 1)
        for (x, r) in [(61, 2.6), (70, 2.6)] as [(CGFloat, CGFloat)] { paint(oval(x, 79, r, r), Hue.white) ; dot(x + 0.5, 79, 1.1) }
        shape(box(8, 88, 84, 5, 2), PaintBox.green.main, shade: 0)
    }

    private func puppetTheatre() {
        let p = own(.toy)
        func sock(_ x: CGFloat, _ y: CGFloat) {
            tube([(x, y + 20), (x - 1, y + 8), (x + 1, y - 1)], 12, Hue.cream, line: 0.95)
            for d in [7, 13] as [CGFloat] { line([(x - 6.6, y + d + 0.6), (x + 5.6, y + d)], 2.6, PaintBox.wool.main) }
            shape(blob([(x + 7, y + 3), (x + 16, y + 4), (x + 17, y + 7), (x + 8, y + 9)], tension: 0.5), PaintBox.berry.pale, shade: 0, line: 0.8)
            shape(blob([(x - 6, y + 2), (x - 6, y - 7), (x + 1, y - 11), (x + 12, y - 7), (x + 18, y - 2), (x + 17, y + 3), (x + 8, y + 4.5), (x, y + 6)], tension: 0.7), Hue.cream, shade: 0.1, line: 0.95) { paint(oval(x + 18, y - 1, 6, 7), PaintBox.wool.main) }
            for d in [1, 7] as [CGFloat] { shape(oval(x + d, y - 10.4 + d * 0.16, 3.2, 3.2), Hue.white, shade: 0, line: 0.8); dot(x + d + 0.8, y - 10 + d * 0.16, 1.3) }
        }
        func spoon(_ x: CGFloat, _ y: CGFloat) {
            line([(x, y + 24), (x, y + 10)], 3, PaintBox.wood.pale.shade)
            shape(poly([(x, y + 9.4), (x + 7.5, y + 24), (x - 7.5, y + 24)]), PaintBox.clay.main, shade: 0.1, line: 0.9)
            shape(oval(x, y, 6.8, 8.8), PaintBox.wood.pale, shade: 0.12)
            for s in [-1, 1] as [CGFloat] {
                dot(x + s * 2.6, y - 1.2, 1.1); paint(oval(x + s * 4, y + 2.4, 1.5, 1), PaintBox.cloth.deep)
                shape(blob([(x, y + 10.8), (x + s * 5.4, y + 7.8), (x + s * 5.4, y + 13.8)], tension: 0.7), Hue.brass, shade: 0, line: 0.8)
            }
            line([(x - 2.4, y + 3.2), (x, y + 5), (x + 2.4, y + 3.2)], 0.9)
        }

        for (x, s) in [(17, -1), (83, 1)] as [(CGFloat, CGFloat)] { line([(x, 20), (x, 3)], 1.4, Hue.brass.deep); shape(poly([(x, 3.5), (x + s * 10.5, 7), (x, 11)]), p.pale, shade: 0, line: 0.9) }
        shape(box(24, 20, 52, 46, 1), PaintBox.paper.deep, shade: 0)
        for (x, y, r) in [(40, 34, 2.8), (50, 31, 2), (63, 33, 2.4)] as [(CGFloat, CGFloat, CGFloat)] { star(x, y, r, PaintBox.light.main, line: 0) }
        sock(38, 49); spoon(64, 47)
        for s in [-1, 1] as [CGFloat] {
            shape(blob([(50 + s * 28, 22), (50 + s * 11, 23), (50 + s * 18.5, 34), (50 + s * 24, 46), (50 + s * 21.5, 56), (50 + s * 23, 67), (50 + s * 28, 67)], tension: 0.5), p.main, shade: 0.1) { for d in [24, 19.5] as [CGFloat] { line([(50 + s * d, 24), (50 + s * 26, 46), (50 + s * (d + 3), 66)], 0.7, p.deep) } }
            tube([(50 + s * 28.4, 47.5), (50 + s * 22.6, 48)], 4, Hue.brass, line: 0.8)
        }
        shape(frilled([(27, 69), (73, 69), (75, 92.5), (25, 92.5)], [0, 0, 5, 0], 2.8), p.main) { for x in [32, 41, 50, 59, 68] as [CGFloat] { paint(poly([(x - 1.2, 66), (x + 1.2, 66), (x + 1.3 + (x - 50) * 0.05, 98), (x - 1.3 + (x - 50) * 0.05, 98)]), Hue.cream) } }
        wood(box(16, 64, 68, 7, 2.5), p.pale, grain: 0)
        shape(frilled([(20, 20), (80, 20), (80, 27), (20, 27)], [0, 0, 6, 0], 3.4), p.deep, shade: 0.06)
        shape(blob([(9.5, 23.5), (12, 15), (24, 15), (34, 9), (50, 4), (66, 9), (76, 15), (88, 15), (90.5, 23.5)], tension: 0.5), p.main)
        shape(oval(50, 14, 14, 6.8), Hue.cream, shade: 0, line: 0.8); star(50, 14, 6, Hue.brass, line: 0.9)
    }

    private func toyVillage() {
        let p = own(.toy), leaf = PaintBox.green
        func house(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ wall: Tone, _ roof: Tone, lit: Bool = true) {
            shape(box(x - w / 2, y - h, w, h, 1), wall, shade: 0.1, line: 0.95)
            shape(poly([(x - w / 2 - 3.6, y - h + 1.4), (x, y - h - w * 0.72), (x + w / 2 + 3.6, y - h + 1.4)]), roof, shade: 0.1, line: 0.95)
            if lit { shape(box(x - 2.4, y - h + 4, 4.8, 5.4, 0.6), PaintBox.light.main, shade: 0, line: 0.7) }
        }
        func fir(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) { line([(x, y), (x, y - 5 * k)], 1.8, Hue.bark); for (d, w) in [(4, 7), (10, 5.4)] as [(CGFloat, CGFloat)] { shape(poly([(x - w * k, y - d * k), (x + w * k, y - d * k), (x, y - (d + 11) * k)]), leaf.deep, shade: 0.1, line: 0.9) } }
        shape(oval(50, 81, 46, 14), p.deep, shade: 0); shape(oval(50, 76.6, 46, 14), p.main, shade: 0.04)
        shape(oval(50, 75, 33, 7.6), leaf.main, shade: 0, line: 0.7)
        outline(oval(50, 77, 39.6, 10.6), 2.6, Hue.cream)

        shape(poly([(66, 72), (83, 72), (80, 38), (69, 38)]), p.pale, shade: 0.12); shape(poly([(65, 39.4), (74.5, 25), (84, 39.4)]), p.main, shade: 0.1)
        shape(box(72, 52, 5, 6, 0.6), PaintBox.light.main, shade: 0, line: 0.7)
        for k in 0..<4 { rotated(CGFloat(k) * 90 + 24, 74.5, 36) { shape(poly([(73.5, 34), (75.5, 34), (79.5, 12.6), (73, 12.6)]), Hue.cream, shade: 0, line: 0.8); line([(74.5, 34), (74, 12.6)], 0.7) } }
        shape(oval(74.5, 36, 2.2, 2.2), Hue.brass, shade: 0, line: 0.8)
        fir(12, 71, 1); house(26, 71, 18, 14, Hue.cream, p.main); fir(62, 70, 0.8); fir(90, 73, 0.75)
        house(47, 68, 18, 33, p.pale, p.deep, lit: false)
        shape(oval(47, 44, 5.4, 5.4), Hue.white, shade: 0, line: 0.9); line([(47, 44), (47, 40.6)], 1); line([(47, 44), (49.6, 45)], 1)
        shape(blob([(43.4, 68), (43.4, 59), (47, 55.6), (50.6, 59), (50.6, 68)], tension: 0.4), Hue.brass, shade: 0, line: 0.8)

        for (x, t) in [(51, Hue.brass), (67, PaintBox.clay.main)] as [(CGFloat, Tone)] { shape(box(x - 6.6, 80, 13.2, 8.4, 1.5), t, shade: 0.08, line: 0.95); for d in [-3.4, 3.4] as [CGFloat] { shape(oval(x + d, 89.6, 2.6, 2.6), p.deep, shade: 0, line: 0.8) } }
        shape(box(31, 73, 11, 15.4, 1.5), p.main, shade: 0.08, line: 0.95); shape(box(21, 79, 13, 9.4, 2), p.main, shade: 0.08, line: 0.95); shape(box(23, 72, 4.6, 7.4, 1), Hue.brass, shade: 0, line: 0.8)
        shape(box(33.6, 75.8, 5.8, 5, 0.6), Hue.cream, shade: 0, line: 0.7); for x in [25.6, 36.6] as [CGFloat] { shape(oval(x, 89.4, 3.4, 3.4), p.deep, shade: 0, line: 0.8) }
        for (x, y, r) in [(21, 66, 3.4), (14, 60, 4.4)] as [(CGFloat, CGFloat, CGFloat)] { shape(wavy(x, y, r, r * 0.9, 6, dip: 0.86), Hue.white, shade: 0, line: 0.8) }
    }
}
