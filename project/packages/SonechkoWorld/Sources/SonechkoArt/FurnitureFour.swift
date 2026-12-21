import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsFour: [String: Int] = ["clock": 3, "windowseat": 3, "hearth": 3, "bookcase": 3, "attbed": 3, "desk": 3, "gramophone": 3, "wingchair": 3, "telescope": 3]
}

extension Pen {
    /// The furniture of the attic. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureFour(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, look = finish.shape
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        /// Lamp, paper, ink and a pen. Every desk has the same.
        func desktop() {
            lamp(26, 42, 0.46, fab); rotated(-6, 64, 38) { shape(box(50, 34, 28, 6, 1), Hue.white, shade: 0, line: 0.7) }; prop(0) { book(84, 33, 26, 8, d.paint); book(86, 26, 22, 7, Hue.terracotta) }; shape(box(44, 28, 8, 12, 2), Hue.sea, line: 0.7); line([(48, 28), (53, 10)], 0.9, Hue.white)
        }
        /// A card, a musical box and a candle. The first fireplace keeps them a little too high, as it always had.
        func mantelpiece(_ y: CGFloat = 112) { prop(0) { moved(4, y, scale: 0.28) { curioItem(2) } }; prop(2) { moved(52, 111, scale: 0.28) { lightItem(4) } }; prop(1) { moved(28, y - 3, scale: 0.3) { curioItem(5) } } }
        func onTheBooks() { prop(0) { moved(6, 10, scale: 0.24) { curioItem(6) } }; prop(1) { moved(38, 10, scale: 0.24) { greenItem(5) } } }
        func notes(_ spots: [(CGFloat, CGFloat)]) { for (x, y) in spots { dot(x, y, 2, Hue.ink); line([(x + 2, y), (x + 2, y - 9), (x + 6, y - 7)], 0.8) } }
        func fire(_ y: CGFloat) {
            glow(42, y, 34, Hue.apricot, 0.85); let f = CGFloat(frame % 3); flame(33, y + 4 - f, 0.95); flame(51, y + 4 - (2 - f), 0.9); flame(42, y - 2 + f, 1.2)
            for (x, a) in [(30, 8), (44, -8)] as [(CGFloat, CGFloat)] { rotated(a, x + 8, y + 18) { wood(box(x - 4, y + 14, 26, 7, 3), Hue.bark, grain: 0) } }
        }
        switch (id, look) {
        case ("clock", 1): // pear-shaped, with a bow tie
            wood(box(4, 108, 42, 12, 3), wd.shade, grain: 0)
            wood(blob([(15, 34), (35, 34), (36, 50), (46, 72), (47, 92), (38, 110), (12, 110), (3, 92), (4, 72), (14, 50)], tension: 0.5), wd, grain: 0)
            shape(oval(25, 82, 13, 15), Tone(0xD8E6E2), shade: 0, line: 0.8); line([(25, 67), (27, 84)], 1, Hue.brass.shade); shape(oval(27.3, 86, 6, 6), Hue.brass, shade: 0.15, line: 0.8)
            wood(blob([(9, 10), (14, -2), (25, -8), (36, -2), (41, 10)], tension: 0.5), wd.shade, grain: 0); shape(oval(25, 20, 19, 19), wd.light); clockFace(25, 20, 14.5, 8); heartCut(25, -1, 3.6, wd.light)
            for s in [-1, 1] as [CGFloat] { line([(25 + s * 6, 42), (25 + s * 9, 52), (25 + s * 14, 60)], 0.6, wd.deep) }
            cloth(blob([(13, 42), (25, 45), (37, 42), (37.5, 49), (25, 52), (12.5, 49)], tension: 0.4), fab, scale: 0.6, shade: 0.06); bow(25, 48, 8.5, d.trim)
        case ("clock", 2): // it still has that cough
            wood(box(5, 108, 40, 12, 3), wd.shade, grain: 0); wood(box(9, 50, 32, 60, 4), wd, grain: 0); shape(box(15, 66, 20, 36, 8), Tone(0xD8E6E2), shade: 0, line: 0.8); line([(25, 66), (23, 88)], 1, Hue.brass.shade); shape(oval(22.5, 91, 6, 6), Hue.brass, shade: 0.15, line: 0.8)
            wood(blob([(3, 52), (2, 22), (9, 6), (25, 0), (41, 6), (48, 22), (47, 52)], tension: 0.5), wd, grain: 0); shape(oval(25, 26, 18, 18), Hue.white, shade: 0.06, line: 0.9)
            for k in 0..<12 { let a = CGFloat(k) / 6 * .pi; line([(25 + cos(a) * 14.5, 26 + sin(a) * 14.5), (25 + cos(a) * 16.5, 26 + sin(a) * 16.5)], 0.7) }
            for s in [-1, 1] as [CGFloat] { line([(25 + s * 10, 22), (25 + s * 7, 24.5), (25 + s * 4, 22)], 0.9); paint(oval(25 + s * 10.5, 28, 2.8, 1.8), Hue.rose.alpha(0.7)); shape(blob([(25, 28), (25 + s * 6, 27), (25 + s * 11, 33), (25 + s * 5, 32)], tension: 0.7), Hue.walnut, shade: 0, line: 0.4) }
            dot(25, 28.5, 2, Hue.terracotta)
            cloth(blob([(1, 48), (25, 54), (49, 48), (50, 58), (25, 65), (0, 58)], tension: 0.5), fab, scale: 0.8); cloth(blob([(30, 60), (41, 58), (44, 88), (32, 90)], tension: 0.2), fab, scale: 0.8); for x in [33, 36.5, 40, 43] as [CGFloat] { line([(x, 88), (x + 0.5, 95)], 1.1, fab.base.deep) }
        case ("clock", _): tallClock(w / 2, h - 2, 1.2, wd.mixed(Hue.bark, 0.4))

        case ("windowseat", 1): // a country bench, with everything kept underneath
            for x in [25, w - 25] as [CGFloat] { tube([(x, 48), (x, 83)], 5, d.paint.shade) }; tube([(10, 79), (w - 10, 79)], 4, d.paint.shade, line: 0.8)
            basket(17, 62, 32, 24, d.paint.light, fab.insideOut); for (y, x, wide, t) in [(79, 60, 34, d.trim), (71, 63, 28, d.paint.light), (63, 61, 31, fab.base)] as [(CGFloat, CGFloat, CGFloat, Tone)] { book(x, y, wide, 8, t) }
            mirrored(w) { tube([(9, 48), (5, 88)], 6.5, d.paint); for x in [1, 10] as [CGFloat] { tube([(x, 20), (x, 42)], 4, d.paint, line: 0.8) }; tube([(-4, 19), (4, 14), (17, 16)], 6, d.paint) }
            wood(box(0, 41, w, 9, 3), d.paint, grain: 1); cloth(blob([(4, 30), (56, 27), (w - 4, 30), (w - 3, 43), (3, 43)], tension: 0.4), fab, scale: 1); for x in [16, w - 16] as [CGFloat] { bow(x, 44, 6, d.trim) }
            cloth(blob([(18, 10), (40, 5), (45, 28), (21, 32)], tension: 0.6), fab.insideOut, scale: 0.8); cloth(blob([(72, 6), (93, 10), (90, 33), (68, 29)], tension: 0.6), fab.insideOut, scale: 0.8)
        case ("windowseat", 2): // a nook with shelves on both sides
            mirrored(w) {
                wood(box(-3, 4, 22, 86, 2), d.paint, grain: 0); wood(box(-6, -1, 28, 7, 2), d.paint.light, grain: 0); for y in [10, 37] as [CGFloat] { niche(0, y, 16, 24, d.paint) }
                for (i, (tall, t)) in ([(15, fab.base), (17, d.trim), (13, d.paint.light)] as [(CGFloat, Tone)]).enumerated() { book(0.5 + CGFloat(i) * 5, 60.5 - tall, 5, tall, t) }
            }
            pot(8, 33.5, 10, 8, d.trim); for a in [-130, -90, -50] as [CGFloat] { leafAt(8, 26, a, 8) }; moved(w - 16, 19, scale: 0.16) { lightItem(2) }
            wood(box(17, 42, w - 34, 48, 2), d.paint, grain: 0); niche(40, 54, 32, 36, d.paint); basket(44, 72, 24, 17, d.paint.light, fab)
            for x in [21, 77] as [CGFloat] { shape(box(x, 52, 15, 32, 2), d.paint.light, shade: 0.08, line: 0.8); heartCut(x + 7.5, 67, 4, d.trim) }
            cloth(blob([(16, 32), (56, 28), (w - 16, 32), (w - 15, 45), (15, 45)], tension: 0.4), fab, scale: 1); cloth(blob([(22, 12), (40, 8), (44, 30), (22, 33)], tension: 0.6), fab.insideOut, scale: 0.8); cloth(blob([(70, 9), (91, 11), (90, 33), (68, 31)], tension: 0.6), fab.insideOut, scale: 0.8)
        case ("windowseat", _):
            wood(box(4, 40, w - 8, h - 42, 3), d.paint, grain: 0); for x in [12, 60] as [CGFloat] { shape(box(x, 52, 40, h - 62, 3), d.paint.light, shade: 0.08, line: 0.8) }
            cloth(blob([(4, 30), (w / 2, 26), (w - 4, 30), (w - 2, 44), (2, 44)], tension: 0.5), fab, scale: 1); cloth(blob([(6, 10), (30, 6), (34, 30), (8, 32)], tension: 0.6), Fabric.sky, scale: 0.8); cloth(blob([(w - 34, 8), (w - 10, 4), (w - 6, 30), (w - 32, 31)], tension: 0.6), Fabric.rose, scale: 0.8)

        case ("hearth", 1): // field stones and a beam
            stones(-5, 15, 9.8, d.paint) { y in let t = min(1, max(0, (y - 40) / 100)); return (21 - t * 13, 63 + t * 13) }
            stones(150, 8, 10.5, d.paint) { _ in (2, 82) }
            let mouth = archway(17, 164, 50, 70); shape(mouth, Hue.walnut.deep, shade: 0, line: 0); clipped(mouth) { fire(210) }
            for k in 0..<9 { let a = CGFloat.pi * (1 + CGFloat(k) / 8), x = 42 + cos(a) * 30, y = 190 + sin(a) * 30; rotated(a * 180 / .pi + 90, x, y) { shape(box(x - 6, y - 5.5, 12, 11, 3.5), k.isMultiple(of: 2) ? d.paint.light : d.paint.light.mixed(d.paint, 0.5), shade: 0.1, line: 0.9) } }
            for x in [6, 66] as [CGFloat] { for y in [197, 209, 221] as [CGFloat] { shape(box(x, y, 12, 11.5, 3.5), y == 209 ? d.paint.light : d.paint.light.mixed(d.paint, 0.5), shade: 0.1, line: 0.9) } }
            wood(blob([(-5, 141), (20, 139), (60, 140), (88, 139), (89, 151), (60, 153), (20, 152), (-5, 153)], tension: 0.5), wd, grain: 2); shape(box(-4, 231, 92, 6, 3), d.paint.light.mixed(d.paint, 0.5))
            mantelpiece(117)
        case ("hearth", 2): // a stove of painted tiles
            shape(blob([(15, 30), (19, 17), (30, 11), (42, -6), (54, 11), (65, 17), (69, 30)], tension: 0.5), d.paint); tile(42, 15, 13, 3, d.paint)
            shape(box(13, 34, 58, 108, 1), Hue.cream); for r in 0..<6 { for c in 0..<3 { tile(23.4 + CGFloat(c) * 18.6, 44.6 + CGFloat(r) * 17.8, 18, (r + c) % 3, d.paint) } }
            wood(box(8, 26, 68, 9, 3), d.paint, grain: 0)
            shape(box(3, 150, 78, 70, 1), Hue.cream); for r in 0..<4 { for c in 0..<4 where r == 0 || c == 0 || c == 3 { tile(13 + CGFloat(c) * 19.4, 160 + CGFloat(r) * 17, 17.4, (r * 2 + c) % 3, d.paint) } }
            let door = archway(22, 168, 40, 54); shape(door, Hue.walnut.deep, shade: 0); clipped(door) { fire(204) }; outline(door, 2.4, Hue.brass.shade); outline(door, 0.7)
            wood(box(-1, 218, 86, 17, 3), d.paint, grain: 0); wood(box(-2, 140, 88, 11, 4), wd, grain: 1)
            mantelpiece(117)
        case ("hearth", _):
            shape(box(20, -4, 44, 152, 1), d.paint) { for r in 0..<16 { let y = CGFloat(r) * 10 - 2; line([(18, y), (66, y + 1)], 0.5, Hue.ink.alpha(0.45)); for c in 0..<4 { let x = 12 + CGFloat(c) * 16 + (r.isMultiple(of: 2) ? 0 : 8); line([(x, y), (x, y + 10)], 0.5, Hue.ink.alpha(0.45)) } } }
            moved(0, 40) {
                shape(box(5, 108, w - 10, 86, 2), d.paint) { for r in 0..<9 { let y = 112 + CGFloat(r) * 10; line([(4, y), (w - 4, y)], 0.5, Hue.ink.alpha(0.45)); for c in 0..<6 { let x = CGFloat(c) * 16 + (r.isMultiple(of: 2) ? 0 : 8); line([(x, y), (x, y + 10)], 0.5, Hue.ink.alpha(0.45)) } } }
                wood(box(0, 100, w, 11, 2), wd, grain: 1); shape(blob([(20, 193), (20, 142), (42, 128), (64, 142), (64, 193)], tension: 0.4), Hue.walnut.deep, shade: 0); glow(42, 170, 34, Hue.apricot, 0.85)
                let f = CGFloat(frame % 3); flame(33, 174 - f, 0.95); flame(51, 174 - (2 - f), 0.9); flame(42, 168 + f, 1.2); for (x, a) in [(30, 8), (44, -8)] as [(CGFloat, CGFloat)] { rotated(a, x + 8, 188) { wood(box(x - 4, 184, 26, 7, 3), Hue.bark, grain: 0) } }
            }
            mantelpiece()

        case ("bookcase", 1): // a small library, with the ladder that goes with it
            wood(blob([(4, 34), (6, 22), (20, 18), (33, 6), (46, 18), (60, 22), (62, 34)], tension: 0.5), wd.light, grain: 0); shape(oval(33, 20, 6, 6), Hue.brass, line: 0.8)
            wood(box(1, 36, 64, h - 38, 2), wd, grain: 0)
            for (s, y) in ([44, 67, 90] as [CGFloat]).enumerated() {
                paint(box(8, y, 50, 19, 1), wd.deep); for i in 0..<6 { let tall = CGFloat([16, 18, 13, 17, 15][(i * 2 + s) % 5]); book(9 + CGFloat(i) * 8, y + 19 - tall, 7.5, tall, Pen.spines[(i * 3 + s * 5) % 8]) }; wood(box(5, y + 18, 56, 5, 1), wd.light, grain: 0)
            }
            for x in [8, 34] as [CGFloat] { cloth(box(x, 115, 24, 16, 1), fab, scale: 0.6); for k in 1..<4 { line([(x + CGFloat(k) * 6, 116), (x + CGFloat(k) * 6, 131)], 0.4, fab.base.deep) }; outline(box(x, 115, 24, 16, 1), 1.4, wd.light); outline(box(x, 115, 24, 16, 1), 0.5) }
            wood(box(-3, 33, 72, 7, 2), wd, grain: 0); tube([(-6, 46), (68, 46)], 2.6, Hue.brass, line: 0.6)
            for y in stride(from: CGFloat(54), to: 130, by: 12) { tube([(-1, y), (17, y)], 3, wd.light, line: 0.7) }; for x in [-3, 19] as [CGFloat] { tube([(x < 0 ? -1 : 17, 42), (x, 130)], 4, wd.light, line: 0.8); shape(oval(x, 131, 3.4, 3.4), Hue.brass, shade: 0, line: 0.7) }
            onTheBooks()
        case ("bookcase", 2): // a tree that grows books
            cloth(scalloped(33, 26, 39, 27, 9), fab, scale: 1.2, shade: 0.1)
            shape(blob([(10, 135), (21, 124), (24, 90), (25, 40), (37, 40), (38, 90), (42, 124), (54, 135), (32, 131)], tension: 0.4), wd) { for x in [28, 33] as [CGFloat] { line([(x, 46), (x + 1, 84), (x - 1, 122)], 0.5, wd.deep) } }
            for (x, y, s) in [(27, 80, -1), (35, 92, 1), (27, 112, -1), (35, 56, 1), (27, 48, -1), (35, 122, 1)] as [(CGFloat, CGFloat, CGFloat)] { tube([(x, y), (x + s * 11, y - 5), (x + s * 18, y - 13)], 4, wd.shade, line: 0.8) }
            for (x, y, n) in [(-6, 64, 0), (37, 76, 2), (-6, 96, 4), (37, 107, 1)] as [(CGFloat, CGFloat, Int)] {
                for i in 0..<3 { let tall = CGFloat([17, 20, 15, 19][(i + n) % 4]); book(x + 2 + CGFloat(i) * 8, y - tall, 7.5, tall, Pen.spines[(i * 3 + n) % 8]) }; wood(box(x, y, 30, 5, 2), wd, grain: 0)
            }
            wood(box(-5, 34, 75, 6, 3), wd, grain: 1)
            onTheBooks()
        case ("bookcase", _): bookcase(w / 2, h - 2, 0.86, fab, shelves: 4); onTheBooks()

        case ("attbed", 1): // a daybed
            for x in [12, w - 12] as [CGFloat] { shape(oval(x, 116, 7, 6), d.paint.shade) }
            shape(blob([(14, 100), (13, 46), (24, 31), (48, 28), (73, 14), (98, 28), (122, 31), (133, 46), (132, 100)], tension: 0.5), d.paint); shape(blob([(16, 90), (15, 50), (28, 39), (52, 36), (73, 24), (94, 36), (118, 39), (131, 50), (130, 90)], tension: 0.5), d.paint.light, shade: 0.06, line: 0.8); heartCut(73, 37, 5.5, d.paint)
            shape(box(14, 72, 118, 26, 6), Hue.cream, shade: 0.1)
            for (x, f) in [(104, fab.insideOut), (82, fab), (60, fab.insideOut)] as [(CGFloat, Fabric)] { cloth(blob([(x, 50), (x + 23, 48), (x + 25, 72), (x - 1, 74)], tension: 0.6), f, scale: 0.8) }
            shape(blob([(17, 60), (42, 51), (63, 59), (62, 77), (36, 83), (16, 78)]), Hue.white, shade: 0.1)
            furniture("attbed+", finish)
            mirrored(w) { shape(blob([(1, 112), (0, 60), (3, 44), (12, 40), (21, 46), (20, 112)], tension: 0.5), d.paint); shape(oval(10, 50, 6.5, 6.5), d.paint.light, shade: 0.06, line: 0.8); line(spiral(10, 50, 4, 1.2), 0.6) }
            wood(box(16, 96, w - 32, 15, 3), d.paint, grain: 0); for x in [26, 76] as [CGFloat] { shape(box(x, 99, 44, 9, 2), d.paint.light, shade: 0, line: 0.7); dot(x + 22, 103.5, 2, Hue.brass) }
        case ("attbed+", 1):
            cloth(blob([(56, 66), (92, 59), (128, 65), (130, 84), (129, 97), (90, 99), (58, 98), (52, 82)], tension: 0.4), fab, scale: 1.1); shape(blob([(56, 66), (71, 62), (70, 98), (58, 98), (52, 82)], tension: 0.4), d.trim, shade: 0.06)
        case ("attbed", 2): // a bed with its own little house
            let r = w - 7
            wood(box(0, 0, r, 122, 3), d.paint, grain: 0)
            let nook = path { p in p.move(to: CGPoint(x: 10, y: 92)); p.addLine(to: CGPoint(x: 10, y: 28)); p.addQuadCurve(to: CGPoint(x: 30, y: 10), control: CGPoint(x: 10, y: 10)); p.addLine(to: CGPoint(x: r - 30, y: 10)); p.addQuadCurve(to: CGPoint(x: r - 10, y: 28), control: CGPoint(x: r - 10, y: 10)); p.addLine(to: CGPoint(x: r - 10, y: 92)); p.closeSubpath() }
            cloth(nook, fab.insideOut, scale: 1.1, shade: 0); clipped(nook) { wash(box(8, 8, 124, 40, 0), d.paint.deep.alpha(0.55), d.paint.deep.alpha(0)) }; outline(nook)
            wood(box(82, 43, 33, 4, 1), d.paint.light, grain: 0); for (i, hi) in [11, 13, 10].enumerated() { book(84.5 + CGFloat(i) * 6, 43 - CGFloat(hi), 6, CGFloat(hi), Pen.spines[i * 3]) }; pot(108, 43, 8, 7, d.trim); leafAt(108, 37, -120, 8); leafAt(108, 37, -60, 8)
            bulbs([(20, 19), (44, 28), (72, 20), (98, 25), (119, 18)], 9, 3.4)
            shape(box(11, 70, r - 22, 24, 4), Hue.cream, shade: 0.08); shape(blob([(17, 60), (42, 51), (63, 59), (62, 77), (36, 83), (16, 78)]), Hue.white, shade: 0.1)
            furniture("attbed+", finish)
            wood(blob([(5, 84), (38, 88), (70, 91), (102, 88), (r - 5, 84), (r - 5, 121), (5, 121)], tension: 0.25), d.paint, grain: 0); for x in [11, 73] as [CGFloat] { shape(box(x, 97, 55, 18, 3), d.paint.light, shade: 0.08, line: 0.8); dot(x + 14, 106, 2.4, Hue.brass); dot(x + 41, 106, 2.4, Hue.brass) }
            mirrored(r) { cloth(blob([(5, 12), (29, 12), (25, 34), (14, 54), (18, 88), (4, 88)], tension: 0.5), fab, scale: 1); shape(blob([(3, 51.5), (9, 54), (15, 51), (15.5, 55.5), (9, 59), (3, 56.5)], tension: 0.5), d.trim, shade: 0.1, line: 0.8) }
            cloth(hem(3, r - 3, 4, 15, 9, 3.5), fab, scale: 1); wood(box(-6, -7, r + 10, 12, 4), d.paint.light, grain: 0)
        case ("attbed+", 2):
            cloth(blob([(57, 66), (92, 58), (124, 64), (127, 78), (127, 87), (100, 90), (72, 92), (58, 91), (52, 80)], tension: 0.4), fab, scale: 1.1); shape(blob([(57, 66), (72, 61), (71, 92), (58, 91), (52, 80)], tension: 0.4), d.trim, shade: 0.06)
        case ("attbed", _):
            outline(blob([(8, h - 4), (8, 26), (26, 8), (46, 22), (48, h - 4)], closed: false), 3, d.paint); for x in [18, 28, 38] as [CGFloat] { line([(x, 20), (x, 70)], 1.6, d.paint) }; dot(8, 24, 4, Hue.brass); dot(47, 22, 4, Hue.brass)
            shape(box(14, 70, w - 26, h - 86, 4), Hue.cream); shape(blob([(16, 56), (42, 50), (62, 58), (60, 76), (34, 80), (14, 74)]), Hue.white, shade: 0.1)
            furniture("attbed+", finish)
            line([(w - 8, 52), (w - 8, h - 3)], 2.6, d.paint); dot(w - 8, 50, 4, Hue.brass)
        case ("attbed+", _):
            let q = blob([(58, 66), (w - 18, 62), (w - 8, 76), (w - 8, h - 14), (64, h - 12), (52, 84)], tension: 0.4)
            shape(q, Hue.cream, shade: 0) { let f: [Fabric] = [fab, .sky, .rose, .honey]; for r in 0..<4 { for c in 0..<5 { cloth(box(50 + CGFloat(c) * 20, 60 + CGFloat(r) * 18, 20, 18, 0), f[(r * 3 + c) % 4], scale: 0.7, shade: 0, line: 0.45) } } }
            shadow(q, Hue.cream, 0.1); outline(q)

        case ("desk", 1): // on the legs of a sewing machine, wheel and treadle included
            hoop(70, 74, 15, 15, 4.5, d.paint.light); for k in 0..<3 { let a = CGFloat(k) * .pi / 3 + 0.3; line([(70 - cos(a) * 13, 74 - sin(a) * 13), (70 + cos(a) * 13, 74 + sin(a) * 13)], 1.3, d.paint) }; shape(oval(70, 74, 3.4, 3.4), Hue.brass, shade: 0, line: 0.7)
            line([(66, 79), (54, 89)], 1.8, Hue.iron); shape(poly([(44, 87), (72, 87), (76, 94), (40, 94)]), d.paint.shade, line: 0.9); for x in stride(from: CGFloat(48), to: 72, by: 5.5) { line([(x, 89), (x + (x - 58) * 0.08, 92.5)], 0.7, d.paint.deep) }
            mirrored(w) { tube([(13, 52), (16, 70), (7, 91)], 4.6, d.paint); tube([(34, 52), (30, 70), (36, 91)], 4.6, d.paint); line([(17, 70), (30, 70)], 1.6, d.paint.deep); hoop(22.5, 80, 5.5, 5.5, 2.8, d.paint, line: 0.7); tube([(2, 94), (21, 91), (41, 94)], 5, d.paint) }
            for x in [11, w - 37] as [CGFloat] { wood(box(x, 50, 26, 13, 2), wd.light, grain: 0); dot(x + 13, 56.5, 2, Hue.brass) }; wood(box(0, 41, w, 10, 5), wd, grain: 1)
            cloth(hem(50, 80, 40, 52, 4, 2.5), fab, scale: 0.7, shade: 0.05); desktop()
        case ("desk", 2): // a cabinet full of pigeonholes
            wood(box(6, -2, w - 12, 46, 2), wd, grain: 0)
            for x in [11, 81] as [CGFloat] { niche(x, 5, 32, 37, wd) }
            for r in 0..<2 { for c in 0..<3 { let x = 46.5 + CGFloat(c) * 11, y = 4 + CGFloat(r) * 14; paint(box(x, y, 9.5, 12, 1), wd.deep.alpha(0.6)); if (r + c) % 3 != 2 { shape(box(x + 1.5, y + 3 + CGFloat(c), 6.5, 10 - CGFloat(c), 0.5), [Hue.white, d.trim, d.paint.light][(r * 2 + c) % 3], shade: 0, line: 0.5) }; outline(box(x, y, 9.5, 12, 1), 0.6) } }
            for c in 0..<2 { shape(box(46.5 + CGFloat(c) * 16, 32, 14.5, 9, 1), d.paint.light, shade: 0.06, line: 0.7); dot(53.7 + CGFloat(c) * 16, 36.5, 1.5, Hue.brass) }
            wood(box(2, -7, w - 4, 8, 3), wd.light, grain: 0)
            for x in [6, w - 34] as [CGFloat] { wood(box(x, 50, 28, 43, 2), wd, grain: 0); for y in [55, 73] as [CGFloat] { shape(box(x + 3.5, y, 21, 15, 2), d.paint.light, shade: 0.08, line: 0.8); dot(x + 14, y + 7.5, 2, Hue.brass) }; for q in [x + 5, x + 23] { shape(oval(q, 94.5, 3.6, 3), wd.shade, shade: 0, line: 0.8) } }
            shape(blob([(34, 52), (90, 52), (90, 62), (76, 56), (62, 54), (48, 56), (34, 62)], tension: 0.5), wd.shade, shade: 0); wood(box(0, 41, w, 11, 4), wd, grain: 1); desktop()
        case ("desk", _):
            for x in [10, w - 18] as [CGFloat] { wood(box(x, 50, 8, h - 52, 1), wd.shade, grain: 0) }; wood(box(w - 52, 50, 42, 34, 2), wd, grain: 0); for y in [53, 68] as [CGFloat] { shape(box(w - 48, y, 34, 13, 2), wd.light, shade: 0.08, line: 0.7); dot(w - 31, y + 6, 2, Hue.brass) }; wood(box(3, 41, w - 6, 11, 3), wd, grain: 1)
            desktop()

        case ("gramophone", 1): // a flower that sings
            wood(box(8, 62, 54, 42, 3), wd, grain: 0); for x in [12, 36] as [CGFloat] { shape(box(x, 67, 22, 32, 2), d.paint.light, shade: 0.08, line: 0.8); for k in 1..<5 { line([(x + 2, 67 + CGFloat(k) * 6.4), (x + 20, 67 + CGFloat(k) * 6.4)], 0.5, d.paint.deep) } }; for x in [12, 52] as [CGFloat] { wood(box(x, 102, 6, 5, 1), wd.shade, grain: 0) }
            wood(box(4, 56, 62, 8, 3), wd.light, grain: 0); shape(oval(26, 55, 19, 4.5), Hue.iron); shape(oval(26, 55, 6, 1.8), Hue.terracotta, shade: 0, line: 0.5)
            tube([(54, 56), (60, 44), (50, 32), (34, 24)], 6, Hue.brass)
            shape(scalloped(26, 20, 30, 27, 8), d.paint, shade: 0.12); for k in 0..<8 { let a = CGFloat(k) * .pi / 4; line([(26 + cos(a) * 9, 20 + sin(a) * 8), (26 + cos(a) * 28, 20 + sin(a) * 25)], 0.6, d.paint.deep) }
            shape(oval(27, 21, 15, 13.5), d.paint.light, shade: 0.1, line: 0.6); shape(oval(28, 22, 7, 6.4), d.paint.deep, shade: 0, line: 0.7)
            notes([(60, 8), (68, 22)])
        case ("gramophone", 2): // on two suitcases covered in stickers
            for (x, y, wide, high, t) in [(1, 80, 68, 27, wd), (6, 58, 58, 23, d.paint)] as [(CGFloat, CGFloat, CGFloat, CGFloat, Tone)] {
                shape(box(x, y, wide, high, 5), t); for q in [x + wide * 0.17, x + wide * 0.75] { shape(box(q, y, 5, high, 0), t.deep, shade: 0, line: 0.6); shape(box(q - 1, y + 5, 7, 5, 1), Hue.brass, shade: 0, line: 0.6) }
                tube([(27, y + 9), (29, y + 4), (41, y + 4), (43, y + 9)] as [(CGFloat, CGFloat)], 3, t.deep, line: 0.6)
            }
            star(34, 97, 6, Hue.sunshine); shape(oval(49, 94, 4.6, 4.6), Hue.sky, shade: 0, line: 0.6); heartCut(22.5, 73, 4, d.paint.light); shape(box(37, 68, 10, 7, 1), Hue.white, shade: 0, line: 0.6); paint(poly([(38.5, 74), (42, 69.5), (45.5, 74)]), Hue.moss)
            wood(box(9, 46, 52, 13, 3), wd.light, grain: 0); shape(oval(28, 46, 18, 4.6), Hue.iron); shape(oval(28, 46, 6, 1.8), Hue.terracotta, shade: 0, line: 0.5); tube([(61, 52), (68, 52), (68, 46)], 2.6, Hue.brass, line: 0.6)
            shape(blob([(18, 0), (33, 13), (43, 28), (47, 47), (54, 47), (55, 28), (60, 12), (71, 0)], tension: 0.5), d.paint); for (a, b, c) in [(31, 43, 48), (45, 48.5, 50.5), (59, 54, 53)] as [(CGFloat, CGFloat, CGFloat)] { line([(a, 7), (b, 22), (c, 43)], 0.6, d.paint.deep) }
            shape(scalloped(44.5, -1, 27, 7.4, 8, turn: 0.5), d.paint.light, shade: 0.06); shape(oval(45, 0, 16, 3.8), d.paint.deep, shade: 0, line: 0.6)
            notes([(6, 22), (12, 38)])
        case ("gramophone", _): wood(box(12, 74, w - 24, 8, 2), wd, grain: 0); for x in [16, w - 22] as [CGFloat] { wood(box(x, 82, 6, h - 84, 1), wd.shade, grain: 0) }; gramophone(w / 2 + 3, 75, 0.78, d.paint)

        case ("wingchair", 1): // an owl
            for x in [30, w - 30] as [CGFloat] { for a in [-7, 0, 7] as [CGFloat] { tube([(x, 116), (x + a, 124)], 5, Hue.honey, line: 0.8) } }
            cloth(blob([(14, 104), (6, 64), (9, 34), (2, 3), (24, 11), (52, 15), (80, 11), (102, 3), (95, 34), (98, 64), (90, 104)], tension: 0.45), fab, scale: 1.2)
            for s in [-1, 1] as [CGFloat] { shape(oval(52 + s * 18, 36, 18, 17), d.trim, shade: 0.06); line([(52 + s * 27, 35), (52 + s * 18, 40), (52 + s * 9, 35)], 1.2, inkOn(d.trim)); for k in [-5, 0, 5] as [CGFloat] { line([(52 + s * 18 + k, 39.5 - abs(k) * 0.3), (52 + s * 18 + k * 1.3, 43.5 - abs(k) * 0.3)], 0.6, inkOn(d.trim)) } }
            shape(blob([(46, 42), (52, 39), (58, 42), (52, 53)], tension: 0.5), Hue.honey, shade: 0.1, line: 0.8)
            cloth(box(14, 86, 76, 30, 8), fab, scale: 1.2); cloth(box(20, 68, 64, 23, 10), fab.insideOut, scale: 1.1)
            mirrored(w) { cloth(blob([(1, 66), (12, 52), (25, 60), (29, 86), (22, 108), (10, 118), (2, 100)], tension: 0.6), fab, scale: 1.2); for (x, y, n) in [(5, 76, 3), (6, 88, 3), (8, 100, 2)] as [(CGFloat, CGFloat, Int)] { for k in 0..<n { let x = x + CGFloat(k) * 7.5; line([(x, y), (x + 3.5, y + 5), (x + 7, y)], 0.8, fab.base.deep) } } }
        case ("wingchair", 2): // a chair with a roof, for long stories
            for x in [12, w - 12] as [CGFloat] { shape(oval(x, 121, 7, 6), Hue.walnut) }
            cloth(blob([(6, 118), (1, 76), (3, 32), (20, 2), (52, -8), (84, 2), (101, 32), (103, 76), (98, 118)], tension: 0.5), fab, scale: 1.3)
            let inside = blob([(18, 96), (13, 66), (16, 36), (30, 14), (52, 7), (74, 14), (88, 36), (91, 66), (86, 96)], tension: 0.5)
            shape(inside, d.trim, shade: 0) { for k in -4...4 { line([(52 + CGFloat(k) * 16 - 44, 0), (52 + CGFloat(k) * 16 + 44, 88)], 0.6, d.trim.deep.alpha(0.5), smooth: false); line([(52 + CGFloat(k) * 16 + 44, 0), (52 + CGFloat(k) * 16 - 44, 88)], 0.6, d.trim.deep.alpha(0.5), smooth: false) }; wash(box(10, 4, 84, 34, 0), d.trim.deep.alpha(0.5), d.trim.deep.alpha(0)) }
            for k in 0..<21 { let a = CGFloat.pi * (0.94 + CGFloat(k) * 0.056); shape(oval(52 + cos(a) * 44.5, 56 + sin(a) * 54, 1.8, 1.8), Hue.brass, shade: 0, line: 0.4) }
            glow(52, 18, 26, Hue.sunshine, 0.8); shape(oval(52, 15, 5, 5), Hue.sunshine, shade: 0, line: 0.8); shape(blob([(45, 13), (52, 5), (59, 13)], tension: 0.5), Hue.brass, shade: 0, line: 0.8)
            for x in [13, w - 29] as [CGFloat] { cloth(blob([(x, 62), (x + 8, 56), (x + 16, 62), (x + 16, 100), (x, 100)], tension: 0.5), fab, scale: 1.1) }
            cloth(box(24, 68, 56, 23, 9), fab.insideOut, scale: 1.1); cloth(box(8, 88, 88, 29, 7), fab, scale: 1.3); shape(hem(10, w - 10, 104, 110, 12, 2.5), d.trim, shade: 0, line: 0.7)
        case ("wingchair", _):
            for x in [16, w - 25] as [CGFloat] { wood(box(x, h - 14, 9, 13, 1), Hue.walnut, grain: 0) }
            cloth(blob([(16, h - 40), (6, 40), (24, 10), (w / 2, 3), (w - 24, 10), (w - 6, 40), (w - 16, h - 40)], tension: 0.5), fab, scale: 1.3)
            for (x, y) in [(0.36, 0.2), (0.5, 0.17), (0.64, 0.2), (0.43, 0.32), (0.57, 0.32)] as [(CGFloat, CGFloat)] { dot(w * x, h * y, 2.6, fab.base.deep) }
            cloth(box(16, h - 42, w - 32, 30, 5), fab, scale: 1.3); cloth(box(22, h - 60, w - 44, 23, 9), fab, scale: 1.3)
            for x in [3, w - 29] as [CGFloat] { cloth(blob([(x + 2, h - 72), (x + 13, h - 79), (x + 24, h - 72), (x + 25, h - 14), (x + 1, h - 14)], tension: 0.4), fab, scale: 1.3) }
            moved(w - 60, 34, scale: 0.42) { woolItem(7) }

        case ("telescope", 1): // a big round one, on a turntable
            shape(oval(46, 103, 33, 7), d.paint.shade); shape(oval(46, 99, 27, 5.5), Hue.brass, line: 0.8)
            rotated(-50, 46, 58) {
                for x in [24, 42] as [CGFloat] { line([(x, 36), (x, 44)], 1.4, Hue.brass.shade) }; tube([(18, 36), (48, 36)], 7, Hue.brass, line: 0.8)
                shape(box(-2, 42, 88, 32, 5), d.paint); for x in [4, 68] as [CGFloat] { shape(box(x, 39, 10, 38, 3), Hue.brass, line: 0.9) }
                shape(oval(86, 58, 6.5, 18), Hue.brass, shade: 0); shape(oval(87, 58, 4, 14), Hue.sky, shade: 0, line: 0.7); paint(oval(86.5, 52, 1.5, 5), Hue.white.alpha(0.9))
                for (x, y, r) in [(24, 52, 4), (57, 51, 5), (60, 66, 3)] as [(CGFloat, CGFloat, CGFloat)] { star(x, y, r, d.paint.light, line: 0.5) }
                tube([(12, 46), (8, 32)], 7, Hue.iron, line: 0.8)
            }
            tube([(32, 98), (36, 74), (46, 58)], 8, Hue.wood); tube([(60, 98), (56, 74), (46, 58)], 8, Hue.wood); shape(oval(46, 60, 10, 10), Hue.brass); for k in 0..<4 { let a = CGFloat(k) * .pi / 4 + 0.3; line([(46 - cos(a) * 9, 60 - sin(a) * 9), (46 + cos(a) * 9, 60 + sin(a) * 9)], 0.7) }; dot(46, 60, 2.4, Hue.terracotta)
            star(8, 18, 6, Hue.sunshine); star(21, 4, 4, Hue.sunshine)
        case ("telescope", 2): // with the planets to go with it
            for s in [-1, 1] as [CGFloat] { tube([(46, 90), (46 + s * 15, 95), (46 + s * 25, 106)], 6, d.paint.shade); shape(oval(46 + s * 26, 107, 5, 4), Hue.brass, line: 0.8) }; tube([(46, 90), (46, 105)], 6, d.paint.shade); shape(oval(46, 108, 5, 3.6), Hue.brass, line: 0.8)
            shape(blob([(42, 60), (50, 60), (49, 70), (54, 80), (50, 94), (42, 94), (38, 80), (43, 70)], tension: 0.6), d.paint); shape(box(38, 70, 16, 4, 2), Hue.brass, line: 0.7)
            hoop(46, 48, 33, 33, 3.4, Hue.brass, line: 0.7); rotated(24, 46, 48) { hoop(46, 48, 33, 11, 3.4, Hue.brass, line: 0.7) }
            rotated(-40, 46, 48) {
                shape(box(-6, 43.5, 26, 9, 2), Hue.iron); shape(box(16, 41.5, 32, 13, 2), d.paint); shape(box(46, 39, 44, 18, 3), d.paint.light); for (x, y, high) in [(14, 41, 14), (44, 38, 20), (86, 36.5, 23)] as [(CGFloat, CGFloat, CGFloat)] { shape(box(x, y, 5, high, 1.5), Hue.brass, line: 0.7) }
                star(66, 48, 5, d.paint, line: 0.5)
            }
            for (x, y, r, t) in [(19, 28, 5.5, Hue.terracotta), (72, 69, 6.5, d.paint), (46, 15, 4.4, Hue.sky), (14, 57, 3.6, Hue.honey)] as [(CGFloat, CGFloat, CGFloat, Tone)] { shape(oval(x, y, r, r), t, line: 0.8) }; outline(oval(72, 69, 10, 2.8), 0.7); shape(oval(46, 49, 4.4, 4.4), Hue.sunshine, shade: 0, line: 0.8)
        case ("telescope", _): telescope(w / 2, h - 3, 1.08, d.paint)
        default: break
        }
    }

    // MARK: Parts

    /// Field stones, row by row, between the two sides that `sides` gives for a height.
    private func stones(_ top: CGFloat, _ rows: Int, _ high: CGFloat, _ t: Tone, _ sides: (CGFloat) -> (CGFloat, CGFloat)) {
        for r in 0..<rows {
            let y = top + CGFloat(r) * high, (x0, x1) = sides(y + high / 2), n = max(2, Int((x1 - x0) / 15))
            let share = (0..<n).map { 1 + 0.4 * sin(CGFloat(r) * 2.1 + CGFloat($0) * 2.7) }, all = share.reduce(0, +)
            var x = x0
            paint(box(x0, y - 1, x1 - x0, high + 2, 3), t.deep)
            for c in 0..<n {
                let a = share[c] / all * (x1 - x0), b = high
                shape(blob([(x + a * 0.2, y), (x + a * 0.8, y + 0.4), (x + a, y + b * 0.3), (x + a - 0.4, y + b * 0.75), (x + a * 0.78, y + b), (x + a * 0.22, y + b - 0.4), (x, y + b * 0.72), (x + 0.4, y + b * 0.28)], tension: 0.7), [t, t.light.mixed(t, 0.5), t.mixed(t.shade, 0.5)][(r * 5 + c * 2) % 3], shade: 0.1, line: 0.8)
                x += a
            }
        }
    }

    /// Little lights on a wire.
    private func bulbs(_ pts: [(CGFloat, CGFloat)], _ n: Int, _ r: CGFloat) {
        line(pts, 0.7, Hue.moss.deep)
        let flat = Rough.flatten(blob(pts, closed: false), step: 1).first?.points ?? []
        for i in 0..<n {
            let p = flat[(2 * i + 1) * flat.count / (2 * n)], y = p.y + r * 1.1
            glow(p.x, y, r * 2.6, Hue.sunshine, 0.5); shape(oval(p.x, y, r * 0.8, r), [Hue.sunshine, Hue.terracotta, Hue.honey, Hue.rose][i % 4], shade: 0, line: 0.6)
        }
    }

    /// A glazed tile with a flower, a sprig, a star or a sun painted on it.
    private func tile(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ kind: Int, _ t: Tone) {
        let k = size / 18.5, ink = t.mixed(Tone(0x5B3A44), max(0.12, (t.r + t.g + t.b) / 2 - 0.93)), s = size / 2 - 0.6
        shape(box(x - s, y - s, s * 2, s * 2, 2), Hue.white, shade: 0.06, line: 0.6)
        switch kind {
        case 0: for i in 0..<5 { let a = CGFloat(i) * 2 * .pi / 5 - .pi / 2; paint(oval(x + cos(a) * 3.6 * k, y + sin(a) * 3.6 * k, 2.5 * k, 2.5 * k), ink) }; dot(x, y, 1.7 * k, Hue.honey)
        case 1: line([(x, y + 6 * k), (x, y - 5 * k)], 0.8, ink); for (dy, a) in [(3.5, -30), (3.5, 210), (-1, -35), (-1, 215)] as [(CGFloat, CGFloat)] { paint(leafPath(x, y + dy * k, a, 6 * k), ink) }; dot(x, y - 5.5 * k, 1.8 * k, Hue.honey)
        case 2: paint(poly((0..<16).map { let a = CGFloat($0) * .pi / 8, r = ($0.isMultiple(of: 2) ? 6.4 : 2.6) * k; return (x + cos(a) * r, y + sin(a) * r) }), ink); dot(x, y, 1.8 * k, Hue.honey)
        default: dot(x, y, 4 * k, Hue.honey); for i in 0..<8 { let a = CGFloat(i) * .pi / 4; line([(x + cos(a) * 5 * k, y + sin(a) * 5 * k), (x + cos(a) * 7.4 * k, y + sin(a) * 7.4 * k)], 0.9, ink) }
        }
        for (dx, dy) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] as [(CGFloat, CGFloat)] { dot(x + dx * (s - 1.6), y + dy * (s - 1.6), 1.1 * k, ink) }
    }

    /// A leaf growing from (x, y), only the outline.
    func leafPath(_ x: CGFloat, _ y: CGFloat, _ degrees: CGFloat, _ size: CGFloat) -> CGPath {
        let a = degrees * .pi / 180
        func at(_ along: CGFloat, _ off: CGFloat) -> (CGFloat, CGFloat) { (x + (cos(a) * along - sin(a) * off) * size, y + (sin(a) * along + cos(a) * off) * size) }
        return blob([at(0, 0), at(0.45, -0.32), at(1, 0), at(0.45, 0.32)], tension: 0.9)
    }

    /// A round edge with bumps: a flower from the front. `turn` moves the notches on by part of a bump.
    func scalloped(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ n: Int, turn: CGFloat = 0) -> CGPath {
        func at(_ k: CGFloat, _ r: CGFloat) -> CGPoint { let a = (k + turn) * 2 * .pi / CGFloat(n); return CGPoint(x: x + cos(a) * rx * r, y: y + sin(a) * ry * r) }
        return path { p in
            p.move(to: at(0, 0.9))
            for k in 0..<n { p.addCurve(to: at(CGFloat(k + 1), 0.9), control1: at(CGFloat(k) + 0.08, 1.16), control2: at(CGFloat(k) + 0.92, 1.16)) }
            p.closeSubpath()
        }
    }
}
