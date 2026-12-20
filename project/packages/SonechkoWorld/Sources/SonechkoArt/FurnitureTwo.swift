import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsTwo: [String: Int] = ["herbs": 4, "pendant": 5, "sink": 4, "cooker": 3, "dresser": 4, "larder": 3, "catbed": 4, "teacorner": 4, "ktable": 4]
}

extension Pen {
    /// The furniture of the kitchen. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureTwo(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, cut = wd.carved
        func legs(_ xs: [CGFloat], _ top: CGFloat, _ width: CGFloat = 7) { for x in xs { wood(box(x, top, width, h - top - 1, 1), wd.shade, grain: 0) } }
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        /// Draws the left side and then the right one; `m` mirrors the numbers the second time.
        func sides(_ draw: ((CGFloat) -> CGFloat) -> Void) { draw { $0 }; draw { w - $0 } }
        func wicker(_ p: CGPath, _ t: Tone = Hue.sand) {
            let b = p.boundingBoxOfPath
            shape(p, t) { for r in 0..<7 { for c in 0..<13 where (r + c).isMultiple(of: 2) { paint(box(b.minX + CGFloat(c) * 5.8, b.minY + 1 + CGFloat(r) * 6.2, 5.4, 5.6, 1), t.carved.alpha(0.3)) } } }
        }
        switch (id, finish.shape) {
        case ("herbs", 1): // three pails on a rail, where nobody can knock them over
            tube([(-2, 5), (w + 2, 5)], 5, wd); for x in [-3.5, w + 3.5] as [CGFloat] { shape(oval(x, 5, 4.6, 4.6), wd.light) }
            for (i, x) in ([21, 60, 99] as [CGFloat]).enumerated() {
                outline(blob([(x - 3, 5), (x, 0.5), (x + 3, 5), (x, 12)], closed: false), 1.1, Hue.iron); for s in [-1, 1] as [CGFloat] { line([(x, 12), (x + s * 12, 36)], 0.8, Hue.iron) }
                moved(x, 38, scale: 0.86) { i == 0 ? basil(0, 0) : i == 1 ? thyme(0, 0) : thatOne(-5, 0, 19) }
                let pail = blob([(x - 13, 37), (x + 13, 37), (x + 9.5, 59), (x - 9.5, 59)], tension: 0.15)
                shape(pail, wd) { for k in [-4.5, 4.5] as [CGFloat] { line([(x + k, 38), (x + k * 0.8, 60)], 0.5, cut) }; paint(box(x - 14, 48, 28, 3.4, 0), Hue.brass); for y in [48, 51.4] as [CGFloat] { line([(x - 14, y), (x + 14, y)], 0.4) } }
                wood(box(x - 14.5, 34, 29, 6, 2.5), wd.light, grain: 0)
            }
        case ("herbs", 2): // a window box: basil, thyme, and that one
            basil(22, 36); thyme(58, 37); thatOne(92, 37, 22)
            for (x, known) in [(39, true), (77, true), (110, false)] as [(CGFloat, Bool)] { line([(x, 28), (x, 38)], 0.9, Hue.bark); plate(x, 23.5, known) }
            wood(box(3, 38, w - 6, 22, 3), wd, grain: 1); wood(box(0, 34, w, 7, 3), wd.light, grain: 0)
            for x in [26, 60, 94] as [CGFloat] { carvedHeart(x, 49, 1, cut) }
            for (x, e, n) in [(10, -4, 3), (78, 3, 2)] as [(CGFloat, CGFloat, Int)] { line([(x, 36), (x + e * 0.5, 46), (x + e, 58)], 0.8, Hue.moss); for k in 0..<n { let y = 42 + CGFloat(k) * 7; leafAt(x + e * CGFloat(k + 1) / 4, y, k.isMultiple(of: 2) ? 25 : 155, 9) } }
        case ("herbs", 3): // a palm house for three herbs. That one got the best room
            let hall = path { p in p.move(to: CGPoint(x: 38, y: 49)); p.addLine(to: CGPoint(x: 38, y: 19)); p.addCurve(to: CGPoint(x: 82, y: 19), control1: CGPoint(x: 38, y: -11), control2: CGPoint(x: 82, y: -11)); p.addLine(to: CGPoint(x: 82, y: 49)); p.closeSubpath() }
            let glass = path { p in p.addPath(hall); sides { m in p.addPath(poly([(m(38), 49), (m(38), 17), (m(11), 17), (m(4), 29), (m(4), 49)])) } }
            paint(glass, Hue.white.mixed(Hue.sky, 0.4).alpha(0.55))
            moved(21, 48, scale: 0.8) { basil(0, 0) }; moved(99, 49, scale: 0.8) { thyme(0, 0) }; thatOne(57, 49, 34)
            clipped(glass) { for x in [6, 46, 90] as [CGFloat] { paint(poly([(x, 52), (x + 20, -6), (x + 26, -6), (x + 6, 52)]), Hue.white.alpha(0.35)) } }
            sides { m in
                line([(m(21), 48), (m(22), 18)], 1.1, wd.shade); line([(m(50), 48), (m(50), 2)], 1.1, wd.shade)
                tube([(m(5), 48), (m(5), 29), (m(12), 17)], 3.2, wd, line: 0.7); wood(box(min(m(1), m(38)), 27, 37, 3.6, 1.5), wd, grain: 0); wood(box(min(m(9), m(38)), 13.5, 29, 4.5, 2), wd.light, grain: 0)
            }
            line([(39, 19), (81, 19)], 1.1, wd.shade); shape(hall.copy(strokingWithWidth: 4.4, lineCap: .butt, lineJoin: .round, miterLimit: 2), wd, shade: 0, line: 0.8)
            shape(oval(w / 2, -5.5, 3.6, 3.6), Hue.brass, shade: 0.1, line: 0.8); wood(box(0, 46, w, 14, 3), wd, grain: 0); for x in [21, w / 2, 99] as [CGFloat] { moved(x, 53, scale: 0.8) { plate(0, 0, x != w / 2) } }
        case ("herbs", _):
            wood(box(2, h - 12, w - 4, 10, 2), wd, grain: 1)
            for (i, t) in [4, 3, 4].enumerated() { moved(4 + CGFloat(i) * 37, h - 54, scale: 0.46) { greenItem(t) } }
        case ("pendant", 1): // plain straw
            line([(w / 2, 0), (w / 2, 74)], 1.2); glow(w / 2, 116, 46, Hue.sunshine, 0.6)
            for k in 0..<6 { let x = 10 + CGFloat(k) * 14.4; line([(w / 2, 70), (x, 104)], 1, Hue.sand.shade) }
            shape(blob([(w / 2 - 12, 72), (w / 2 + 12, 72), (w - 6, 108), (w / 2, 114), (6, 108)], tension: 0.35), Hue.sand) { for y in stride(from: CGFloat(78), to: 114, by: 6) { line([(0, y), (w, y)], 0.5, Hue.bark) } }
            shape(oval(w / 2, 114, 9, 8), Hue.sunshine, shade: 0, line: 0.7)
        case ("pendant", 2): // a straw hat, with a ribbon and nobody under it
            line([(w / 2, 0), (w / 2, 66)], 1.2); glow(w / 2, 114, 48, Hue.sunshine, 0.62); shape(oval(w / 2, 111, 11, 9), Hue.sunshine, shade: 0, line: 0.7)
            shape(blob([(0, 106), (14, 97), (w / 2, 93), (w - 14, 97), (w, 106), (w - 16, 112), (w / 2, 115), (16, 112)], tension: 0.6), Hue.sand) {
                for k in [0.88, 0.74, 0.6] as [CGFloat] { outline(oval(w / 2, 103, 46 * k, 11 * k), 0.5, Hue.bark) }
                for k in 0..<30 { let a = CGFloat(k) * .pi / 15; line([(w / 2 + cos(a) * 47, 104 + sin(a) * 11.5), (w / 2 + cos(a + 0.1) * 40, 104 + sin(a + 0.1) * 9.5)], 0.45, Hue.bark) }
            }
            shape(blob([(23, 101), (24, 82), (32, 69), (w / 2, 65), (w - 32, 69), (w - 24, 82), (w - 23, 101), (w / 2, 106)], tension: 0.5), Hue.sand) { for y in stride(from: CGFloat(71), to: 92, by: 5) { line([(16, y), (w / 2, y + 2), (w - 16, y)], 0.5, Hue.bark) } }
            shape(blob([(23.5, 90), (w / 2, 94), (w - 23.5, 90), (w - 23, 101), (w / 2, 106), (23, 101)], tension: 0.35), d.paint, shade: 0.12)
            for (a, b) in [(9, 116), (17, 113)] as [(CGFloat, CGFloat)] { tube([(w - 27, 98), (w - 27 + a * 0.4, 106), (w - 27 + a, b)], 4.2, d.paint.shade, line: 0.7) }
            for s in [-1, 1] as [CGFloat] { shape(blob([(w - 27, 97), (w - 27 + s * 11, 89), (w - 27 + s * 12, 102)], tension: 0.7), d.paint, shade: 0.12, line: 0.8) }; shape(oval(w - 27, 97, 3.4, 3.4), d.paint.light, shade: 0, line: 0.7)
        case ("pendant", 3): // silk and fringe, the kind that makes any table look like Sunday
            line([(w / 2, 0), (w / 2, 60)], 1.2); glow(w / 2, 114, 48, Hue.sunshine, 0.65)
            shape(oval(w / 2, 99, 40, 7), 0xFFE39A, shade: 0, line: 0.8); line([(w / 2, 104), (w / 2, 122)], 0.7); shape(oval(w / 2, 124, 3.4, 3.4), d.paint, shade: 0.1, line: 0.7)
            let silk = path { p in
                p.move(to: CGPoint(x: 34, y: 63)); p.addLine(to: CGPoint(x: 58, y: 63)); p.addCurve(to: CGPoint(x: 89, y: 97), control1: CGPoint(x: 72, y: 65), control2: CGPoint(x: 87, y: 78))
                for k in 0..<6 { let x = 89 - CGFloat(k) * 14.33; p.addQuadCurve(to: CGPoint(x: x - 14.33, y: 97), control: CGPoint(x: x - 7.2, y: 110)) }
                p.addCurve(to: CGPoint(x: 34, y: 63), control1: CGPoint(x: 5, y: 78), control2: CGPoint(x: 20, y: 65)); p.closeSubpath()
            }
            let hem: (CGFloat) -> CGFloat = { 97 + abs(sin(($0 - 3) / 14.33 * .pi)) * 6 }, xs = (0...36).map { 3 + CGFloat($0) * 2.39 }
            shape(poly(xs.map { ($0, hem($0) - 2) } + xs.reversed().enumerated().map { i, x in (x, hem(x) + (i.isMultiple(of: 2) ? 9 : 7.6)) }), d.trim, shade: 0.08, line: 0.8) { for x in xs.dropFirst() { line([(x, hem(x)), (x, hem(x) + 8)], 0.5, d.trim.deep) } }
            shape(silk, d.paint, shade: 0.1) { for k in [0, 2, 4] as [CGFloat] { paint(blob([(34 + k * 4, 62), (38 + k * 4, 62), (w / 2 + (k - 2) * 12, 80), (17.3 + k * 14.33, 112), (3 + k * 14.33, 112), (w / 2 + (k - 3) * 12.5, 80)], tension: 0.3), d.paint.light) } }
            for k in 1..<6 { let x = CGFloat(k); line([(34 + x * 4, 64), (w / 2 + (x - 3) * 12.3, 80), (3 + x * 14.33, 97)], 0.7, d.paint.deep) }
            shape(box(w / 2 - 14, 57, 28, 8, 3), d.trim, shade: 0.1); shape(oval(w / 2, 55, 4, 4), Hue.brass, shade: 0.1, line: 0.8)
        case ("pendant", 4): // a spray of bellflowers that learned to glow
            for y in stride(from: CGFloat(3), to: 42, by: 7.5) { outline(oval(w / 2, y, 2.4, 4.6), 1.2, Hue.brass.shade) }
            glow(w / 2, 100, 64, Hue.sunshine, 0.6)
            func bell(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
                glow(x, y + 12 * k, 17 * k, Hue.sunshine, 0.9); shape(oval(x, y + 9 * k, 5 * k, 6 * k), Hue.sunshine, shade: 0, line: 0.7)
                shape(blob([(x - 4 * k, y - 13 * k), (x + 4 * k, y - 13 * k), (x + 9 * k, y - 4 * k), (x + 9.5 * k, y + 3 * k), (x + 14 * k, y + 9 * k), (x + 7 * k, y + 6.5 * k), (x, y + 10 * k), (x - 7 * k, y + 6.5 * k), (x - 14 * k, y + 9 * k), (x - 9.5 * k, y + 3 * k), (x - 9 * k, y - 4 * k)], tension: 0.5), d.paint, shade: 0.12)
                for s in [-1, 1] as [CGFloat] { line([(x + s * 2 * k, y - 9 * k), (x + s * 4.5 * k, y + 4 * k)], 0.5, d.paint.deep) }; shape(oval(x, y - 13 * k, 5 * k, 3.6 * k), Hue.brass, shade: 0.1, line: 0.8)
            }
            for s in [-1, 1] as [CGFloat] { tube([(w / 2, 66), (w / 2 + s * 12, 54), (w / 2 + s * 20, 60), (w / 2 + s * 20, 72)], 3.6, Hue.brass.shade, line: 0.7); bell(w / 2 + s * 20, 85, 0.82) }
            for s in [-1, 1] as [CGFloat] { tube([(w / 2, 74), (w / 2 + s * 22, 50), (w / 2 + s * 37, 60), (w / 2 + s * 38, 76)], 4, Hue.brass, line: 0.8); bell(w / 2 + s * 38, 92, 0.95) }
            tube([(w / 2, 40), (w / 2, 88)], 5.5, Hue.brass); shape(oval(w / 2, 44, 6, 4.5), Hue.brass, shade: 0.12); shape(oval(w / 2, 67, 8.5, 8), d.paint, shade: 0.14); for a in [-28, 208] as [CGFloat] { leafAt(w / 2, 58, a, 15, Hue.brass) }
            bell(w / 2, 102, 1)
        case ("pendant", _):
            line([(w / 2, 0), (w / 2, 74)], 1.2); glow(w / 2, 116, 46, Hue.sunshine, 0.6)
            shape(blob([(w / 2 - 8, 70), (w / 2 + 8, 70), (w / 2 + 22, 86), (w - 6, 108), (w / 2, 114), (6, 108), (w / 2 - 22, 86)], tension: 0.5), d.paint)
            shape(oval(w / 2, 114, 9, 8), Hue.sunshine, shade: 0, line: 0.7)
        case ("sink", 1): // a china sink in a gathered skirt
            let skirt = Fabric(name: "", base: d.paint, accent: d.trim, pattern: .gingham)
            for x in [10, w - 18] as [CGFloat] { wood(blob([(x - 1, 90), (x + 9, 90), (x + 7, h - 1), (x + 1, h - 1)], tension: 0.2), d.paint.shade, grain: 0) }
            cloth(scallops(6, w - 6, 46, 104, 8, 6), skirt, scale: 1, shade: 0.06); for k in 0..<15 { let x = 14 + CGFloat(k) * 7.7; line([(x, 50), (x + 1, k.isMultiple(of: 3) ? 100 : k.isMultiple(of: 2) ? 78 : 66)], 0.55, d.paint.deep) }
            shape(box(0, 38, w, 10, 4), Hue.white, shade: 0.1)
            shape(blob([(16, 45), (90, 45), (89, 64), (82, 72), (24, 72), (17, 64)], tension: 0.3), Hue.white, shade: 0.1) { paint(box(10, 52, 90, 4, 0), d.paint); paint(box(10, 58, 90, 1.4, 0), d.paint) }
            shape(box(24, 36.5, 58, 8, 3), Hue.slate.light, shade: 0, line: 0.7)
            tube([(53, 38), (53, 17), (59, 8), (69, 9), (71, 20)], 5, Hue.brass, line: 0.9); for x in [42, 64] as [CGFloat] { tube([(x, 37), (x, 31)], 3.4, Hue.brass, line: 0.7); shape(box(x - 6, 27, 12, 5, 2), Hue.white, shade: 0, line: 0.8) }
            shape(oval(13, 37, 9, 3), Hue.cream, shade: 0, line: 0.7); shape(box(7, 30, 12, 6.5, 3), d.paint.light, shade: 0.1, line: 0.8)
            prop(0) { for i in 0..<3 { shape(oval(102 + CGFloat(i) * 3, 33 - CGFloat(i) * 5, 14, 4.4), [Hue.cream, d.paint, Hue.cream][i], shade: 0, line: 0.7) } }
        case ("sink", 2): // a bathtub, because the plates work hard too
            tube([(66, 50), (66, 4), (60, -5), (50, -4), (46, 2)], 4, Hue.brass, line: 0.8); shape(blob([(38, 8), (41, 2), (51, 2), (54, 8)], tension: 0.5), Hue.brass, shade: 0.1, line: 0.8)
            for (a, b) in [(41, 18), (46, 24), (51, 19), (43, 28), (50, 31)] as [(CGFloat, CGFloat)] { line([(a, b - 6), (a, b)], 0.8, Hue.sky.shade) }
            shape(oval(66, 22, 4.4, 4.4), Hue.white, shade: 0.06, line: 0.8); line([(63.6, 22), (68.4, 22)], 0.5); line([(66, 19.6), (66, 24.4)], 0.5)
            sides { m in tube([(m(30), 96), (m(20), 104), (m(23), 114)], 7, Hue.brass.shade); shape(oval(m(22), 117, 7, 4.4), Hue.brass, shade: 0.12, line: 0.8) }
            for (x, t) in [(56, Hue.cream), (66, d.paint.light)] as [(CGFloat, Tone)] { shape(oval(x, 39, 11, 11), t, shade: 0.06, line: 0.8); outline(oval(x, 39, 7, 7), 0.5) }
            shape(blob([(20, 42), (15, 32), (22, 33), (26, 29), (25, 22), (32, 18), (38, 22), (37, 29), (41, 35), (39, 42)], tension: 0.6), Hue.sunshine, shade: 0.12, line: 0.9); shape(blob([(37, 22.6), (44.5, 25), (37, 28)], tension: 0.4), Hue.apricot, shade: 0, line: 0.7); dot(33.4, 23.4, 1.3)
            for (x, y, r) in [(16, 42, 7), (27, 43, 8), (39, 43, 7), (50, 44, 8), (61, 43, 7), (72, 44, 8), (82, 44, 6)] as [(CGFloat, CGFloat, CGFloat)] { shape(oval(x, y, r, r * 0.8), Hue.white, shade: 0.1, line: 0.7) }
            shape(blob([(5, 34), (30, 47), (w / 2, 49), (w - 6, 48), (w - 9, 68), (w - 19, 88), (w - 38, 99), (w / 2, 101), (38, 99), (19, 88), (9, 64)], tension: 0.45), d.paint)
            line([(w - 20, 48), (w - 19, 58), (w - 24, 66)], 0.9, Hue.brass.shade); shape(oval(w - 24, 69, 4, 3.4), Hue.iron, shade: 0.12, line: 0.8)
            tube([(2, 31), (10, 38), (28, 46), (50, 47.5), (w - 5, 47.5)], 6, Hue.white, line: 0.9); wood(box(82, 38, w - 83, 6.5, 2), Hue.bark, grain: 1)
            prop(0) { for i in 0..<3 { shape(oval(102 + CGFloat(i) * 3, 33 - CGFloat(i) * 5, 14, 4.4), [Hue.cream, d.paint, Hue.cream][i], shade: 0, line: 0.7) } }
        case ("sink", 3): // a washstand with a tiled back, open below
            let back = blob([(4, 44), (4, 14), (14, 5), (40, 4), (w / 2, -7), (w - 40, 4), (w - 14, 5), (w - 4, 14), (w - 4, 44)], tension: 0.45)
            wood(back, d.paint, grain: 0)
            let tiles = blob([(11, 44), (11, 18), (18, 11), (42, 10), (w / 2, 0), (w - 42, 10), (w - 18, 11), (w - 11, 18), (w - 11, 44)], tension: 0.45)
            shape(tiles, Hue.white, shade: 0.05, line: 0.8) { for (r, y) in stride(from: CGFloat(-4), to: 40, by: 11).enumerated() { for (c, x) in stride(from: CGFloat(13), to: w - 10, by: 11).enumerated() { outline(box(x, y, 11, 11, 0), 0.35, Hue.slate); if (r + c).isMultiple(of: 2) { paint(poly([(x + 5.5, y + 2), (x + 9, y + 5.5), (x + 5.5, y + 9), (x + 2, y + 5.5)]), d.paint.alpha(0.85)) } } } }
            for x in [7, w - 16] as [CGFloat] { wood(box(x, 46, 9, h - 48, 2), d.paint, grain: 0); shape(oval(x + 4.5, 86, 6.5, 5), d.paint, shade: 0.12, line: 0.8) }
            wood(box(3, 101, w - 6, 8, 2), d.paint.light, grain: 0)
            wicker(blob([(24, 84), (60, 84), (56, 101), (28, 101)], tension: 0.25)); for (x, t) in [(31, Hue.cream), (41, d.paint.light), (51, Hue.cream)] as [(CGFloat, Tone)] { shape(oval(x, 82, 6.5, 5), t, shade: 0.1, line: 0.7); outline(oval(x, 82, 3, 2.2), 0.4) }
            shape(box(72, 86, 36, 15, 5), d.paint, shade: 0.14); shape(box(69, 83, 42, 5, 2), d.paint.light, shade: 0, line: 0.8); shape(oval(90, 81, 3, 2.6), Hue.brass, shade: 0, line: 0.7); for x in [69, 111] as [CGFloat] { outline(oval(x, 92, 3.4, 3), 1, Hue.brass.shade) }
            shape(box(0, 38, w, 10, 4), Hue.white, shade: 0.1); shape(blob([(20, 44), (100, 44), (99, 66), (91, 75), (29, 75), (21, 66)], tension: 0.3), Hue.white, shade: 0.12); for x in stride(from: CGFloat(30), to: 94, by: 10) { line([(x, 50), (x, 69)], 0.5, Hue.slate) }
            shape(box(28, 36.5, 64, 8, 3), Hue.slate.light, shade: 0, line: 0.7)
            tube([(46, 20), (74, 20)], 4.5, Hue.brass, line: 0.8); tube([(60, 20), (60, 30)], 5, Hue.brass, line: 0.8); for x in [45, 75] as [CGFloat] { shape(oval(x, 20, 5, 5), Hue.brass, shade: 0.1); for s in [-1, 1] as [CGFloat] { line([(x - s * 4, 16), (x + s * 4, 24)], 0.7) } }
            prop(0) { for i in 0..<3 { shape(oval(102 + CGFloat(i) * 3, 33 - CGFloat(i) * 5, 14, 4.4), [Hue.cream, d.paint, Hue.cream][i], shade: 0, line: 0.7) } }
        case ("sink", _):
            wood(box(6, 50, w - 12, h - 52, 3), d.paint, grain: 0); for x in [14, 72] as [CGFloat] { shape(box(x, 66, 50, h - 76, 4), d.paint.light, shade: 0.08, line: 0.8); dot(x == 14 ? 57 : 79, 92, 2.6, Hue.brass) }
            shape(box(18, 42, 72, 26, 5), Hue.cream, shade: 0.1); wood(box(2, 38, w - 4, 11, 3), Hue.bark, grain: 1); shape(box(26, 37, 56, 9, 3), Hue.slate.light, shade: 0, line: 0.7)
            outline(blob([(54, 38), (54, 14), (64, 8), (74, 16), (74, 22)], closed: false), 2.4, Hue.brass.shade); dot(54, 24, 3, Hue.brass)
            prop(0) { for i in 0..<3 { shape(oval(102 + CGFloat(i) * 3, 33 - CGFloat(i) * 5, 14, 4.4), [Hue.cream, Hue.rose, Hue.sky][i], shade: 0, line: 0.7) } }
        case ("cooker", 1): // cast iron on curved legs, with a shelf that keeps the plates warm
            let c = d.paint, f = CGFloat(frame % 3) * 2
            shape(oval(50, 13, 17, 17), Hue.slate.light, shade: 0.1); tube([(50, 58), (50, 16)], 17, Hue.iron); shape(box(39, 34, 22, 6, 2), Hue.slate, shade: 0, line: 0.7)
            shape(box(8, 62, 84, 52, 2), c.shade, shade: 0.04) { for x in stride(from: CGFloat(22), to: 92, by: 14) { line([(x, 64), (x, 112)], 0.5, c.deep) } }
            for (i, t) in [Hue.cream, c.light, Hue.cream].enumerated() { shape(oval(22, 54 - CGFloat(i) * 4.5, 15, 4.4), t, shade: 0, line: 0.7) }; for (x, t) in [(66, Hue.cream), (79, c.light), (92, Hue.cream)] as [(CGFloat, Tone)] { shape(box(x - 5, 43, 10, 13, 2), t, shade: 0.12, line: 0.8); shape(box(x - 5.5, 39, 11, 5, 2), Hue.brass, shade: 0, line: 0.7) }
            sides { m in tube([(m(6), 76), (m(5), 68), (m(14), 64)], 3.4, Hue.brass, line: 0.7) }; shape(box(0, 55, w, 8, 3), Hue.iron, shade: 0.1)
            shape(box(14, 89, 36, 24, 5), c.light); shape(box(11, 85, 42, 6, 2.5), Hue.cream, shade: 0); dot(32, 82, 3, Hue.terracotta); line([(28, 80 - f), (33, 73 - f), (28, 66 - f)], 0.9, Hue.white); line([(41, 82 - f), (45, 75 - f), (41, 68 - f)], 0.9, Hue.white)
            prop(0) { shape(blob([(58, 99), (88, 99), (84, 112), (62, 112)], tension: 0.3), Hue.iron); tube([(86, 101), (97, 97)], 4, Hue.iron, line: 0.8) }
            sides { m in tube([(m(17), 180), (m(8), 189), (m(11), 201)], 9, c.shade); shape(oval(m(10), 202, 7, 3.6), Hue.brass, shade: 0.1, line: 0.8) }
            shape(blob([(6, 176), (w - 6, 176), (w - 12, 190), (50, 184), (12, 190)], tension: 0.35), c.shade)
            shape(box(4, 119, w - 8, 62, 5), c); shape(box(-1, 111, w + 2, 11, 4), Hue.iron); for x in [20, 35, 65, 80] as [CGFloat] { shape(oval(x, 128, 3.4, 3.4), Hue.brass, shade: 0.1, line: 0.7) }
            shape(box(10, 136, 51, 39, 6), c.light, shade: 0.06, line: 0.9); let door = blob([(16, 170), (16, 152), (24, 144), (36, 142), (48, 144), (55, 152), (55, 170)], tension: 0.35)
            shape(door, Hue.walnut.deep, shade: 0); glow(36, 162, 24, Hue.apricot, 0.8); moved(18, 140, scale: 0.36) { bakeItem(4) }; outline(door); tube([(18, 139.5), (53, 139.5)], 2.6, Hue.brass, line: 0.6)
            shape(box(66, 136, 24, 19, 4), c.light, shade: 0.06, line: 0.9); for x in [71, 76, 81] as [CGFloat] { shape(box(x, 140, 3.4, 11, 1.5), Hue.walnut.deep, shade: 0, line: 0.5); glow(x + 1.7, 148, 7, Hue.sunshine, 0.9) }; dot(87, 145.5, 1.8, Hue.brass)
            shape(box(66, 159, 24, 16, 4), c.light, shade: 0.08, line: 0.9); tube([(73, 166), (83, 166)], 2.6, Hue.brass, line: 0.6)
        case ("cooker", 2): // a whitewashed stove painted with flowers, like in a village house
            let c = d.paint, plaster = Hue.white.mixed(c, 0.2), f = CGFloat(frame % 3) * 2
            func sprig(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
                line([(x + s * 2, y), (x - s * 4, y - 18), (x + s * 1, y - 38), (x - s * 2, y - 52)], 0.8, Hue.moss)
                for (dy, a) in [(-8, -40), (-16, 215), (-30, -35), (-38, 210)] as [(CGFloat, CGFloat)] { leafAt(x - s * 1.5, y + dy, s > 0 ? a : 180 - a, 9, Hue.moss) }
                flower(x - s * 3, y - 22, 6, Hue.honey, petals: 5, heart: Hue.terracotta); flower(x - s * 2, y - 50, 6.5, Hue.terracotta, petals: 6)
            }
            let breast = blob([(12, 114), (12, 94), (24, 72), (28, 46), (27, 6), (73, 6), (72, 46), (76, 72), (88, 94), (88, 114)], tension: 0.28)
            shape(breast, plaster, shade: 0.07) { paint(box(0, 26, w, 7, 0), c); for y in [26, 33] as [CGFloat] { line([(20, y), (80, y)], 0.5) }; for k in 0..<7 { dot(29 + CGFloat(k) * 7, 29.5, 1.4, plaster) } }
            for s in [-1, 1] as [CGFloat] {
                line([(50, 76), (50 + s * 8, 66), (50 + s * 18, 62)], 0.8, Hue.moss); leafAt(50 + s * 5, 70, s > 0 ? 35 : 145, 13, Hue.moss); leafAt(50 + s * 9, 65, s > 0 ? -60 : 240, 11, Hue.leaf)
                flower(50 + s * 17, 61, 5.2, Hue.honey, petals: 5, heart: Hue.terracotta); for (a, b) in [(9, 46), (13, 49)] as [(CGFloat, CGFloat)] { shape(oval(50 + s * a, b, 2.2, 2.2), Hue.terracotta, shade: 0, line: 0.5) }
            }
            line([(50, 80), (50, 64)], 1, Hue.moss); flower(50, 56, 12, c, petals: 7, heart: Hue.honey); outline(breast); shape(box(21, 0, 58, 9, 3), c, shade: 0.12)
            shape(blob([(1, 118), (w - 1, 118), (w, 198), (w - 3, 205), (3, 205), (0, 198)], tension: 0.12), plaster, shade: 0.05); shape(box(-1, 194, w + 2, 11.5, 3), c, shade: 0.12)
            sprig(10, 190, 1); sprig(w - 10, 190, -1)
            shape(blob([(19, 190), (19, 158), (30, 138), (50, 131), (70, 138), (81, 158), (81, 190)], tension: 0.4), c, shade: 0.08)
            let mouth = blob([(26, 190), (26, 161), (35, 146), (50, 140), (65, 146), (74, 161), (74, 190)], tension: 0.4)
            shape(mouth, Hue.walnut.deep, shade: 0); glow(50, 172, 34, Hue.apricot, 0.9); flame(37, 168 - f / 2, 0.8); flame(64, 166 - (2 - f / 2), 0.75); flame(50, 158 + f / 2, 1.05); moved(27, 156, scale: 0.34) { bakeItem(4) }; moved(45, 155, scale: 0.3) { bakeItem(3) }; outline(mouth); shape(box(14, 186, 72, 7, 3), c.light, shade: 0.1)
            shape(box(-1, 111, w + 2, 11, 5), c, shade: 0.12); for x in [20, 35, 65, 80] as [CGFloat] { shape(oval(x, 117, 3, 3), Hue.brass, shade: 0.1, line: 0.7) }
            shape(box(14, 89, 36, 23, 8), Hue.terracotta); shape(box(12, 85, 40, 6, 2.5), Hue.terracotta.light, shade: 0); dot(32, 82, 3, Hue.brass); for (x, y) in [(28, 78), (41, 80)] as [(CGFloat, CGFloat)] { line([(x, y - f), (x + 4, y - 7 - f), (x, y - 14 - f)], 0.9, Hue.slate.light) }
            prop(0) { shape(blob([(58, 98), (88, 98), (84, 112), (62, 112)], tension: 0.3), Hue.iron) }
        case ("cooker", _):
            let c = d.paint
            shape(blob([(18, 4), (w - 18, 4), (w - 24, 46), (w - 4, 74), (4, 74), (24, 46)], tension: 0.12), c.light, shade: 0.1); line([(8, 68), (w - 8, 68)], 0.7)
            shape(box(4, 120, w - 8, h - 124, 5), c); shape(box(0, 112, w, 11, 3), Hue.iron)
            shape(box(16, 142, w - 32, 42, 5), Hue.walnut.deep, shade: 0); glow(w / 2, 170, 26, Hue.apricot, 0.75); moved(w / 2 - 18, 148, scale: 0.36) { bakeItem(4) }; outline(box(16, 142, w - 32, 42, 5)); line([(22, 137), (w - 22, 137)], 1.7, Hue.brass.shade)
            for x in [20, 35, 65, 80] as [CGFloat] { dot(x, 130, 3.2, Hue.brass) }
            shape(box(14, 88, 36, 25, 5), Hue.teal); shape(box(11, 84, 42, 6, 3), Hue.teal.light, shade: 0); dot(32, 81, 3, Hue.terracotta)
            prop(0) { shape(blob([(58, 98), (88, 98), (84, 112), (62, 112)], tension: 0.3), Hue.iron) }; let f = CGFloat(frame % 3) * 2; line([(28, 74 - f), (33, 64 - f), (28, 54 - f)], 0.9, Hue.white); line([(40, 76 - f), (44, 68 - f), (40, 60 - f)], 0.9, Hue.white)
        case ("dresser", 1): // glass doors, so the best cups can look out
            for x in [3, w - 16] as [CGFloat] { shape(blob([(x, h - 14), (x + 13, h - 14), (x + 10, h - 1), (x + 3, h - 1)], tension: 0.3), d.paint.shade) }
            wood(box(4, 10, w - 8, 62, 3), d.paint, grain: 0)
            for (x, side, t, plate) in [(6, -1, Hue.rose, Hue.sky), (43, 1, Hue.honey, Hue.rose)] as [(CGFloat, CGFloat, Tone, Tone)] {
                wood(box(x, 15, 35, 54, 3), d.paint.light, grain: 0)
                let pane = blob([(x + 4, 65), (x + 4, 30), (x + 9, 22), (x + 17.5, 19), (x + 26, 22), (x + 31, 30), (x + 31, 65)], tension: 0.35)
                shape(pane, Hue.white.mixed(Hue.sky, 0.4), shade: 0) {
                    cup(x + 16, 42, 0.31, Hue.cream, t); wood(box(x, 41.5, 35, 4, 0), d.paint.light, grain: 0)
                    shape(oval(x + 17.5 + side * 5, 55.5, 8.5, 8.5), plate, shade: 0, line: 0.7); outline(oval(x + 17.5 + side * 5, 55.5, 5, 5), 0.4); cup(x + 16 - side * 4, 65, 0.27, Hue.cream, t)
                    paint(poly([(x + 3, 60), (x + 20, 18), (x + 26, 18), (x + 9, 60)]), Hue.white.alpha(0.3))
                }
                outline(pane, 0.9); shape(oval(x + 17.5 - side * 15.5, 45, 2, 2), Hue.brass, shade: 0, line: 0.6)
            }
            paint(box(8, 72, w - 16, 24, 0), Hue.cream); line([(8, 72), (w - 8, 72)], 0.8); for x in [8, w - 8] as [CGFloat] { for y in [78, 84, 90] as [CGFloat] { shape(oval(x, y, 3.8, 3.6), d.paint.light, shade: 0.15, line: 0.7) } }
            wood(box(0, 5, w, 8, 3), wd, grain: 0)
            prop(2) { moved(12, 74.5, scale: 0.24) { clayItem(6) } }; prop(3) { moved(44, 73.5, scale: 0.24) { clayItem(5) } }
            wood(box(2, 100, w - 4, 64, 3), d.paint, grain: 0); for x in [7, 44] as [CGFloat] {
                shape(box(x, 106, 33, 16, 3), d.paint.light, shade: 0.08, line: 0.8); shape(blob([(x + 12, 112), (x + 21, 112), (x + 20, 116), (x + 13, 116)], tension: 0.5), Hue.brass, shade: 0, line: 0.6)
                shape(box(x, 126, 33, 33, 3), d.paint.light, shade: 0.08, line: 0.8); outline(blob([(x + 6, 154), (x + 6, 139), (x + 16.5, 131), (x + 27, 139), (x + 27, 154)], tension: 0.4), 0.6, d.paint.deep); dot(x == 7 ? 36 : 48, 144, 2, Hue.brass)
            }
            wood(box(-1, 95, w + 2, 8, 3), wd, grain: 0)
        case ("dresser", 2): // a hook for every cup, and a drawer for everything else
            for x in [8, w - 18] as [CGFloat] { wood(box(x, h - 12, 10, 11, 2), wd.shade, grain: 0) }
            wood(box(4, 10, w - 8, 88, 3), d.paint, grain: 0); for x in [24, 42, 60] as [CGFloat] { line([(x, 15), (x, 94)], 0.5, d.paint.deep) }; wood(box(0, 5, w, 8, 3), wd, grain: 0)
            for (r, y) in ([19, 46] as [CGFloat]).enumerated() {
                wood(box(8, y, w - 16, 4.5, 1.5), wd, grain: 0)
                for k in 0..<4 {
                    let x = 16 + CGFloat(k) * 17.6
                    line([(x, y + 3), (x + 1.6, y + 7)], 1, Hue.brass.shade)
                    rotated(-14, x, y + 6) {
                        outline(oval(x + 1.4, y + 9, 3.2, 3.2), 1.3, Hue.cream.shade); outline(oval(x + 1.4, y + 9, 4.3, 4.3), 0.4)
                        shape(blob([(x - 6, y + 11), (x + 5, y + 12), (x + 7, y + 17), (x + 5, y + 22), (x - 6, y + 23)], tension: 0.35), Hue.cream, shade: 0.1, line: 0.8) { paint(box(x - 1, y + 9, 2.8, 16, 0), [Hue.rose, Hue.sky, Hue.honey][(r + k) % 3]) }
                        shape(oval(x - 6, y + 17, 2.4, 6), Hue.oat, shade: 0, line: 0.7)
                    }
                }
            }
            prop(2) { moved(12, 74.5, scale: 0.24) { clayItem(6) } }; prop(3) { moved(44, 73.5, scale: 0.24) { clayItem(5) } }
            wood(box(2, 100, w - 4, 67, 3), wd.shade, grain: 0); wood(box(-1, 95, w + 2, 8, 3), wd, grain: 0)
            func drawer(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ t: Tone) { shape(box(x, y, a, b, 2), t, shade: 0.1, line: 0.8); shape(oval(x + a / 2, y + b / 2, 2.2, 2.2), Hue.brass, shade: 0, line: 0.6) }
            for r in 0..<4 { for c in 0..<3 { drawer(6 + CGFloat(c) * 24.4, 106 + CGFloat(r) * 14.8, 23, 13, [d.paint, wd.light, d.paint.light, Hue.cream][(r * 3 + c * 2) % 4]) } }
            cloth(blob([(60, 125), (62, 118), (70, 116), (76, 119), (77, 125)], tension: 0.6), .honey, scale: 0.5, shade: 0, line: 0.7); drawer(53.2, 122.5, 26, 15, d.paint)
        case ("dresser", 3): // an open plate rack with carved sides, on a painted chest
            for y in [38, 67] as [CGFloat] { wood(box(5, y, w - 10, 4.5, 1.5), wd, grain: 0) }
            for (i, x) in ([20, 42, 64] as [CGFloat]).enumerated() { shape(oval(x, 27, 11.5, 11.5), Hue.white, shade: 0.06); outline(oval(x, 27, 9, 9), 1.9, d.paint); flower(x, 27, 5, [Hue.rose, d.paint, Hue.honey][i], petals: 5); cup(x - 1, 66.5, 0.3, Hue.cream, [Hue.honey, Hue.rose, Hue.sky][i]) }
            sides { m in wood(blob([(m(3), 8), (m(10), 8), (m(12), 20), (m(7), 29), (m(12), 40), (m(8), 54), (m(13), 68), (m(9), 80), (m(14), 98), (m(1), 98), (m(1), 60), (m(0), 30)], tension: 0.5), wd.light, grain: 0); for y in [18, 47, 72] as [CGFloat] { dot(m(5.5), y, 1.4, wd.deep) } }
            wood(box(1, 5, w - 2, 8, 3), wd, grain: 0)
            prop(2) { moved(12, 74.5, scale: 0.24) { clayItem(6) } }; prop(3) { moved(44, 73.5, scale: 0.24) { clayItem(5) } }
            for x in [18, w - 18] as [CGFloat] { shape(oval(x, h - 9, 8, 8), wd.shade, shade: 0.12); for k in 0..<3 { let a = CGFloat(k) * .pi / 3; line([(x - cos(a) * 7, h - 9 - sin(a) * 7), (x + cos(a) * 7, h - 9 + sin(a) * 7)], 0.6) }; shape(oval(x, h - 9, 2.6, 2.6), Hue.brass, shade: 0, line: 0.6) }
            wood(blob([(1, 100), (w - 1, 100), (w - 5, 163), (5, 163)], tension: 0.08), d.paint, grain: 0)
            for x in [24, w - 24] as [CGFloat] {
                shape(blob([(x - 15, 156), (x - 15, 120), (x - 8, 111), (x, 108), (x + 8, 111), (x + 15, 120), (x + 15, 156)], tension: 0.35), d.paint.light, shade: 0.05, line: 0.8)
                line([(x, 152), (x, 130)], 0.9, Hue.moss); for s in [-1, 1] as [CGFloat] { line([(x, 148), (x + s * 7, 142), (x + s * 8, 135)], 0.7, Hue.moss); leafAt(x, 150, s > 0 ? -12 : 192, 11, Hue.moss); leafAt(x + s * 2, 138, s > 0 ? -42 : 222, 8, Hue.leaf); flower(x + s * 8.5, 132, 4.6, Hue.honey, petals: 5, heart: Hue.terracotta) }; flower(x, 123, 8.5, d.trim, petals: 7, heart: Hue.terracotta)
            }
            shape(box(w / 2 - 5, 104, 10, 13, 2), Hue.brass, shade: 0.1, line: 0.8); dot(w / 2, 109, 1.5); line([(w / 2, 109), (w / 2, 113)], 0.7)
            wood(box(2, 159, w - 4, 7, 2), wd.shade, grain: 0); wood(box(-1, 95, w + 2, 8, 3), wd, grain: 0)
        case ("dresser", _):
            wood(box(5, 6, w - 10, 94, 3), d.paint, grain: 0); for y in [14, 44, 72] as [CGFloat] { paint(box(11, y, w - 22, y == 72 ? 22 : 25, 1), Hue.cream); wood(box(8, y + (y == 72 ? 21 : 24), w - 16, 4, 1), d.paint.light, grain: 0) }
            for (i, t) in [Hue.rose, Hue.sky, Hue.honey].enumerated() { shape(oval(22 + CGFloat(i) * 20, 28, 9, 9.5), t, shade: 0, line: 0.7); outline(oval(22 + CGFloat(i) * 20, 28, 5, 5.5), 0.4); cup(22 + CGFloat(i) * 20, 68, 0.3, Hue.cream, t) }
            prop(2) { moved(12, 70, scale: 0.24) { clayItem(6) } }; prop(3) { moved(44, 69, scale: 0.24) { clayItem(5) } }
            wood(box(1, 98, w - 2, h - 100, 3), d.paint, grain: 0); wood(box(0, 95, w, 8, 2), wd, grain: 0); for x in [8, 44] as [CGFloat] { shape(box(x, 110, 32, h - 118, 3), d.paint.light, shade: 0.08, line: 0.8); dot(x == 8 ? 34 : 50, 140, 2.2, Hue.brass) }
        case ("larder", 1): // a ladder that found steadier work
            let left: (CGFloat) -> CGFloat = { 13 - ($0 - 4) * 0.044 }
            sides { m in wood(poly([(m(13), 4), (m(18.5), 4), (m(10), h - 2), (m(4), h - 2)]), wd.shade, grain: 0) }
            line([(11, 11), (6, 18), (4, 40), (5, 64)], 1.2, Hue.sand.deep); dot(11, 11, 1.8, Hue.brass); for k in 0..<7 { let x: CGFloat = k.isMultiple(of: 2) ? 2 : 8, y = 22 + CGFloat(k) * 7.4; shape(blob([(x, y - 7), (x + 1.6, y - 3.4), (x + 4.8, y + 0.6), (x, y + 4.4), (x - 4.8, y + 0.6), (x - 1.6, y - 3.4)], tension: 0.6), k.isMultiple(of: 3) ? Hue.cream : 0xD9985A, shade: 0.14, line: 0.7) }
            let rows: [[(CGFloat, CGFloat, () -> Void)]] = [
                [(10, 0.25, { self.berryItem(4) }), (26.5, 0.25, { self.berryItem(4) })], [(8.5, 0.27, { self.bakeItem(4) }), (28.5, 0.24, { self.bakeItem(3) })],
                [(6.5, 0.23, { self.berryItem(4) }), (19.5, 0.23, { self.berryItem(4) }), (32.5, 0.23, { self.berryItem(4) })], [(6, 0.26, { self.clayItem(4) }), (30, 0.27, { self.bakeItem(1) })],
            ]
            for (r, y) in ([44, 84, 124, 164] as [CGFloat]).enumerated() { for (x, k, draw) in rows[r] { moved(x, y - 90 * k, scale: k, draw) }; wood(box(left(y) - 1, y, w - left(y) * 2 + 2, 5.5, 2), wd, grain: 0) }
            for (x, y) in [(17, 183), (26, 179), (36, 180), (45, 183), (31, 175)] as [(CGFloat, CGFloat)] { shape(oval(x, y, 8, 6.4), 0xD9B27C, shade: 0.14, line: 0.8); dot(x - 2, y - 1, 0.9, Hue.bark); dot(x + 3, y + 1, 0.8, Hue.bark) }
            wicker(blob([(8, 184), (w - 8, 184), (w - 12, 203), (12, 203)], tension: 0.25)); tube([(8, 184), (w / 2, 186), (w - 8, 184)], 4.5, Hue.sand.shade, line: 0.8)
            wood(box(8, 1, w - 16, 7, 2.5), wd, grain: 0)
        case ("larder", 2): // a door to open, and jam behind it
            for x in [18, w - 10] as [CGFloat] { shape(oval(x, h - 4, 6, 5), wd.shade) }
            wood(box(12, 4, w - 15, h - 8, 3), wd, grain: 0); shape(box(17, 11, w - 24, h - 22, 2), wd.deep, shade: 0, line: 0.8)
            let rows: [[(CGFloat, CGFloat, () -> Void)]] = [
                [(14.5, 0.24, { self.berryItem(4) }), (29.5, 0.24, { self.berryItem(4) })], [(14.5, 0.24, { self.berryItem(4) }), (29.5, 0.24, { self.berryItem(4) })], [(15, 0.22, { self.bakeItem(4) }), (33, 0.22, { self.bakeItem(3) })],
                [(14.5, 0.24, { self.berryItem(4) }), (32, 0.23, { self.lightItem(3) })], [(13, 0.26, { self.bakeItem(1) }), (32, 0.22, { self.clayItem(4) })],
            ]
            for (r, y) in ([43, 79, 115, 151, 190] as [CGFloat]).enumerated() { for (x, k, draw) in rows[r] { moved(x, y - 90 * k, scale: k, draw) }; wood(box(16, y, w - 22, 4.5, 1), wd.light, grain: 0) }
            wood(poly([(14, 8), (1.5, 3), (1.5, h), (14, h - 8)]), wd, grain: 0); for (a, b) in [(17, 60), (72, 127), (139, 193)] as [(CGFloat, CGFloat)] { outline(blob([(11.5, a + 1.5), (4, a), (4, b + 2), (11.5, b)], tension: 0.06), 0.7, cut) }
            for y in [52, 118] as [CGFloat] { for (x, t) in [(5, Hue.terracotta), (10, Hue.moss)] as [(CGFloat, Tone)] { shape(box(x - 2.2, y - 10, 4.4, 10, 1.4), t, shade: 0.1, line: 0.6); paint(box(x - 2.2, y - 10, 4.4, 2.6, 1), Hue.cream) }; wood(poly([(2, y - 1), (13, y - 1.6), (13, y + 4), (2, y + 5)]), wd.light, grain: 0) }
            shape(blob([(7.8, 170), (4.4, 162), (5.8, 158.4), (7.8, 161), (9.8, 158.4), (11.2, 162)], tension: 0.7), cut, shade: 0, line: 0.6); dot(4, 102, 2, Hue.brass)
            wood(box(8, 1, w - 10, 8, 3), wd.light, grain: 0)
        case ("larder", _):
            wood(box(1, 2, w - 2, h - 4, 3), wd, grain: 0)
            for (r, y) in ([8, 48, 88, 128, 168] as [CGFloat]).enumerated() {
                paint(box(6, y, w - 12, 34, 1), wd.deep.alpha(0.6)); wood(box(3, y + 33, w - 6, 5, 1), wd.light, grain: 0)
                let things: [(CGFloat, () -> Void)] = [[(8, { self.berryItem(4) }), (32, { self.berryItem(4) })], [(6, { self.bakeItem(4) }), (33, { self.bakeItem(3) })], [(8, { self.clayItem(4) }), (32, { self.bakeItem(1) })], [(8, { self.berryItem(3) }), (33, { self.lightItem(3) })], [(7, { self.bakeItem(1) }), (32, { self.paperItem(5) })]][r]
                for t in things { moved(t.0, y + 6, scale: 0.275, t.1) }
            }
        case ("catbed", 1): // a drawer nobody will ever get back
            wood(poly([(13, 9), (w - 11, 9), (w - 2, 34), (5, 34)]), d.trim.shade, grain: 0, shade: 0)
            cloth(blob([(14, 18), (25, 11), (w / 2, 13), (w - 24, 11), (w - 12, 18), (w - 6, 31), (w / 2, 38), (9, 31)], tension: 0.6), fab, scale: 0.9); line([(18, 25), (w / 2, 29), (w - 16, 25)], 0.6, fab.base.deep)
            wood(box(3, 32, w - 3, 13, 2.5), d.trim, grain: 1); for x in [20, w - 17] as [CGFloat] { shape(oval(x, 38.5, 3.4, 3.4), Hue.brass, shade: 0.12, line: 0.8) }
        case ("catbed", 2): // a cave with ears
            for s in [-1, 1] as [CGFloat] { cloth(blob([(w / 2 + s * 32, 12), (w / 2 + s * 29, -7), (w / 2 + s * 12, -2)], tension: 0.3), fab, scale: 0.9); shape(blob([(w / 2 + s * 28, 6), (w / 2 + s * 26.5, -2), (w / 2 + s * 18, 0)], tension: 0.3), d.trim, shade: 0, line: 0.6) }
            let cave = blob([(1, 38), (4, 17), (18, 2), (w / 2, -4), (w - 18, 2), (w - 4, 17), (w - 1, 38), (w - 8, 45), (w / 2, 46), (8, 45)], tension: 0.5)
            cloth(cave, fab, scale: 1)
            let mouth = blob([(11, 39), (12, 22), (23, 10), (w / 2, 6), (w - 23, 10), (w - 12, 22), (w - 11, 39), (w / 2, 42)], tension: 0.5)
            shape(mouth, fab.base.deep, shade: 0) { cloth(oval(w / 2, 40, 29, 8), Fabric(name: "", base: d.trim, accent: fab.base, pattern: .plain), scale: 0.8, shade: 0.06) }
            outline(mouth, 2.2, d.trim); outline(mouth, 0.7)
        case ("catbed", 3): // a sofa of one's own, rather better than everybody else's
            moved(3, 0) {
                for x in [12, w - 12] as [CGFloat] { shape(oval(x, h - 2, 4.5, 4), Hue.brass, shade: 0.12) }
                let back = blob([(7, 30), (3, 11), (10, 0), (24, 2), (w / 2, -5), (w - 24, 2), (w - 10, 0), (w - 3, 11), (w - 7, 30)], tension: 0.55)
                shape(back, d.trim, shade: 0.04); let inner = blob([(12, 30), (9, 13), (14, 6), (26, 7), (w / 2, 1), (w - 26, 7), (w - 14, 6), (w - 9, 13), (w - 12, 30)], tension: 0.55)
                cloth(inner, fab, scale: 0.9, shade: 0.06, line: 0.7); for (x, y) in [(24, 15), (54, 15), (39, 11)] as [(CGFloat, CGFloat)] { dot(x, y, 1.6, fab.base.deep) }
                cloth(box(8, 33, w - 16, 11, 4), fab, scale: 0.9); cloth(blob([(10, 28), (20, 23), (w - 20, 23), (w - 10, 28), (w - 11, 36), (w / 2, 38), (11, 36)], tension: 0.6), fab, scale: 0.9)
                sides { m in cloth(blob([(m(-2), 24), (m(1), 16), (m(8), 14), (m(14), 19), (m(13), 28), (m(13), 44), (m(2), 44), (m(2), 31)], tension: 0.5), fab, scale: 0.9); shape(oval(m(6), 22, 4.6, 4.6), d.trim, shade: 0, line: 0.7); dot(m(6), 22, 1.4, d.trim.deep) }
                shape(oval(w / 2, -3, 5.5, 5), Hue.brass, shade: 0.12, line: 0.8); paint(oval(w / 2, -1.6, 2, 1.6), Hue.ink); for x in [-2.6, 0, 2.6] as [CGFloat] { dot(w / 2 + x, x == 0 ? -5.6 : -4.6, 0.9) }
            }
        case ("catbed", _):
            shape(oval(w / 2, h - 17, w / 2 - 3, 16), Hue.sand) { for k in 0..<12 { line([(CGFloat(k) * 8, h - 4), (CGFloat(k) * 8 + 5, h - 34)], 0.6, Hue.bark) } }
            cloth(oval(w / 2, h - 23, w / 2 - 10, 11), fab, scale: 0.9); cloth(blob([(6, h - 20), (w / 2, h - 10), (w - 6, h - 20), (w - 10, h - 8), (w / 2, h - 2), (10, h - 8)]), fab, scale: 0.9, shade: 0.06)
        case ("teacorner", 1): // a trolley: the tea corner is wherever the tea is
            moved(-3, 0) {
                for x in [15, w - 23] as [CGFloat] { tube([(x, 50), (x, h - 14)], 4.6, wd.shade) }
                tube([(w - 16, 49), (w - 9, 45), (w - 8, 33)], 4.6, wd); shape(oval(w - 8, 31, 3.8, 4.6), Hue.brass, shade: 0.1, line: 0.8)
                for i in 0..<3 { shape(oval(27, 69 - CGFloat(i) * 3.6, 11, 3.4), [Hue.cream, fab.base, Hue.cream][i], shade: 0, line: 0.7) }; cloth(box(42, 64, 20, 8, 2), fab, scale: 0.6, shade: 0.08, line: 0.8); line([(43, 68), (61, 68)], 0.5)
                wood(box(6, 71, w - 20, 7, 3), wd, grain: 0)
                for x in [17, w - 25] as [CGFloat] { shape(oval(x, h - 11, 10, 10), wd, shade: 0.1); shape(oval(x, h - 11, 6.6, 6.6), d.trim, shade: 0, line: 0.6); for k in 0..<3 { let a = CGFloat(k) * .pi / 3 + 0.3; line([(x - cos(a) * 6.4, h - 11 - sin(a) * 6.4), (x + cos(a) * 6.4, h - 11 + sin(a) * 6.4)], 0.7, wd.deep) }; shape(oval(x, h - 11, 2.2, 2.2), Hue.brass, shade: 0, line: 0.6) }
                wood(poly([(8, 37), (w - 15, 37), (w - 8, 49), (1, 49)]), wd.light, grain: 1, shade: 0); cloth(scallops(16, w - 24, 45, 55, 5, 5), fab, scale: 0.8, shade: 0.06); wood(box(0, 46, w - 7, 6, 2.5), wd, grain: 0)
                moved(7, -14, scale: 0.64) { clayItem(7) }
            }
            prop(0) { moved(52, 14, scale: 0.28) { bakeItem(7) } }
        case ("teacorner", 2): // a picnic that never has to look at the sky
            wicker(blob([(8, 50), (w - 8, 50), (w - 13, h - 7), (13, h - 7)], tension: 0.15), wd)
            for x in [22, w - 28] as [CGFloat] { shape(box(x, 50, 6, 25, 1), Hue.bark, shade: 0.1, line: 0.7); shape(box(x - 1.5, 65, 9, 6, 1.5), Hue.brass, shade: 0.1, line: 0.7) }
            tube([(w / 2 - 9, 65), (w / 2 - 7, 71), (w / 2 + 7, 71), (w / 2 + 9, 65)], 3, Hue.bark, line: 0.7)
            wood(poly([(9, 37), (w - 11, 37), (w - 5, 48), (3, 48)]), wd.light, grain: 1, shade: 0); wood(box(2, 46, w - 6, 7, 3), wd, grain: 0)
            cloth(blob([(20, 38), (w - 20, 38), (w - 12, 49), (w - 26, 53), (w / 2, 64), (26, 53), (12, 49)], tension: 0.2), fab, scale: 0.9, shade: 0.06)
            for x in [16, w - 22] as [CGFloat] {
                cloth(blob([(x - 18, h - 9), (x - 11, h - 17), (x, h - 18), (x + 11, h - 17), (x + 18, h - 9), (x + 11, h - 1), (x, h), (x - 11, h - 1)], tension: 0.75), fab, scale: 0.8)
                for s in [-1, 1] as [CGFloat] { line([(x + s * 3, h - 11), (x + s * 9, h - 13.5)], 0.5, fab.base.deep); line([(x + s * 3, h - 10), (x + s * 8, h - 6)], 0.5, fab.base.deep) }; shape(oval(x, h - 10.5, 2.6, 2), d.trim, shade: 0, line: 0.6)
            }
            moved(10, -14, scale: 0.64) { clayItem(7) }; prop(0) { moved(52, 14, scale: 0.28) { bakeItem(7) } }
        case ("teacorner", 3): // three storeys of cake
            for s in [-1, 1] as [CGFloat] { tube([(w / 2, 76), (w / 2 + s * 14, 80), (w / 2 + s * 24, h - 4)], 6, wd.shade) }
            wood(blob([(w / 2 - 5, 50), (w / 2 + 5, 50), (w / 2 + 8, 66), (w / 2 + 4, 71), (w / 2 + 8, 80), (w / 2, 87), (w / 2 - 8, 80), (w / 2 - 4, 71), (w / 2 - 8, 66)], tension: 0.5), wd, grain: 0)
            cloth(blob([(7, 46), (w - 9, 46), (w - 11, 60), (w - 20, 57), (w / 2 + 13, 69), (w / 2 - 1, 63), (w / 2 - 15, 69), (18, 57), (9, 60)], tension: 0.5), fab, scale: 0.9); shape(oval(w / 2 - 1, 46, w / 2 - 6, 8.5), d.trim, shade: 0.04)
            line([(21, 44), (21, -4)], 1.8, Hue.brass.shade); outline(oval(21, -6, 2.4, 2.4), 1, Hue.brass.shade)
            for (y, r, n) in [(10, 9, 1), (26, 13, 2), (43, 17, 3)] as [(CGFloat, CGFloat, Int)] {
                shape(oval(21, y, r, r * 0.27), Hue.white, shade: 0, line: 0.8)
                switch n {
                case 1: shape(blob([(16, y - 1), (26, y - 1), (24.5, y - 6), (17.5, y - 6)], tension: 0.3), fab.base, shade: 0.1, line: 0.7); shape(blob([(14.5, y - 5), (17, y - 9.5), (21, y - 12), (25, y - 9.5), (27.5, y - 5), (21, y - 3.4)], tension: 0.7), Hue.white, shade: 0.06, line: 0.7)
                case 2: for x in [13, 21, 29] as [CGFloat] { shape(blob([(x - 4.4, y - 5.5), (x + 4.4, y - 5.5), (x + 3, y - 0.5), (x - 3, y - 0.5)], tension: 0.2), 0xDDA064, shade: 0.1, line: 0.7); shape(oval(x, y - 6.6, 3.2, 2.8), 0xD0566A, shade: 0.15, line: 0.6) }
                default: for (i, x) in ([8.5, 16.8, 25.2, 33.5] as [CGFloat]).enumerated() { let t = i.isMultiple(of: 2) ? Hue.rose : fab.base; shape(box(x - 4, y - 4.6, 8, 3.8, 1.6), t, shade: 0, line: 0.6); shape(box(x - 4, y - 8.6, 8, 3.8, 1.6), t, shade: 0, line: 0.6) }
                }
            }
            teapot(45, 50, 0.36); prop(0) { moved(53, 18, scale: 0.28) { bakeItem(7) } }
        case ("teacorner", _):
            wood(box(w / 2 - 4, 54, 8, h - 60, 1), wd.shade, grain: 0); wood(blob([(w / 2 - 22, h - 2), (w / 2, h - 13), (w / 2 + 22, h - 2)]), wd.shade, grain: 0); cloth(blob([(6, 46), (w / 2, 42), (w - 6, 46), (w - 12, 66), (w / 2, 72), (12, 66)]), fab, scale: 0.9); shape(oval(w / 2, 46, w / 2 - 6, 8), Hue.cream, shade: 0.04)
            moved(10, -14, scale: 0.64) { clayItem(7) }; prop(0) { moved(52, 14, scale: 0.28) { bakeItem(7) } }
        case ("ktable", 1): // a bench on either side: room for four, or for seven who like each other
            for x in [36, w - 42] as [CGFloat] { wood(box(x, 6, 6, 70, 2), wd.shade, grain: 0) }
            wood(blob([(30, 24), (30, 8), (48, 3), (w / 2, 6), (w - 48, 3), (w - 30, 8), (w - 30, 24), (w / 2, 22)], tension: 0.4), wd, grain: 0); line([(58, 13), (w / 2, 10), (w - 58, 13)], 0.9, cut); for x in [46, w - 46] as [CGFloat] { carvedHeart(x, 13.5, 0.9, cut) }
            for x in stride(from: CGFloat(48), to: w - 44, by: 14) { wood(box(x, 23, 4, 22, 1), wd.shade, grain: 0) }
            for x in [40, w - 40] as [CGFloat] { wood(poly([(x - 5, 53), (x + 5, 53), (x + 4, h - 10), (x - 4, h - 10)]), wd.shade, grain: 0); wood(blob([(x - 13, h - 6), (x - 9, h - 13), (x + 9, h - 13), (x + 13, h - 6)], tension: 0.3), wd.shade, grain: 0) }; wood(box(38, 66, w - 76, 6, 2), wd.shade, grain: 0)
            for x in [26, w - 34] as [CGFloat] { wood(poly([(x, 85), (x + 8, 85), (x + 10, h - 1), (x + 2, h - 1)].map { x < 100 ? $0 : ($0.0 - 2, $0.1) }), wd.shade, grain: 0) }; wood(box(4, 77, w - 8, 9, 4), wd, grain: 1)
            wood(box(4, 42, w - 8, 12, 4), wd, grain: 2)
            for x in [58, w - 82] as [CGFloat] {
                for k in 0..<7 { line([(x + 1.6 + CGFloat(k) * 3.5, 66), (x + 1.6 + CGFloat(k) * 3.5, 73)], 1, d.trim.shade) }
                let towel = box(x, 40, 24, 28, 1)
                cloth(towel, fab, scale: 0.8, shade: 0.05); clipped(towel) { paint(box(x, 54, 24, 11, 0), d.trim); for y in [55, 63.5] as [CGFloat] { line([(x, y), (x + 24, y)], 1.1, d.paint) }; for k in 0..<3 { let q = x + 4 + CGFloat(k) * 8; paint(poly([(q, 56.4), (q + 3.2, 59.3), (q, 62.2), (q - 3.2, 59.3)]), d.paint) } }; line([(x, 54), (x + 24, 54)], 0.5); outline(towel)
            }
            cup(36, 42, 0.36, Hue.cream, d.paint); cup(w - 36, 42, 0.36, Hue.cream, d.paint)
            prop(0) { moved(w / 2 - 24, 4, scale: 0.46) { bakeItem(6) } }; prop(1) { moved(w / 2 + 22, 10, scale: 0.34) { bloomItem(3) } }
        case ("ktable", 2): // a baker's counter, with four stools for whoever wants to lick the spoon
            wood(box(44, 50, w - 88, h - 58, 3), d.paint, grain: 0); shape(box(50, h - 12, w - 100, 9, 1), d.paint.deep, shade: 0)
            for x in [50, w - 84] as [CGFloat] { for y in [59, 77] as [CGFloat] { shape(box(x, y, 34, 14, 3), d.paint.light, shade: 0.08, line: 0.8) }; shape(blob([(x + 12, 64), (x + 22, 64), (x + 21, 68.5), (x + 13, 68.5)], tension: 0.5), Hue.brass, shade: 0, line: 0.6) }
            sides { m in wood(blob([(m(45), 53), (m(45), 74), (m(37), 66), (m(28), 54)], tension: 0.4), d.paint.shade, grain: 0) }
            wood(box(10, 42, w - 20, 13, 3), wd, grain: 2); for x in stride(from: CGFloat(42), to: w - 20, by: 31) { line([(x, 43), (x + 0.6, 54)], 0.5, cut) }
            cloth(scallops(w / 2 - 13, w / 2 + 13, 41, 73, 3, 4), fab, scale: 0.8, shade: 0.08); line([(w / 2 - 12, 68), (w / 2 + 12, 68)], 1.4, d.trim)
            for x in [20, 68, w - 68, w - 20] as [CGFloat] {
                for (a, b) in [(-8, -11), (8, 11)] as [(CGFloat, CGFloat)] { tube([(x + a, 82), (x + b, h - 4)], 4.4, wd, line: 0.9) }; tube([(x - 9, 93), (x + 9, 93)], 3.2, wd.shade, line: 0.8)
                wood(box(x - 14, 78, 28, 6, 2.5), wd, grain: 0); cloth(blob([(x - 13, 78), (x - 8, 73), (x + 8, 73), (x + 13, 78), (x + 8, 80), (x - 8, 80)], tension: 0.5), fab, scale: 0.7)
            }
            cup(42, 43, 0.36, Hue.cream, d.paint); cup(w - 44, 43, 0.36, Hue.cream, d.paint)
            prop(0) { moved(w / 2 - 24, 4, scale: 0.46) { bakeItem(6) } }; prop(1) { moved(w / 2 + 22, 10, scale: 0.34) { bloomItem(3) } }
        case ("ktable", 3): // a round one, so nobody has to sit at the end
            for x in [66, w - 66] as [CGFloat] {
                for a in [-11, 11] as [CGFloat] { wood(box(x + a - 2.5, 14, 5, 56, 2), d.paint.shade, grain: 0) }; for a in [-4, 4] as [CGFloat] { wood(box(x + a - 1.5, 14, 3, 30, 1), d.paint, grain: 0) }
                wood(blob([(x - 16, 18), (x - 13, 7), (x, 2), (x + 13, 7), (x + 16, 18), (x, 13)], tension: 0.5), d.paint, grain: 0)
            }
            for (x, s) in [(20, 1), (w - 20, -1)] as [(CGFloat, CGFloat)] {
                for y in [36, 48, 60] as [CGFloat] { wood(poly([(x - s * 17, y + 3), (x - s * 5, y - 1), (x - s * 4, y + 5), (x - s * 16, y + 9)]), d.paint.light, grain: 0) }
                tube([(x - s * 1, 78), (x - s * 3, 50), (x - s * 6, 28)], 4.4, d.paint.shade); tube([(x - s * 14, 80), (x - s * 16, 54), (x - s * 19, 30)], 5, d.paint)
                for a in [-12, -2, 11] as [CGFloat] { wood(box(x + s * a - 2.5, 80, 5, h - (a == -2 ? 88 : 82), 1), d.paint.shade, grain: 0) }
                wood(box(x - 15, 78, 30, 6, 2.5), d.paint, grain: 0); cloth(box(x - 13, 73, 26, 6.5, 3), fab, scale: 0.7)
            }
            wood(blob([(w / 2 - 9, 50), (w / 2 + 9, 50), (w / 2 + 14, 66), (w / 2 + 7, 76), (w / 2 + 13, 88), (w / 2 - 13, 88), (w / 2 - 7, 76), (w / 2 - 14, 66)], tension: 0.5), wd.shade, grain: 0); wood(blob([(w / 2 - 44, h - 2), (w / 2 - 30, h - 13), (w / 2, h - 19), (w / 2 + 30, h - 13), (w / 2 + 44, h - 2), (w / 2, h - 8)], tension: 0.5), wd.shade, grain: 0)
            shape(oval(w / 2, 47, 76, 11), wd, shade: 0.1); shape(oval(w / 2, 43, 76, 10.5), wd.light, shade: 0, line: 0.9)
            let cloths = path { p in
                p.move(to: CGPoint(x: 42, y: 43)); p.addQuadCurve(to: CGPoint(x: w - 42, y: 43), control: CGPoint(x: w / 2, y: 30))
                for k in 0..<8 { let a = CGFloat(k), x1 = w - 42 - (a + 1) * 15.25, y: (CGFloat) -> CGFloat = { 56 + sin($0 / 8 * .pi) * 8 }; if k == 0 { p.addLine(to: CGPoint(x: w - 42, y: 56)) }; p.addQuadCurve(to: CGPoint(x: x1, y: y(a + 1)), control: CGPoint(x: x1 + 7.6, y: max(y(a), y(a + 1)) + 10)) }
                p.closeSubpath()
            }
            cloth(cloths, fab, scale: 1, shade: 0.06); outline(blob([(48, 46), (w / 2, 54), (w - 48, 46)], closed: false), 0.5, fab.base.deep)
            cup(50, 44, 0.36, Hue.cream, d.paint); cup(w - 34, 44, 0.36, Hue.cream, d.paint); prop(0) { moved(w / 2 - 24, 4, scale: 0.46) { bakeItem(6) } }; prop(1) { moved(w / 2 + 22, 8, scale: 0.34) { bloomItem(3) } }
        case ("ktable", _):
            for (x, f) in [(30, false), (66, false), (w - 66, true), (w - 30, true)] as [(CGFloat, Bool)] { moved(x, h - 34, scale: 1, flip: f) { wood(box(-12, -46, 5, 44, 2), wd.shade, grain: 0); wood(box(6, -46, 5, 44, 2), wd.shade, grain: 0); for y in [-42, -32] as [CGFloat] { wood(box(-9, y, 17, 5, 2), wd, grain: 0) } } }
            legs([24, w - 32], 54, 8)
            wood(box(8, 42, w - 16, 13, 4), wd, grain: 2); cloth(blob([(50, 40), (w - 50, 40), (w - 52, 60), (w / 2 + 24, 66), (w / 2, 60), (w / 2 - 24, 66), (52, 60)], tension: 0.3), fab, scale: 1)
            prop(0) { moved(w / 2 - 24, 4, scale: 0.46) { bakeItem(6) } }; cup(44, 42, 0.36, Hue.cream, d.paint); cup(w - 46, 42, 0.36, Hue.cream, d.paint); prop(1) { moved(w / 2 + 22, 8, scale: 0.34) { bloomItem(3) } }
            for x in [40, w - 58] as [CGFloat] { wood(box(x, h - 26, 22, 6, 2), wd, grain: 0); for d in [2, 15] as [CGFloat] { wood(box(x + d, h - 20, 4, 18, 1), wd.shade, grain: 0) } }
        default: break
        }
    }

    // MARK: The three herbs, with their feet at (x, y)

    func basil(_ x: CGFloat, _ y: CGFloat) {
        shape(blob([(x - 12, y + 2), (x - 18, y - 6), (x - 14, y - 16), (x - 5, y - 18), (x, y - 24), (x + 6, y - 18), (x + 14, y - 16), (x + 18, y - 6), (x + 12, y + 2)], tension: 0.8), Hue.moss, shade: 0.12)
        for (a, b, size) in [(0, -16, 10), (-9, -7, 11), (9, -8, 11), (0, -2, 11)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(x + a, y + b, -28, size); leafAt(x + a, y + b, 208, size) }
    }

    func thyme(_ x: CGFloat, _ y: CGFloat) {
        for k in -4...4 {
            let q = CGFloat(k), tip = (x + q * 4.2, y - 25 + abs(q) * 2.4)
            line([(x + q * 1.8, y), (x + q * 2.8, y - 12), tip], 0.8, Hue.forest)
            for t in [0.35, 0.6, 0.85] as [CGFloat] { for s in [-1.6, 1.6] as [CGFloat] { dot(x + q * (1.8 + t * 2.4) + s, y + (tip.1 - y) * t, 1.8, s < 0 ? Hue.leaf : Hue.sage) } }
            shape(oval(tip.0, tip.1, 2.6, 2.4), Hue.lilac, shade: 0, line: 0.5)
        }
    }

    /// Nobody knows its name yet.
    func thatOne(_ x: CGFloat, _ y: CGFloat, _ high: CGFloat) {
        tube([(x, y), (x - 2, y - high * 0.5), (x - 1, y - high)] + (1...9).map { i in let t = CGFloat(i) * 0.72, r = 8.6 - CGFloat(i) * 0.7; return (x + 7.6 - cos(t) * r, y - high - sin(t) * r) }, 3.8, Hue.leaf, line: 0.8)
        leafAt(x - 1, y - high * 0.42, 205, 15, Hue.sage); leafAt(x - 1, y - high * 0.3, -22, 14)
    }

    /// A name plate. Dots instead of a question mark, because she can turn furniture around.
    func plate(_ x: CGFloat, _ y: CGFloat, _ known: Bool) {
        shape(box(x - 6, y - 5.5, 12, 11, 2), Hue.white, shade: 0.06, line: 0.8)
        if known { line([(x - 3.6, y - 1.6), (x + 3.6, y - 1.6)], 0.5); line([(x - 3.6, y + 1.8), (x + 1, y + 1.8)], 0.5) } else { for k in [-3, 0, 3] as [CGFloat] { dot(x + k, y + 0.4, 0.9) } }
    }
}
