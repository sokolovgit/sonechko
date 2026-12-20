import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsOne: [String: Int] = ["rug": 4, "curtains": 4, "shelf": 4, "pictures": 4, "stove": 3, "jar": 4, "bed": 4, "armchair": 4, "table": 4]
}

extension Tone {
    var isDark: Bool { r + g + b < 1.25 }
    /// For lines carved into this colour: deeper, or lighter where it's nearly black.
    var carved: Tone { isDark ? light : deep }
    /// This colour as a thread on another one. It changes a little where the two would be the same.
    func thread(on cloth: Tone) -> Tone { abs(r - cloth.r) + abs(g - cloth.g) + abs(b - cloth.b) < 0.4 ? carved : self }
}

extension Pen {
    /// The furniture of the one room. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureOne(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, cut = wd.carved
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        /// Draws the left side and then the right one; `m` mirrors the numbers the second time.
        func sides(_ draw: ((CGFloat) -> CGFloat) -> Void) { draw { $0 }; draw { w - $0 } }
        switch (id, finish.shape) {
        case ("rug", 1): // flat-woven, narrower at the back like the floor it lies on
            func at(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) { (w / 2 + (u - 0.5) * (182 + v * 32), 7 + v * 60) }
            func mat(_ a: CGFloat, _ b: CGFloat) -> CGPath { blob([at(a, b), at(0.5, b - 0.012), at(1 - a, b), at(1 - a, 1 - b), at(0.5, 1.012 - b), at(a, 1 - b)], tension: 0.1) }
            for k in 0..<9 { for (u, s) in [(0, -1), (1, 1)] as [(CGFloat, CGFloat)] { let p = at(u, 0.07 + CGFloat(k) * 0.105); tube([(p.0 - s * 2, p.1), (p.0 + s * 9, p.1 + (k.isMultiple(of: 2) ? 1.5 : 0))], 3.4, d.trim, line: 0.5) } }
            shape(mat(0, 0), d.paint, shade: 0.04)
            for v in [0.095, 0.905] as [CGFloat] { line((0...30).map { at(0.02 + CGFloat($0) * 0.032, v + ($0.isMultiple(of: 2) ? 0.04 : -0.04)) }, 1.3, d.trim.thread(on: d.paint), smooth: false) }
            cloth(mat(0.055, 0.19), fab, scale: 1.3, shade: 0.03, line: 0.8)
            /// A diamond in steps, as a loom makes them.
            func diamond(_ u: CGFloat, _ n: Int, _ a: CGFloat, _ b: CGFloat) -> CGPath {
                let c = at(u, 0.5)
                var pts: [(CGFloat, CGFloat)] = []
                for (sx, sy) in [(1, -1), (1, 1), (-1, 1), (-1, -1)] as [(CGFloat, CGFloat)] {
                    let quarter = (0..<n).flatMap { k -> [(CGFloat, CGFloat)] in let x = CGFloat(k) + 1, y = CGFloat(n - k); return [(c.0 + sx * x * a, c.1 + sy * y * b), (c.0 + sx * x * a, c.1 + sy * (y - 1) * b)] }
                    pts += sx * sy < 0 ? quarter : quarter.reversed()
                }
                return poly(pts)
            }
            for (u, n) in [(0.5, 4), (0.24, 3), (0.76, 3)] as [(CGFloat, Int)] { shape(diamond(u, n, 7, 4), d.paint, shade: 0, line: 0.7); shape(diamond(u, n - 1, 6, 3.4), d.trim, shade: 0, line: 0.4); shape(diamond(u, n - 2, 5, 2.8), fab.base, shade: 0, line: 0.4) }
        case ("rug", 2): // half a sun, in no hurry to get up
            func at(_ a: CGFloat, _ k: CGFloat) -> (CGFloat, CGFloat) { (w / 2 - cos(a) * 114 * k, 66 - sin(a) * 63 * k) }
            func half(_ k: CGFloat) -> CGPath { poly((0...48).map { at(CGFloat($0) * .pi / 48, k) }) }
            for k in 0..<44 { let x = 5 + CGFloat(k) * 5.1; line([(x, 71), (x + (k.isMultiple(of: 2) ? 1 : -1), 78)], 1, d.paint.shade) }
            shape(half(1), d.paint, shade: 0); cloth(half(0.89), fab, scale: 1.2, shade: 0, line: 0.8)
            for k in 0..<9 { let a = (CGFloat(k) + 0.5) * .pi / 9, tip: CGFloat = k.isMultiple(of: 2) ? 0.82 : 0.7; shape(blob([at(a - 0.14, 0.4), at(a - 0.1, (0.46 + tip) / 2), at(a, tip), at(a + 0.1, (0.46 + tip) / 2), at(a + 0.14, 0.4)], tension: 0.6), k.isMultiple(of: 2) ? d.trim : d.paint, shade: 0, line: 0.8) }
            shape(half(0.48), d.trim, shade: 0.05); shape(box(0, 62, w, 11, 5), d.paint, shade: 0.12)
            line((0...26).map { (9 + CGFloat($0) * 8.15, $0.isMultiple(of: 2) ? 69 : 65.5) }, 1.1, d.trim.thread(on: d.paint))
            let face = d.trim.isDark ? d.trim.light : Hue.ink
            for s in [-1, 1] as [CGFloat] { line([(w / 2 + s * 11, 47), (w / 2 + s * 17, 50), (w / 2 + s * 23, 47)], 1, face); paint(oval(w / 2 + s * 28, 54, 5, 2.4), Hue.terracotta.alpha(0.45)) }; line([(w / 2 - 5, 53), (w / 2, 55.6), (w / 2 + 5, 53)], 1, face)
        case ("rug", 3): // a flower as big as the floor
            func ring(_ n: Int, _ r: CGFloat, _ notch: CGFloat, _ turn: CGFloat) -> CGPath {
                path { p in
                    func at(_ a: CGFloat, _ r: CGFloat) -> CGPoint { CGPoint(x: w / 2 + cos(a) * r, y: h / 2 + sin(a) * r * 0.32) }
                    let step = 2 * .pi / CGFloat(n)
                    p.move(to: at(turn, notch))
                    for k in 0..<n { let a = turn + CGFloat(k) * step; p.addCurve(to: at(a + step, notch), control1: at(a - step * 0.06, r * 1.15), control2: at(a + step * 1.06, r * 1.15)) }
                    p.closeSubpath()
                }
            }
            shape(ring(12, 112, 88, 0.1), d.paint, shade: 0.05)
            for k in 0..<12 { let a = 0.1 + CGFloat(k) * .pi / 6; line([(w / 2 + cos(a) * 87, h / 2 + sin(a) * 28), (w / 2 + cos(a) * 60, h / 2 + sin(a) * 19)], 0.7, d.paint.deep) }
            shape(ring(12, 76, 60, 0.36), d.trim, shade: 0.04, line: 0.8)
            cloth(oval(w / 2, h / 2, 44, 14.5), fab, scale: 1, shade: 0.06, line: 0.9)
        case ("rug", _):
            let a = d.paint
            for k in 0..<40 { let t = CGFloat(k) / 40 * 2 * .pi; line([(w / 2 + cos(t) * w * 0.46, h / 2 + sin(t) * h * 0.42), (w / 2 + cos(t) * w * 0.495, h / 2 + sin(t) * h * 0.48)], 0.8, a.deep) }
            shape(oval(w / 2, h / 2, w * 0.46, h * 0.43), a, shade: 0.05)
            for (r, t) in [(0.37, Hue.cream), (0.29, fab.base), (0.2, Hue.cream), (0.12, a)] as [(CGFloat, Tone)] { shape(oval(w / 2, h / 2, w * r, h * r * 0.95), t, shade: 0, line: 0.5) }
        case ("curtains", 1): // café curtains: the top of the window keeps its sky
            tube([(2, 9), (w - 2, 9)], 4, Hue.brass, line: 0.7); for x in [1, w - 1] as [CGFloat] { shape(oval(x, 9, 5, 5), Hue.brass) }
            cloth(scallops(10, w - 10, 4, 24, 8, 7), fab, scale: 1.1, shade: 0.06)
            for k in 0..<15 { let x = 16 + CGFloat(k) * 10.4; line([(x, 7), (x + 0.6, k.isMultiple(of: 2) ? 17 : 13)], 0.5, fab.base.deep) }
            tube([(12, 72), (w - 12, 72)], 4, Hue.brass, line: 0.7); for x in [11, w - 11] as [CGFloat] { shape(oval(x, 72, 4.5, 4.5), Hue.brass) }
            sides { m in
                for k in 0..<5 { cloth(box(m(23 + CGFloat(k) * 14) - 3.5, 68, 7, 13, 2), fab, scale: 0.8, shade: 0, line: 0.7) }
                let c = path { p in
                    p.move(to: CGPoint(x: m(18), y: 79)); p.addLine(to: CGPoint(x: m(86), y: 79))
                    p.addQuadCurve(to: CGPoint(x: m(85), y: 126), control: CGPoint(x: m(89), y: 103))
                    for k in 0..<4 { let x = 85 - CGFloat(k) * 18; p.addQuadCurve(to: CGPoint(x: m(x - 18), y: 126), control: CGPoint(x: m(x - 9), y: 137)) }
                    p.addQuadCurve(to: CGPoint(x: m(18), y: 79), control: CGPoint(x: m(15), y: 103))
                }
                cloth(c, fab, scale: 1.2, shade: 0.08)
                clipped(c) { paint(box(0, 114, w, 6, 0), d.paint); for y in [114, 120] as [CGFloat] { line([(0, y), (w, y)], 0.5) } }
                for (x, y) in [(30, 104), (44, 96), (58, 107), (72, 98)] as [(CGFloat, CGFloat)] { line([(m(x), 82), (m(x - 1), y)], 0.6, fab.base.deep) }
            }
        case ("curtains", 2): // long and straight, on big rings
            tube([(-2, 9), (w + 2, 9)], 5, d.paint); for x in [-3, w + 3] as [CGFloat] { shape(oval(x, 9, 6, 6), d.paint) }
            sides { m in
                let c = blob([(m(4), 20), (m(14), 22), (m(24), 20), (m(34), 22), (m(43), 20), (m(44), 80), (m(47), 144), (m(36), 149), (m(25), 144), (m(13), 149), (m(1), 144), (m(3), 80)], tension: 0.4)
                for y in stride(from: CGFloat(30), to: 140, by: 13) { shape(oval(m(47 + (y - 30) * 0.025), y, 3.6, 3.6), d.paint, shade: 0.1, line: 0.6) }
                cloth(c, fab, scale: 1.2)
                clipped(c) { paint(box(m(24) - 30, 118, 60, 40, 0), d.trim); line([(m(-4), 118), (m(54), 118)], 0.7) }
                shadow(c, fab.base, 0.14); outline(c)
                for (x, e) in [(13, 144), (24, 138), (35, 144)] as [(CGFloat, CGFloat)] { line([(m(x), 26), (m(x + 0.8), 80), (m(x), e)], 0.6, fab.base.deep) }
                for x in [5, 14.5, 24, 33.5, 42] as [CGFloat] { outline(oval(m(x), 13, 4, 7), 1.5, Hue.brass.shade); outline(oval(m(x), 13, 5.2, 8.2), 0.35) }
            }
        case ("curtains", 3): // a long embroidered towel over the rod, the way village windows are dressed for a holiday, with thin white curtains behind
            sides { m in
                let net = path { p in
                    p.move(to: CGPoint(x: m(12), y: 10)); p.addLine(to: CGPoint(x: m(88), y: 10))
                    p.addCurve(to: CGPoint(x: m(46), y: 100), control1: CGPoint(x: m(84), y: 50), control2: CGPoint(x: m(47), y: 72)); p.addCurve(to: CGPoint(x: m(62), y: 139), control1: CGPoint(x: m(45), y: 118), control2: CGPoint(x: m(56), y: 126))
                    for k in 0..<6 { let x = 62 - CGFloat(k) * 8.4; p.addQuadCurve(to: CGPoint(x: m(x - 8.4), y: 139), control: CGPoint(x: m(x - 4.2), y: 146)) }
                    p.closeSubpath()
                }
                shape(net, Hue.white.alpha(0.72), shade: 0.04, line: 0.7) {
                    for (a, b) in [(34, 60), (50, 52), (66, 44)] as [(CGFloat, CGFloat)] { line([(m(a), 14), (m(a * 0.8 + 6), b), (m(30), 97)], 0.45, Hue.slate.alpha(0.7)) }
                    for (a, b) in [(40, 44), (45, 54)] as [(CGFloat, CGFloat)] { line([(m(a), 104), (m(b), 130)], 0.45, Hue.slate.alpha(0.7)) }
                    line([(m(8), 133), (m(64), 133)], 0.5, Hue.slate); for k in 0..<6 { dot(m(57.8 - CGFloat(k) * 8.4), 138, 1.3, Hue.slate.alpha(0.7)) }
                }
            }
            tube([(0, 8), (w, 8)], 5, Hue.bark); for x in [-1, w + 1] as [CGFloat] { shape(oval(x, 8, 6, 6), Hue.brass) }
            let swag = blob([(20, 2), (w / 2, 4), (w - 20, 2), (w - 16, 16), (w * 0.72, 38), (w / 2, 47), (w * 0.28, 38), (16, 16)], tension: 0.5)
            cloth(swag, fab, scale: 1.2, shade: 0.1)
            for (a, b) in [(14, 30), (12, 20)] as [(CGFloat, CGFloat)] { line([(22, a - 4), (w * 0.3, b), (w / 2, b + 6), (w * 0.7, b), (w - 22, a - 4)], 0.55, fab.base.deep) }
            sides { m in
                let mid = m(18), thread = d.paint.thread(on: d.trim)
                for k in 0..<8 { line([(m(3 + CGFloat(k) * 4.4), 130), (m(2 + CGFloat(k) * 4.6), 141)], 1.1, d.trim.shade) }
                let t = blob([(m(4), 3), (m(34), 3), (m(34), 60), (m(37), 131), (m(0), 131), (m(3), 60)], tension: 0.1)
                cloth(t, fab, scale: 1.2, shade: 0.06)
                clipped(t) {
                    paint(box(mid - 24, 78, 48, 60, 0), d.trim)
                    for y in [80, 84, 122, 126] as [CGFloat] { line([(mid - 22, y), (mid + 22, y)], 1.4, thread) }
                    for k in -2...2 { let x = mid + CGFloat(k) * 8; paint(poly([(x, 87), (x + 4, 91), (x - 4, 91)]), thread); paint(poly([(x, 119), (x + 4, 115), (x - 4, 115)]), thread) }
                    paint(poly((0..<16).map { k in let a = CGFloat(k) * .pi / 8, r: CGFloat = k.isMultiple(of: 2) ? 10 : 4.6; return (mid + cos(a) * r, 103 + sin(a) * r) }), thread); paint(poly([(mid, 99.6), (mid + 3.4, 103), (mid, 106.4), (mid - 3.4, 103)]), d.trim)
                    for e in [-15, 15] as [CGFloat] { paint(poly([(mid + e, 99), (mid + e + 3, 103), (mid + e, 107), (mid + e - 3, 103)]), thread) }
                }
                line([(mid - 15, 78), (mid + 15, 78)], 0.6); outline(t)
                line([(m(12), 14), (m(12), 68)], 0.5, fab.base.deep); line([(m(26), 14), (m(26), 58)], 0.5, fab.base.deep)
            }
        case ("curtains", _):
            line([(4, 14), (w - 4, 14)], 2.2, Hue.bark); dot(4, 14, 5, Hue.brass); dot(w - 4, 14, 5, Hue.brass)
            for s in [0, 1] as [CGFloat] {
                let m: (CGFloat) -> CGFloat = { s == 0 ? $0 : w - $0 }
                let c = blob([(m(12), 12), (m(60), 12), (m(52), 54), (m(32), 92), (m(44), 144), (m(10), 146)], tension: 0.45)
                cloth(c, fab, scale: 1.2); for x in [22, 34, 46] as [CGFloat] { line([(m(x), 18), (m(x * 0.8 + 4), 60), (m(22), 90)], 0.5, fab.base.deep) }
                tube([(m(14), 92), (m(26), 97), (m(40), 91)], 7, d.paint, line: 0.8)
            }
            cloth(blob([(10, 8)] + stride(from: CGFloat(10), through: w - 10, by: (w - 20) / 6).map { ($0, 8) } + stride(from: w - 10, through: 10, by: -(w - 20) / 12).enumerated().map { i, x in (x, i.isMultiple(of: 2) ? 26 : 36) }, tension: 0.5), fab, scale: 1.1, shade: 0.06)
        case ("shelf", 1): // two planks on ropes, from one good nail
            for x in [7, w - 9] as [CGFloat] { tube([(w / 2 - 1, 0), (x, 64)], 3, Hue.sand, line: 0.55); tube([(x, 62), (x, h + 6)], 3, Hue.sand, line: 0.55) }
            shape(oval(w / 2 - 1, 0, 5, 5), Hue.brass)
            wood(box(2, h + 1, w - 6, 7, 2), wd.shade, grain: 0); book(16, h - 6, 34, 7, d.paint); book(20, h - 12, 27, 6, d.paint.light); yarnBall(w - 30, h - 5, 6, d.paint)
            wood(box(0, h - 22, w - 2, 9, 3), wd, grain: 1); for x in [7, w - 9] as [CGFloat] { shape(oval(x, h - 23, 4, 3), Hue.sand, shade: 0, line: 0.6) }
            prop(0) { moved(4, h - 64, scale: 0.46) { teapot(50, 90, 1) } }
            prop(1) { cup(72, h - 22, 0.42, Hue.cream, d.paint) }
            prop(2) { moved(84, h - 46, scale: 0.25) { greenItem(3) } }
        case ("shelf", 2): // three crates that stopped being boxes
            func crate(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ back: Tone) {
                shape(box(x, y, a, b, 2), back.shade, shade: 0); for k in [0.36, 0.64] as [CGFloat] { line([(x + 4, y + b * k), (x + a - 4, y + b * k + 0.6)], 0.6, back.deep) }
                wash(box(x, y, a, b * 0.4, 0), Hue.walnut.alpha(0.3), Hue.walnut.alpha(0))
                for e in [x, x + a - 5] { wood(box(e, y, 5, b, 1.5), wd, grain: 0, shade: 0.06) }
                wood(box(x - 1, y - 1, a + 2, 6, 2), wd, grain: 0); wood(box(x - 1, y + b - 7, a + 2, 8, 2), wd, grain: 1)
                for (dx, dy) in [(2.5, 2), (a - 2.5, 2), (2.5, b - 3), (a - 2.5, b - 3)] as [(CGFloat, CGFloat)] { dot(x + dx, y + dy, 0.9) }
            }
            crate(58, h - 16, 42, 23.5, wd); for (i, t) in [d.paint, Hue.cream, d.paint.light].enumerated() { book(63.5 + CGFloat(i) * 8, h - 10 - CGFloat(i % 2) * 1.5, 8, 12 + CGFloat(i % 2) * 1.5, t) }; rotated(16, 94, h + 2) { book(86.5, h - 10, 7.5, 12, d.paint) }
            crate(1, 11, 51, 60, d.paint.light); crate(53, 24, 55, 47, d.paint)
            prop(0) { moved(6, h - 61, scale: 0.42) { teapot(50, 90, 1) } }
            prop(1) { cup(72, h - 22, 0.4, Hue.cream, d.paint) }
            prop(2) { shape(box(88, h - 44, 16, 22, 3), d.paint.light); shape(box(86, h - 49, 20, 7, 2), Hue.cream, shade: 0) }
        case ("shelf", 3): // carved, with a heart in its crown and three drawers for string, corks and buttons
            wood(blob([(14, h - 12), (6, 48), (5, 26), (14, 14), (30, 13), (42, 0), (w / 2, -6), (w - 42, 0), (w - 30, 13), (w - 14, 14), (w - 5, 26), (w - 6, 48), (w - 14, h - 12)], tension: 0.45), wd, grain: 0)
            let back = blob([(11, h - 20), (11, 29), (18, 20), (33, 19), (46, 6), (w / 2, 1), (w - 46, 6), (w - 33, 19), (w - 18, 20), (w - 11, 29), (w - 11, h - 20)], tension: 0.45)
            shape(back, d.paint, shade: 0.06, line: 0.7) { for x in stride(from: CGFloat(24), to: w - 12, by: 13) { line([(x, 16), (x, h)], 0.5, d.paint.deep) } }
            carvedHeart(w / 2, 11, 1, cut)
            sides { m in wood(blob([(m(2), h + 3), (m(1), 34), (m(5), 26), (m(11), 30), (m(13), 44), (m(8), 54), (m(13), h - 16), (m(10), h + 2)], tension: 0.5), wd.light, grain: 0) }
            wood(box(5, h - 15, w - 10, 20, 2), wd, grain: 0); for x in [14, 43, 72] as [CGFloat] { shape(box(x, h - 11, 26, 13, 2), wd.light, shade: 0.08, line: 0.8); dot(x + 13, h - 4.5, 2, Hue.brass) }
            wood(box(0, h - 22, w, 8, 3), wd.light, grain: 1)
            prop(0) { moved(4, h - 64, scale: 0.46) { teapot(50, 90, 1) } }
            prop(1) { cup(72, h - 22, 0.42, Hue.cream, d.paint) }
            prop(2) { shape(box(86, h - 46, 19, 24, 3), Hue.cream); shape(box(84, h - 51, 23, 7, 2), d.paint, shade: 0) }
        case ("shelf", _):
            for x in [18, 98] as [CGFloat] { tube([(x, h - 16), (x, h - 3)], 5, wd.shade, line: 0.7) }
            wood(box(4, h - 22, w - 8, 10, 2), wd, grain: 1)
            prop(0) { moved(4, h - 64, scale: 0.46) { teapot(50, 90, 1) } }
            prop(1) { cup(72, h - 22, 0.42, Hue.cream, d.paint) }
            prop(2) { shape(box(86, h - 46, 19, 24, 3), d.paint); shape(box(84, h - 51, 23, 7, 2), Hue.cream, shade: 0) }
        case ("pictures", 1): // pegged to strings, from a branch that came home in somebody's pocket
            line([(8, 18), (42, 0), (w - 8, 18)], 0.9, Hue.sand.deep, smooth: false); shape(oval(42, 0, 3.5, 3.5), Hue.brass, shade: 0, line: 0.7)
            for x in [22, 62] as [CGFloat] { line([(x, 20), (x + 0.6, 84)], 0.8, Hue.sand.deep) }
            tube([(60, 18), (70, 8)], 3, wd, line: 0.7); tube([(-2, 21), (24, 18), (54, 20), (w + 2, 16)], 5, wd, line: 0.9)
            func card(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ lean: CGFloat, _ inside: () -> Void) {
                rotated(lean, x, y) { shape(box(x - a / 2, y, a, b, 1), Hue.white, shade: 0.05); let p = box(x - a / 2 + 3, y + 3, a - 6, b - 9, 1); shape(p, Hue.cream, shade: 0, line: 0.5, inside: inside); wood(box(x - 2, y - 4, 4, 8, 1), wd, grain: 0) }
            }
            card(22, 29, 38, 32, -3) { wash(box(0, 26, 44, 34, 0), 0xBFDDE2, 0xF4DDB4); paint(blob([(0, 54), (14, 44), (26, 49), (44, 43), (44, 62), (0, 62)]), Hue.leaf); dot(33, 39, 3.4, Hue.sunshine) }
            card(62, 31, 34, 37, 3) { moved(44, 33, scale: 0.31) { cat(CatLook(coat: .grey, marks: 1), .sit, 0) } }
            card(22, 66, 30, 32, 2) { flower(22, 81.5, 8, d.paint) }
            card(62, 73, 30, 26, -2) { carvedHeart(62, 82, 1.3, Hue.terracotta) }
        case ("pictures", 2): // three ovals, each with a bow
            func oval(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ inside: () -> Void) {
                line([(x, y - b - 7), (x, y - b)], 0.8, d.paint.deep)
                wood(self.oval(x, y, a, b), wd, grain: 0); outline(self.oval(x, y, a - 2.6, b - 2.6), 0.4, cut); shape(self.oval(x, y, a - 5, b - 5), Hue.cream, shade: 0, line: 0.7, inside: inside)
                for s in [-1, 1] as [CGFloat] { shape(blob([(x, y - b - 5), (x + s * 9, y - b - 10), (x + s * 10, y - b - 1)], tension: 0.7), d.paint, shade: 0.1, line: 0.8); line([(x, y - b - 4), (x + s * 5, y - b + 3)], 1.3, d.paint.shade) }; shape(self.oval(x, y - b - 5, 2.6, 2.6), d.paint, shade: 0, line: 0.7)
            }
            oval(42, 32, 36, 23) { wash(box(0, 8, w, 50, 0), 0xBFDDE2, 0xF4DDB4); paint(blob([(0, 44), (26, 33), (46, 41), (w, 31), (w, 60), (0, 60)]), Hue.leaf); dot(56, 24, 5, Hue.sunshine) }
            oval(19, 80, 18, 18) { moved(2.4, 66, scale: 0.3) { cat(CatLook(coat: .grey, marks: 1), .sit, 0) } }
            oval(59, 80, 18, 18) { line([(59, 100), (59, 82)], 1.4, Hue.moss); leafAt(59, 92, -25, 8); flower(59, 79, 10, d.paint) }
        case ("pictures", 3): // one big painting: the hill, a flower and a cat, all at once
            wood(blob([(20, 12), (28, 2), (42, -6), (56, 2), (64, 12), (42, 18)], tension: 0.6), wd, grain: 0); shape(oval(42, 2.6, 4.6, 4.6), d.paint, shade: 0.1, line: 0.8)
            wood(blob([(0, 14), (8, 8), (42, 10), (w - 8, 8), (w, 14), (w - 3, 52), (w, 90), (w - 8, 96), (42, 94), (8, 96), (0, 90), (3, 52)], tension: 0.35), wd, grain: 0)
            for (x, y) in [(5, 13), (w - 5, 13), (5, 91), (w - 5, 91)] as [(CGFloat, CGFloat)] { shape(oval(x, y, 5, 5), wd.light, shade: 0.12, line: 0.8) }
            let p = box(11, 19, w - 22, 66, 3)
            shape(p, Hue.cream, shade: 0) {
                wash(p, 0xBFDDE2, 0xF6E2B8); dot(24, 32, 6, Hue.sunshine)
                paint(blob([(0, 66), (24, 58), (44, 62), (w, 50), (w, 100), (0, 100)]), Hue.sage); paint(blob([(0, 78), (30, 70), (60, 74), (w, 66), (w, 100), (0, 100)]), Hue.leaf)
                line([(57, 84), (56, 58), (57, 42)], 2, Hue.moss); leafAt(56.5, 70, -30, 12); leafAt(56, 64, 205, 11); flower(57, 38, 13, d.paint)
                moved(14, 44, scale: 0.37) { cat(CatLook(coat: .grey, marks: 1), .sit, 0) }
            }
            outline(p, 1)
        case ("pictures", _):
            moved(0, 0, scale: 0.75) {
                func pic(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ inside: () -> Void) { wood(box(x, y, a, b, 2), wd, grain: 0); shape(box(x + 5, y + 5, a - 10, b - 10, 1), Hue.cream, shade: 0, line: 0.6); clipped(box(x + 5, y + 5, a - 10, b - 10, 1), inside) }
                pic(6, 10, 50, 60) { wash(box(6, 10, 50, 60, 0), 0xBFDDE2, 0xF4DDB4); paint(blob([(0, 60), (24, 42), (40, 52), (60, 44), (60, 80), (0, 80)]), Hue.leaf); dot(42, 28, 5, Hue.sunshine) }
                pic(62, 4, 42, 42) { moved(64, 8, scale: 0.36) { flower(50, 50, 34, d.paint) } }
                pic(64, 54, 44, 62) { moved(66, 64, scale: 0.36) { cat(CatLook(coat: .grey, marks: 1), .sit, 0) } }
                pic(14, 78, 42, 38) { shape(blob([(35, 108), (24, 96), (29, 87), (35, 92), (41, 87), (46, 96)], tension: 0.7), Hue.terracotta, shade: 0.1, line: 0.7) }
            }
        case ("stove", 1): // round-bellied and well fed
            let c = d.paint
            tube([(74, 60), (74, 30), (90, 18)], 13, Hue.iron); shape(box(66, 46, 17, 6, 2), Hue.slate, shade: 0, line: 0.7); shape(oval(88, 18, 6, 12), Hue.slate, shade: 0.1)
            sides { m in tube([(m(26), 152), (m(13), 160), (m(15), 171)], 8, c.shade); shape(oval(m(14), 172, 7, 3.6), Hue.brass, shade: 0.1, line: 0.8) }
            shape(blob([(26, 146), (66, 146), (72, 162), (20, 162)], tension: 0.2), c.shade)
            let belly = blob([(28, 74), (64, 74), (74, 86), (87, 106), (90, 124), (82, 144), (66, 154), (26, 154), (10, 144), (2, 124), (5, 106), (18, 86)], tension: 0.5)
            shape(belly, c)
            clipped(belly) { for y in [94, 146] as [CGFloat] { let dip: CGFloat = y < 100 ? 5 : 9; tube([(-4, y), (46, y + dip), (96, y)], 4, c.light, line: 0.6) } }; outline(belly)
            shape(box(22, 69, 48, 9, 3), c.shade); shape(box(3, 61, 86, 10, 5), c.light)
            for x in [35, 57] as [CGFloat] { shape(oval(x, 88, 4, 4), Hue.brass, shade: 0.1, line: 0.8); dot(x, 88, 1.5) }
            shape(oval(46, 123, 27, 23), c.light, shade: 0.08); shape(oval(46, 123, 21.5, 18), Hue.walnut.deep, shade: 0); glow(46, 126, 30, Hue.apricot, 0.85)
            let f = CGFloat(frame % 3); flame(37, 128 - f, 0.8); flame(55, 128 - (2 - f), 0.75); flame(46, 123 + f, 1)
            for x in [36, 46, 56] as [CGFloat] { line([(x, 107), (x, 139)], 0.9, c) }; outline(oval(46, 123, 21.5, 18), 1)
            shape(box(70, 120, 10, 5, 2), Hue.brass, shade: 0.1, line: 0.8); prop(0) { moved(10, 16, scale: 0.46) { teapot(50, 102, 1) } }
        case ("stove", 2): // tiles, painted one by one; the smoke goes up inside
            let c = d.paint
            /// 0 is a plain coloured tile and -1 a white one. The others have pictures on them.
            func tile(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ n: Int) {
                let cx = x + a / 2, cy = y + b / 2
                shape(box(x, y, a, b, 1), n == 0 ? c : Hue.white, shade: n == 0 ? 0.12 : 0.08, line: 0.6)
                guard n > 0 else { return }
                switch n % 5 {
                case 0: flower(cx, cy, 7.5, c, petals: 6)
                case 1: carvedHeart(cx, cy - 1, 1.15, c)
                case 2: line([(cx, cy + 8), (cx, cy - 1)], 0.8, c.deep); for s in [-1, 1] as [CGFloat] { shape(blob([(cx, cy + 6), (cx + s * 7, cy + 4), (cx + s * 7.5, cy - 1), (cx + s * 2, cy + 2)], tension: 0.8), c, shade: 0, line: 0.5) }; shape(blob([(cx, cy + 1), (cx - 4.5, cy - 3), (cx - 4, cy - 8), (cx, cy - 5), (cx + 4, cy - 8), (cx + 4.5, cy - 3)], tension: 0.5), c, shade: 0, line: 0.5)
                case 3: moved(cx, cy + 1, scale: 0.62) { bird(0, 0, 1, c) }
                default: for k in 0..<8 { let a = CGFloat(k) * .pi / 4; line([(cx + cos(a) * 5, cy + sin(a) * 5), (cx + cos(a) * 8, cy + sin(a) * 8)], 0.9, c.deep) }; shape(oval(cx, cy, 4, 4), c, shade: 0, line: 0.6)
                }
            }
            for (r, n) in [1, 4, 5].enumerated() { tile(73.5, 7 + CGFloat(r) * 18.6, 18, 18.6, n) }; outline(box(73.5, 6, 18, 57, 1))
            shape(blob([(74, 1), (77, -4), (82.5, -7), (88, -4), (91, 1)], tension: 0.5), c.light, shade: 0.08); shape(box(71.5, -1, 22.5, 8, 3), c.light, shade: 0.1)
            for r in 0..<4 { for k in 0..<4 { tile(5 + CGFloat(k) * 20.5, 73 + CGFloat(r) * 22.5, 20.5, 22.5, (r + k).isMultiple(of: 2) ? 0 : r == 0 ? k + 1 : -1) } }; outline(box(5, 72, 82, 92, 1))
            shape(box(0, 61, w, 12, 3), c.light, shade: 0.1); shape(box(1, 162, w - 2, 12, 2), c.shade, shade: 0.1)
            let mouth = blob([(21, 146), (21, 116), (30, 102), (46, 97), (62, 102), (71, 116), (71, 146)], tension: 0.35)
            shape(blob([(16, 148), (16, 114), (27, 97), (46, 91), (65, 97), (76, 114), (76, 148)], tension: 0.35), c.light, shade: 0.06); shape(mouth, Hue.walnut.deep, shade: 0); glow(46, 130, 34, Hue.apricot, 0.85)
            let f = CGFloat(frame % 3); flame(36, 134 - f, 0.95); flame(56, 134 - (2 - f), 0.85); flame(46, 127 + f, 1.15)
            for (x, a) in [(32, 7), (44, -7)] as [(CGFloat, CGFloat)] { rotated(a, x + 8, 144) { wood(box(x - 2, 140, 22, 6, 3), Hue.bark, grain: 0) } }; outline(mouth, 1); shape(box(12, 145, 68, 6, 2), Hue.brass, shade: 0.1, line: 0.8)
            prop(0) { moved(10, 16, scale: 0.46) { teapot(50, 102, 1) } }
        case ("stove", _):
            moved(0, -114) {
                tube([(74, 180), (74, 144), (90, 132)], 13, Hue.iron); shape(box(66, 160, 17, 6, 2), Hue.slate, shade: 0, line: 0.7); shape(oval(88, 132, 6, 12), Hue.slate, shade: 0.1)
                let body = d.paint
                for x in [14, 68] as [CGFloat] { shape(box(x, 270, 9, 19, 2), body.shade) }
                shape(blob([(8, 188), (84, 188), (88, 272), (4, 272)], tension: 0.12), body); shape(box(2, 176, 88, 14, 5), body.light)
                shape(box(19, 206, 54, 46, 8), Hue.walnut.deep, shade: 0); glow(46, 236, 34, Hue.apricot, 0.8)
                let f = CGFloat(frame % 3); flame(36, 240 - f, 0.9); flame(56, 240 - (2 - f), 0.85); flame(46, 234 + f, 1.1)
                for x in [32, 46, 60] as [CGFloat] { line([(x, 208), (x, 250)], 0.9, body) }; outline(box(19, 206, 54, 46, 8), 1)
                shape(oval(80, 230, 3.5, 3.5), Hue.brass, shade: 0); prop(0) { moved(10, 130, scale: 0.46) { teapot(50, 102, 1) } }
            }
        case ("jar", 1): // three legs, a little cloth, and a place for the next book
            tube([(33, 44), (33, 78)], 5, wd.shade); for s in [-1, 1] as [CGFloat] { tube([(33 + s * 17, 44), (33 + s * 20, 62), (33 + s * 27, 81)], 5.5, wd) }
            wood(box(11, 63, 44, 5, 2), wd, grain: 0); book(20, 56, 25, 7, d.paint); book(23, 50, 20, 6, d.paint.light)
            wood(box(1, 39, w - 2, 7, 3), wd, grain: 1); shape(scallops(10, w - 10, 38, 43, 4, 5), d.paint, shade: 0.06, line: 0.8)
            moved(10, -2, scale: 0.46) { lightItem(3) }
        case ("jar", 2): // the pile of books to read next turned out to be just the right height
            func tome(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ lean: CGFloat, _ t: Tone) {
                rotated(lean, 33, y + b) {
                    shape(box(x, y, a, b, 3), t, shade: 0.1); shape(box(x + 10, y + 2.4, a - 11, b - 4.8, 0.5), Hue.cream, shade: 0.12, line: 0.6)
                    line([(x + 13, y + b / 2), (x + a - 3, y + b / 2)], 0.35, Hue.sand.deep); line([(x + 4.5, y + 1.5), (x + 4.5, y + b - 1.5)], 1.1, Hue.cream)
                }
            }
            tome(0, h - 14, 65, 13, 0, d.paint); tome(5, h - 24, 58, 10, 0.8, wd); tome(1, h - 34, 61, 11, -0.8, d.paint.light); tome(6, h - 44, 52, 10, 0, wd.light)
            shape(poly([(50, 57), (56, 57), (56, 68), (53, 65), (50, 68)]), Hue.terracotta, shade: 0, line: 0.6)
            moved(10, 0, scale: 0.46) { lightItem(3) }
        case ("jar", 3): // a little cabinet on bent legs, with a clock nobody has wound up
            sides { m in tube([(m(11), 62), (m(5), 70), (m(9), 80)], 5.5, wd.shade); shape(oval(m(9), 81, 4.4, 2.6), Hue.brass, shade: 0.1, line: 0.8) }
            wood(blob([(5, 43), (w - 5, 43), (w - 4, 52), (w - 6, 64), (w - 15, 68), (33, 72), (15, 68), (6, 64), (4, 52)], tension: 0.35), wd, grain: 0)
            for (y, b) in [(47, 8), (57, 8)] as [(CGFloat, CGFloat)] { shape(box(10, y, w - 20, b, 2.5), d.paint, shade: 0.1, line: 0.8); for x in [22, w - 22] as [CGFloat] { shape(box(x - 4, y + 2.6, 8, 2.8, 1.4), Hue.brass, shade: 0, line: 0.5) } }
            shape(box(0, 38, w, 6, 2.5), Hue.white, shade: 0.1); line([(40, 40), (47, 42), (56, 41)], 0.35, Hue.slate); line([(8, 42), (16, 40.5)], 0.35, Hue.slate)
            moved(14, -0.5, scale: 0.46) { lightItem(3) }
            for s in [-1, 1] as [CGFloat] { line([(11 + s * 3, 35), (11 + s * 5, 38.6)], 0.9); shape(oval(11 + s * 4.4, 21.5, 3.2, 2.6), Hue.brass, shade: 0.1, line: 0.7) }; shape(oval(11, 29.5, 7.6, 7.6), d.paint, shade: 0.1, line: 0.9); shape(oval(11, 29.5, 5, 5), Hue.white, shade: 0, line: 0.5); line([(11, 29.5), (11, 26)], 0.6); line([(11, 29.5), (13.4, 30.6)], 0.6)
        case ("jar", _):
            wood(box(6, 40, w - 12, h - 42, 2), wd, grain: 2); moved(10, -2, scale: 0.46) { lightItem(3) }; line([(10, 58), (w - 10, 58)], 0.6); book(14, 32, 22, 8, d.paint)
        case ("bed", 1): // turned posts, ball upon ball
            func turned(_ x: CGFloat, _ y0: CGFloat, _ y1: CGFloat, _ r: CGFloat, _ t: Tone) { let n = Int((y1 - y0) / (r * 1.75)), step = (y1 - y0) / CGFloat(n); for k in 0..<n { shape(oval(x, y0 + (CGFloat(k) + 0.5) * step, r, step * 0.58), t, shade: 0.2, line: 0.8) } }
            for x in [19, 30.5, 42] as [CGFloat] { turned(x, 22 + abs(x - 30.5) * 0.35, 74, 3.2, wd) }
            tube([(8, 30), (18, 21), (30.5, 17), (43, 21), (53, 30)], 7, wd); turned(53, 26, 84, 4.6, wd); turned(8, 26, h - 6, 5, wd)
            for x in [8, 53] as [CGFloat] { shape(oval(x, 19, 6.5, 7), wd.light, shade: 0.15) }
            tube([(w - 33, 54), (w - 26, 49), (w - 18, 50), (w - 11, 60)], 6, wd); turned(w - 33, 52, 84, 4.2, wd); shape(oval(w - 33, 46, 5.6, 6), wd.light, shade: 0.15)
            wood(box(14, h - 38, w - 30, 13, 3), wd.shade, grain: 1)
            shape(blob([(24, 78), (w - 22, 76), (w - 18, h - 36), (18, h - 36)], tension: 0.25), Hue.cream, shade: 0.08)
            shape(blob([(20, 62), (46, 55), (68, 61), (70, 80), (44, 87), (19, 81)]), Hue.white, shade: 0.1); cloth(blob([(36, 62), (60, 56), (78, 66), (74, 86), (48, 88)]), fab, scale: 0.8)
            furniture("bed+", finish)
            turned(w - 12, 64, h - 3, 5, wd); shape(oval(w - 12, 58, 6.5, 7), wd.light, shade: 0.15)
            for x in [104, 130] as [CGFloat] { shape(oval(x, h - 5, 10.5, 3.8), d.trim, shade: 0.12, line: 0.8); shape(blob([(x - 2, h - 5), (x + 1, h - 10), (x + 7, h - 10.5), (x + 11, h - 5.5), (x + 5, h - 2.5)], tension: 0.6), fab.base, shade: 0.12, line: 0.8); dot(x + 4, h - 9.5, 2, d.trim) }
        case ("bed+", 1):
            let edge = path { p in
                p.move(to: CGPoint(x: 72, y: 75)); p.addQuadCurve(to: CGPoint(x: w - 30, y: 70), control: CGPoint(x: 116, y: 69)); p.addQuadCurve(to: CGPoint(x: w - 19, y: h - 30), control: CGPoint(x: w - 17, y: 74))
                for k in 0..<6 { let x = w - 19 - CGFloat(k) * 16.5; p.addQuadCurve(to: CGPoint(x: x - 16.5, y: h - 30), control: CGPoint(x: x - 8.2, y: h - 14)) }
                p.addQuadCurve(to: CGPoint(x: 72, y: 75), control: CGPoint(x: 62, y: 92)); p.closeSubpath()
            }
            cloth(edge, fab, scale: 1.3, shade: 0.08)
            clipped(edge) { for k in 0..<6 { dot(w - 27.2 - CGFloat(k) * 16.5, h - 27, 1.9, d.trim) }; paint(box(60, h - 36, w, 2.4, 0), d.trim) }; outline(edge)
            shape(blob([(72, 74), (90, 71), (90, h - 30), (72, h - 27), (63, h - 40)], tension: 0.4), d.trim, shade: 0.06); for y in [84, 92, 100] as [CGFloat] { line([(72, y), (87, y - 1)], 0.45, d.trim.deep) }
        case ("bed", 2): // a sleigh that only goes to morning
            for x in [34, w - 42] as [CGFloat] { shape(oval(x, h - 6, 8, 5.5), wd.shade) }
            shape(blob([(16, 78), (w - 18, 76), (w - 20, h - 24), (18, h - 24)], tension: 0.25), Hue.cream, shade: 0.08)
            shape(blob([(15, 60), (40, 53), (66, 60), (68, 80), (40, 88), (16, 82)]), Hue.white, shade: 0.1); cloth(blob([(34, 62), (58, 56), (77, 66), (73, 86), (46, 88)]), fab, scale: 0.8)
            furniture("bed+", finish)
        case ("bed+", 2):
            cloth(blob([(74, 74), (100, 69), (w - 40, 68), (w - 24, 80), (w - 20, h - 20), (72, h - 20), (64, h - 36)], tension: 0.5), fab, scale: 1.3, shade: 0.06)
            for x in [108, 134, 158] as [CGFloat] { line([(x, 72), (x - 1, 84)], 0.5, fab.base.deep) }
            shape(blob([(74, 74), (94, 71), (94, h - 22), (72, h - 24), (64, h - 38)], tension: 0.4), d.trim, shade: 0.06)
            let side = blob([(-5, 20), (-2, 6), (10, 1), (22, 6), (24, 18), (14, 22), (17, 46), (26, 78), (46, 96), (92, 103), (130, 99), (149, 84), (155, 64), (162, 50), (175, 47), (184, 57), (180, 68), (172, 70), (177, 94), (172, 120), (152, h - 10), (30, h - 10), (8, 120), (0, 84)], tension: 0.55)
            wood(side, wd, grain: 0)
            line([(8, 34), (12, 70), (28, 98), (60, 112), (98, 115), (134, 111), (157, 96), (165, 74)], 0.8, cut)
            for (x, y, s) in [(9, 12, 1), (173, 58, -1)] as [(CGFloat, CGFloat, CGFloat)] { line([(x + s * 7, y + 5), (x + s * 8, y - 3), (x, y - 7), (x - s * 6, y), (x - s * 1, y + 5), (x + s * 3, y)], 0.9, cut) }
            for (x, y, r) in [(78, 121, 5), (96, 122, 7), (114, 121, 5)] as [(CGFloat, CGFloat, CGFloat)] { star(x, y, r, wd.light, line: 0.7) }
        case ("bed", 3): // four posts, a roof of its own and a string of lights
            wood(blob([(8, h - 30), (8, 56), (20, 40), (42, 40), (54, 56), (54, h - 30)], tension: 0.4), wd.shade, grain: 0)
            wood(box(10, h - 42, w - 20, 20, 3), wd, grain: 1)
            shape(blob([(22, 78), (w - 18, 76), (w - 14, h - 34), (18, h - 34)], tension: 0.25), Hue.cream, shade: 0.08)
            shape(blob([(22, 62), (48, 55), (70, 61), (71, 80), (44, 87), (20, 80)]), Hue.white, shade: 0.1); cloth(blob([(38, 62), (62, 57), (79, 68), (75, 87), (50, 87)]), fab, scale: 0.8)
            wood(box(2, 4, 8, h - 6, 2), wd, grain: 0)
            cloth(blob([(4, 8), (40, 8), (28, 40), (15, 66), (20, 96), (25, h - 10), (-5, h - 10), (-1, 96), (-2, 66)], tension: 0.45), fab, scale: 1.1); for (a, b) in [(12, 5), (24, 11)] as [(CGFloat, CGFloat)] { line([(a, 20), (b, 62)], 0.5, fab.base.deep); line([(b - 2, 74), (a - 6, h - 16)], 0.5, fab.base.deep) }
            tube([(-3, 66), (6, 70), (17, 66)], 6, d.trim, line: 0.8)
            furniture("bed+", finish)
            fairyLights([(36, 25), (64, 35), (94, 26), (124, 36), (w - 36, 25)], 0.62)
        case ("bed+", 3):
            cloth(blob([(74, 74), (w - 34, 70), (w - 22, 80), (w - 20, h - 26), (74, h - 26), (64, h - 38)], tension: 0.4), fab, scale: 1.3, shade: 0.04)
            shape(scallops(70, w - 19, h - 32, h - 18, 9, 4), d.trim, shade: 0.05, line: 0.9); for k in 0..<17 { let x = 75 + CGFloat(k) * 5.6; line([(x, h - 30), (x, h - 24)], 0.4, d.trim.deep) }
            shape(blob([(74, 74), (93, 72), (92, h - 20), (72, h - 25), (64, h - 38)], tension: 0.4), d.trim, shade: 0.06)
            wood(box(w - 10, 4, 8, h - 6, 2), wd, grain: 0)
            cloth(blob([(w - 5, 8), (w - 35, 8), (w - 25, 40), (w - 16, 62), (w - 20, 96), (w - 22, h - 8), (w + 1, h - 8), (w - 2, 96), (w - 2, 62)], tension: 0.45), fab, scale: 1.1); line([(w - 20, 20), (w - 11, 58)], 0.5, fab.base.deep); line([(w - 10, 72), (w - 12, h - 14)], 0.5, fab.base.deep)
            tube([(w, 62), (w - 9, 66), (w - 18, 62)], 6, d.trim, line: 0.8)
            for x in [4, w - 6] as [CGFloat] { shape(oval(x, -4, 4.2, 4.2), Hue.brass, shade: 0.1, line: 0.8) }
            cloth(scallops(-3, w + 1, 0, 15, 9, 7), fab, scale: 1.1, shade: 0.05); line([(-2, 14), (w, 14)], 1.1, d.trim); tube([(-3, 1), (w + 1, 1)], 6, wd, line: 0.9)
        case ("bed", _):
            wood(blob([(4, h - 6), (4, 34), (18, 18), (40, 12), (54, 22), (56, h - 6)], tension: 0.3), wd, grain: 0); for x in [16, 28, 40] as [CGFloat] { line([(x, 32), (x, 66)], 1, wd.deep) }
            wood(box(w - 22, 64, 18, h - 66, 4), wd, grain: 0); wood(box(20, h - 40, w - 30, 22, 2), wd.shade, grain: 1)
            shape(blob([(24, 78), (w - 18, 76), (w - 12, h - 34), (18, h - 34)], tension: 0.25), Hue.cream, shade: 0.08)
            shape(blob([(24, 62), (50, 56), (70, 62), (70, 80), (44, 86), (22, 80)]), Hue.white, shade: 0.1); cloth(blob([(40, 60), (64, 58), (78, 70), (74, 86), (52, 86)]), fab, scale: 0.8)
            furniture("bed+", finish)
        case ("bed+", _):
            cloth(blob([(74, 74), (w - 24, 70), (w - 12, 82), (w - 10, h - 22), (w - 40, h - 16), (78, h - 18), (66, h - 34)], tension: 0.4), fab, scale: 1.3)
            shape(blob([(74, 74), (94, 72), (92, h - 18), (72, h - 24), (64, h - 38)], tension: 0.4), d.trim, shade: 0.06)
        case ("armchair", 1): // a wooden frame with loose cushions, and a stool for feet or a cat
            for x in [17, w - 25] as [CGFloat] { wood(box(x, 10, 8, h - 20, 2), wd.shade, grain: 0) }; for x in [33, 47, 61, 75] as [CGFloat] { wood(box(x, 10, 7, 70, 2), wd, grain: 0) }
            wood(blob([(11, 15), (16, 5), (w / 2, -4), (w - 16, 5), (w - 11, 15), (w / 2, 10)], tension: 0.5), wd, grain: 0)
            cloth(box(26, 22, w - 52, 52, 13), fab, scale: 1.3); for x in [38, w - 38] as [CGFloat] { for s in [-1, 1] as [CGFloat] { shape(blob([(x, 20), (x + s * 9, 15), (x + s * 9, 25)], tension: 0.6), d.trim, shade: 0, line: 0.7) }; dot(x, 20, 2, d.trim.deep) }
            wood(box(12, h - 40, w - 24, 11, 3), wd, grain: 1); wood(box(14, h - 18, w - 28, 5, 2), wd.shade, grain: 0)
            cloth(box(15, h - 60, w - 30, 25, 10), fab, scale: 1.3); line([(22, h - 48), (w / 2, h - 46), (w - 22, h - 48)], 0.6, fab.base.deep)
            sides { m in wood(blob([(m(4), h - 64), (m(14), h - 64), (m(12), h - 2), (m(6), h - 2)], tension: 0.1), wd, grain: 0); wood(blob([(m(-2), h - 66), (m(2), h - 73), (m(20), h - 77), (m(28), h - 72), (m(26), h - 66), (m(8), h - 62)], tension: 0.5), wd.light, grain: 0) }
            shape(blob([(w - 23, h - 76), (w - 7, h - 76), (w + 1, h - 70), (w + 1, h - 40), (w - 20, h - 38)], tension: 0.3), d.trim, shade: 0.12); for y in [60, 68, 76] as [CGFloat] { line([(w - 21, y), (w, y)], 1.3, fab.base) }; for k in 0..<5 { line([(w - 18 + CGFloat(k) * 4.4, h - 39), (w - 18.5 + CGFloat(k) * 4.6, h - 33)], 0.9, d.trim.deep) }
            for x in [33, w - 40] as [CGFloat] { wood(box(x, h - 14, 7, 13, 2), wd, grain: 0) }; cloth(box(28, h - 27, w - 56, 16, 7), fab, scale: 1.3); line([(34, h - 16), (w / 2, h - 15), (w - 34, h - 16)], 0.6, fab.base.deep)
        case ("armchair", 2): // a basket to curl up in
            func egg(_ k: CGFloat) -> CGPath { blob([(0, -57), (28, -50), (48, -28), (56, 2), (50, 32), (31, 52), (0, 57), (-31, 52), (-50, 32), (-56, 2), (-48, -28), (-28, -50)].map { (w / 2 + $0.0 * k, 53 + $0.1 * k) }) }
            wood(blob([(w / 2 - 13, h - 24), (w / 2 + 13, h - 24), (w / 2 + 34, h - 8), (w / 2 + 30, h - 2), (w / 2 - 30, h - 2), (w / 2 - 34, h - 8)], tension: 0.35), wd.shade, grain: 0)
            shape(egg(1), wd) {
                for k in 0..<44 { let a = CGFloat(k) * .pi / 22; line([(w / 2 + cos(a) * 58, 53 + sin(a) * 60), (w / 2 + cos(a + 0.16) * 38, 53 + sin(a + 0.16) * 38)], 0.7, cut.alpha(0.75)) }
                for k in [0.93, 0.84] as [CGFloat] { outline(egg(k), 0.7, cut.alpha(0.75)) }
            }
            shape(egg(0.77), wd.light, shade: 0); let inside = egg(0.7)
            cloth(inside, fab, scale: 1.3, shade: 0); clipped(inside) { paint(inside, fab.base.shade.alpha(0.4)); for k in -3...3 { let x = CGFloat(k); line([(w / 2 + x * 8, 84), (w / 2 + x * 11, 46), (w / 2 + x * 8, 8)], 0.8, fab.base.deep) } }; outline(inside, 0.8)
            cloth(blob([(16, h - 46), (34, h - 57), (w - 34, h - 57), (w - 16, h - 46), (w - 23, h - 31), (w / 2, h - 27), (23, h - 31)], tension: 0.6), fab, scale: 1.3); line([(24, h - 42), (w / 2, h - 37), (w - 24, h - 42)], 0.6, fab.base.deep)
            rotated(16, w - 36, h - 62) { shape(blob([(w - 47, h - 74), (w - 36, h - 72), (w - 25, h - 74), (w - 26, h - 62), (w - 25, h - 51), (w - 36, h - 53), (w - 47, h - 51), (w - 46, h - 62)], tension: 0.4), d.trim, shade: 0.12); flower(w - 36, h - 62.5, 6, fab.base, petals: 5, heart: d.trim.deep) }
        case ("armchair", 3): // a shell, for whoever is royalty today
            func shell(_ rx: CGFloat, _ ry: CGFloat) -> CGPath {
                path { p in
                    func at(_ a: CGFloat, _ k: CGFloat) -> CGPoint { CGPoint(x: w / 2 - cos(a) * rx * k, y: 82 - sin(a) * ry * k) }
                    let first: CGFloat = 0.02, step = (.pi - first * 2) / 7
                    p.move(to: CGPoint(x: w / 2 - rx * 0.5, y: 90)); p.addLine(to: at(first, 0.93))
                    for k in 0..<7 { let a = first + CGFloat(k) * step; p.addCurve(to: at(a + step, 0.93), control1: at(a + step * 0.02, 1.1), control2: at(a + step * 0.98, 1.1)) }
                    p.addLine(to: CGPoint(x: w / 2 + rx * 0.5, y: 90)); p.closeSubpath()
                }
            }
            for x in [14, w - 14] as [CGFloat] { shape(oval(x, h - 6, 7, 5.5), wd, shade: 0.15) }
            shape(shell(60, 85), d.trim, shade: 0.04); let back = shell(53, 77)
            cloth(back, fab, scale: 1.3, shade: 0.05)
            clipped(back) { for k in 1..<7 { let a = 0.02 + CGFloat(k) * (.pi - 0.04) / 7; line([(w / 2 - cos(a) * 10, 84 - sin(a) * 10), (w / 2 - cos(a) * 50, 82 - sin(a) * 72)], 1, fab.base.deep) } }
            cloth(box(12, h - 42, w - 24, 28, 5), fab, scale: 1.3); shape(scallops(12, w - 12, h - 20, h - 13, 8, 4), d.trim, shade: 0.05, line: 0.8)
            cloth(box(20, h - 61, w - 40, 24, 11), fab, scale: 1.3); line([(26, h - 48), (w / 2, h - 46), (w - 26, h - 48)], 0.6, fab.base.deep)
            sides { m in cloth(blob([(m(-1), h - 58), (m(3), h - 70), (m(16), h - 73), (m(27), h - 64), (m(25), h - 52), (m(23), h - 12), (m(4), h - 12), (m(5), h - 48)], tension: 0.45), fab, scale: 1.2); shape(oval(m(13), h - 60, 9, 9), wd, shade: 0.12, line: 0.9); line([(m(18), h - 57), (m(13), h - 54), (m(8), h - 60), (m(13), h - 65), (m(17), h - 61), (m(13), h - 59)], 0.8, cut) }
        case ("armchair", _), ("wingchair", _):
            let wing = id == "wingchair"
            for x in [16, w - 25] as [CGFloat] { wood(box(x, h - 14, 9, 13, 1), Hue.walnut, grain: 0) }
            cloth(blob([(16, h - 40), (wing ? 6 : 14, 40), (24, 10), (w / 2, 3), (w - 24, 10), (w - (wing ? 6 : 14), 40), (w - 16, h - 40)], tension: 0.5), fab, scale: 1.3)
            for (x, y) in [(0.36, 0.2), (0.5, 0.17), (0.64, 0.2), (0.43, 0.32), (0.57, 0.32)] as [(CGFloat, CGFloat)] { dot(w * x, h * y, 2.6, fab.base.deep) }
            cloth(box(16, h - 42, w - 32, 30, 5), fab, scale: 1.3); cloth(box(22, h - 60, w - 44, 23, 9), fab, scale: 1.3)
            for x in [3, w - 29] as [CGFloat] { cloth(blob([(x + 2, h - 72), (x + 13, h - 79), (x + 24, h - 72), (x + 25, h - 14), (x + 1, h - 14)], tension: 0.4), fab, scale: 1.3) }
            if wing { moved(w - 60, 34, scale: 0.42) { woolItem(7) } } else { cloth(blob([(w / 2 - 17, h - 80), (w / 2 + 15, h - 84), (w / 2 + 18, h - 58), (w / 2 - 15, h - 55)], tension: 0.5), Fabric.sky, scale: 0.8) }
        case ("table", 1): // a square farmhouse table and two stools
            for x in [36, w - 46] as [CGFloat] { wood(box(x, 42, 8, h - 44, 1), wd.shade, grain: 0) }
            for x in [17, w - 21] as [CGFloat] { for (a, b) in [(-8, -11), (8, 11), (0, 0)] as [(CGFloat, CGFloat)] { tube([(x + a, 68), (x + b, h - 4)], 4.5, b == 0 ? wd.shade : wd, line: 0.9) }; wood(box(x - 14, 62, 28, 7, 3), wd, grain: 0); shape(oval(x, 62, 12, 3.4), d.paint, shade: 0, line: 0.8) }
            wood(box(24, 42, w - 48, 12, 2), d.paint, grain: 0); for x in [36, w - 36] as [CGFloat] { dot(x, 48, 2, Hue.brass) }
            wood(poly([(23, 25), (w - 23, 25), (w - 11, 38), (11, 38)]), wd, grain: 2, shade: 0); wood(box(10, 37, w - 20, 7, 2), wd, grain: 0)
            cloth(poly([(48, 26), (w - 48, 26), (w - 34, 38), (34, 38)]), fab, shade: 0, line: 0.8); cloth(blob([(34, 38), (w - 34, 38), (w - 52, 50), (w / 2, 64), (52, 50)], tension: 0.15), fab, shade: 0.08)
            line([(39, 41), (w / 2, 60), (w - 39, 41)], 0.9, d.trim, smooth: false)
            cup(46, 34, 0.36, Hue.cream, d.paint); cup(92, 35, 0.36, Hue.cream, d.paint); prop(0) { moved(56, 0, scale: 0.28) { bloomItem(3) } }
        case ("table", 2): // the stump they couldn't move, so they laid the table on it
            func stump(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ foot: CGFloat, _ spread: CGFloat) {
                wood(blob([(x - rx, y), (x + rx, y), (x + rx * 0.86, y + (foot - y) * 0.5), (x + rx * spread, foot), (x + rx * spread * 0.5, foot - 4), (x + rx * 0.1, foot + 1), (x - rx * spread * 0.45, foot - 4), (x - rx * spread, foot), (x - rx * 0.86, y + (foot - y) * 0.5)], tension: 0.4), wd.shade, grain: 0)
                for k in [-0.55, -0.15, 0.3, 0.62] as [CGFloat] { line([(x + rx * k, y + ry + 3), (x + rx * k * 0.94, (y + foot) / 2 + 2), (x + rx * k * 1.1, foot - 6)], 0.6, cut) }
                shape(oval(x, y, rx, ry), wd.light, shade: 0); for k in [0.72, 0.42] as [CGFloat] { outline(oval(x + rx * 0.04, y, rx * k, ry * k), 0.5, wd.deep) }
            }
            stump(w / 2 - 1, 33, 45, 10, h - 8, 1)
            for x in [14, w - 19] as [CGFloat] { stump(x, 69, 14, 4.5, h - 2, 1.1); cloth(blob([(x - 13, 66), (x, 61), (x + 13, 66), (x + 12, 71), (x, 73), (x - 12, 71)], tension: 0.6), fab, scale: 0.8) }
            cloth(blob([(36, 30), (w / 2, 25), (w - 38, 30), (w - 32, 37), (w - 49, 41), (w / 2 + 12, 55), (w / 2, 60), (w / 2 - 12, 55), (48, 41), (30, 37)], tension: 0.3), fab, scale: 0.9, shade: 0.06)
            for (x, y, k) in [(40, h - 5, 1), (49, h - 3, 0.66)] as [(CGFloat, CGFloat, CGFloat)] {
                shape(box(x - 3 * k, y - 9 * k, 6 * k, 10 * k, 2), Hue.cream, shade: 0.1, line: 0.8)
                shape(blob([(x - 10 * k, y - 8 * k), (x - 6 * k, y - 16 * k), (x, y - 18 * k), (x + 6 * k, y - 16 * k), (x + 10 * k, y - 8 * k)], tension: 0.6), d.paint, shade: 0.12, line: 0.9)
                for (a, b) in [(-4, -12), (3, -14), (4, -10)] as [(CGFloat, CGFloat)] { dot(x + a * k, y + b * k, 1.4 * k, Hue.white) }
            }
            cup(46, 34, 0.36, Hue.cream, d.paint); cup(92, 35, 0.36, Hue.cream, d.paint); prop(0) { moved(56, 0, scale: 0.28) { bloomItem(3) } }
        case ("table", 3): // cloth down to the floor and two thrones
            for x in [15, w - 19] as [CGFloat] {
                for a in [-8, 8] as [CGFloat] { tube([(x + a, 66), (x + a * 1.15, h - 4)], 5, wd.shade, line: 0.9) }
                wood(blob([(x - 10, 66), (x - 12.5, 34), (x - 11, 12), (x, 3), (x + 11, 12), (x + 12.5, 34), (x + 10, 66)], tension: 0.5), wd, grain: 0)
                shape(blob([(x - 7, 62), (x - 8.4, 34), (x - 7, 15), (x, 9), (x + 7, 15), (x + 8.4, 34), (x + 7, 62)], tension: 0.5), d.paint, shade: 0.06, line: 0.8); carvedHeart(x, 22, 0.95, d.trim); shape(oval(x, 3, 3.5, 3.5), Hue.brass, shade: 0, line: 0.7)
                cloth(box(x - 13, 60, 26, 9, 4), fab, scale: 0.8)
            }
            let skirt = blob([(23, 32), (w - 23, 32), (w - 19, 62), (w - 12, h - 4), (w - 29, h - 1), (w - 45, h - 5), (w / 2, h - 1), (45, h - 5), (29, h - 1), (12, h - 4), (19, 62)], tension: 0.35)
            cloth(skirt, fab, scale: 1.2); for (x, e) in [(34, 28), (52, 48), (70, 70), (88, 92), (104, 110)] as [(CGFloat, CGFloat)] { line([(x, 54), (e, h - 6)], 0.6, fab.base.deep) }
            let lace = path { p in
                let step = (w - 44) / 7, dip: (Int) -> CGFloat = { 46 + sin(CGFloat($0) / 7 * .pi) * 5 }
                p.addLines(between: [CGPoint(x: w - 22, y: 32), CGPoint(x: 22, y: 32), CGPoint(x: 22, y: dip(0))])
                for k in 0..<7 { let x = 22 + CGFloat(k) * step; p.addQuadCurve(to: CGPoint(x: x + step, y: dip(k + 1)), control: CGPoint(x: x + step / 2, y: max(dip(k), dip(k + 1)) + 11)) }
                p.closeSubpath()
            }
            shape(lace, d.trim, shade: 0.05); for k in 0..<7 { let a = CGFloat(k) + 0.5; dot(22 + a * (w - 44) / 7, 46.5 + sin(a / 7 * .pi) * 5, 1.5, d.trim.deep) }
            shape(oval(w / 2, 32, w / 2 - 21, 9), d.trim, shade: 0.04)
            cup(44, 33, 0.36, Hue.cream, d.paint); cup(94, 34, 0.36, Hue.cream, d.paint); prop(0) { moved(56, 0, scale: 0.28) { bloomItem(3) } }
        case ("table", _):
            for (x, f) in [(22, false), (w - 22, true)] as [(CGFloat, Bool)] { moved(x, h - 2, scale: 0.95, flip: f) { wood(box(-15, -60, 5, 60, 2), wd.shade, grain: 0); wood(box(-15, -32, 28, 7, 3), wd, grain: 0); wood(box(8, -26, 5, 26, 1), wd.shade, grain: 0) } }
            wood(box(w / 2 - 5, 44, 10, h - 52, 1), wd.shade, grain: 0); wood(blob([(w / 2 - 24, h - 2), (w / 2, h - 14), (w / 2 + 24, h - 2)]), wd.shade, grain: 0)
            cloth(blob([(22, 32), (w / 2, 27), (w - 22, 32), (w - 26, 56), (w - 48, 50), (w / 2, 60), (48, 50), (26, 56)], tension: 0.5), fab, scale: 1); shape(oval(w / 2, 32, w / 2 - 21, 9), Hue.cream, shade: 0.04)
            cup(48, 33, 0.36, Hue.cream, d.paint); cup(90, 34, 0.36, Hue.cream, d.paint); prop(0) { moved(56, 0, scale: 0.28) { bloomItem(3) } }
        default: break
        }
    }

    /// A heart cut out of a board or painted on one.
    func carvedHeart(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        shape(blob([(x, y + 7 * k), (x - 6 * k, y), (x - 3.5 * k, y - 4.5 * k), (x, y - 1.5 * k), (x + 3.5 * k, y - 4.5 * k), (x + 6 * k, y)], tension: 0.7), t, shade: 0, line: 0.6)
    }

    /// A length of cloth that ends in scallops: `n` of them, hanging `drop` below `bottom`.
    func scallops(_ x0: CGFloat, _ x1: CGFloat, _ top: CGFloat, _ bottom: CGFloat, _ n: Int, _ drop: CGFloat) -> CGPath {
        path { p in
            let step = (x1 - x0) / CGFloat(n)
            p.addLines(between: [CGPoint(x: x0, y: top), CGPoint(x: x1, y: top), CGPoint(x: x1, y: bottom)])
            for i in 1...n { let x = x1 - CGFloat(i) * step; p.addQuadCurve(to: CGPoint(x: x, y: bottom), control: CGPoint(x: x + step / 2, y: bottom + drop * 2)) }
            p.closeSubpath()
        }
    }
}
