import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsFive: [String: Int] = ["lanterns": 3, "beds": 3, "veg": 3, "gate": 3, "birdbath": 3, "swing": 4, "gbench": 3, "longtable": 3, "feast": 3]
}

extension Pen {
    /// The furniture of the garden. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureFive(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, look = finish.shape
        let mix = [d.paint, fab.base, d.trim], sway = [-5, 0, 5][frame % 3] as CGFloat
        /// Three strings from tree to tree, with something at each of the places in `spots`, counted from 0 to 1.
        func strings(_ spots: [[CGFloat]], _ hang: (Int, CGFloat, CGFloat) -> Void) {
            var i = 0
            for ((x0, x1, dip), row) in zip([(0, 270, 60), (260, 540, 66), (530, 800, 58)] as [(CGFloat, CGFloat, CGFloat)], spots) {
                func at(_ t: CGFloat) -> (CGFloat, CGFloat) { (x0 + (x1 - x0) * t, 8 + (dip - 8) * 4 * t * (1 - t)) }
                line((0...10).map { at(CGFloat($0) / 10) }, 1, Hue.walnut)
                for t in row { hang(i, at(t).0, at(t).1); i += 1 }
            }
        }
        // Clear of the faces of whoever waters the flowers or sits on the bench.
        let clear: [[CGFloat]] = [[0.2, 0.4, 0.6, 0.8], [0.31, 0.46, 0.72, 0.88], [0.2, 0.4, 0.6, 0.8]]
        switch (id, look) {
        case ("lanterns", 1): // paper stars
            strings(clear) { i, x, y in let long = [16, 28, 20, 32, 22, 30, 4, 14, 18, 32, 14, 26][i] as CGFloat, r = [19, 15, 21, 16, 20, 15, 12, 19, 16, 21, 15, 18][i] as CGFloat; line([(x, y), (x, y + long)], 0.6); paperStar(x, y + long + r * 0.9, r, mix[i % 3]) }
        case ("lanterns", 2): // jam jars in the ivy
            strings(Array(repeating: (1..<19).map { CGFloat($0) / 19 }, count: 3)) { i, x, y in leafAt(x, y, i.isMultiple(of: 2) ? 50 : 125, 15, i.isMultiple(of: 3) ? Hue.moss : Hue.leaf); leafAt(x + 5, y - 1, i.isMultiple(of: 2) ? -40 : -130, 12); if i % 3 == 1 { flower(x + 3, y + 1, 8, mix[i / 3 % 3], petals: 5) } }
            strings(clear) { i, x, y in moved(x, y, scale: i == 6 ? 0.76 : 1) { jamJar(0, 0, i.isMultiple(of: 2) ? fab : fab.insideOut, d.paint) } }
        case ("lanterns", _):
            for (x0, x1, dip) in [(0, 270, 60), (260, 540, 66), (530, 800, 58)] as [(CGFloat, CGFloat, CGFloat)] {
                line([(x0, 8), ((x0 + x1) / 2, dip), (x1, 8)], 1, Hue.walnut)
                for k in 1..<5 { let t = CGFloat(k) / 5, x = x0 + (x1 - x0) * t, y = 8 + (dip - 8) * 4 * t * (1 - t); let c = [d.paint, d.trim, d.fabric.base][k % 3]; glow(x, y + 24, 34, Hue.sunshine, 0.5); shape(oval(x, y + 24, 16, 15), c, shade: 0.1); outline(oval(x, y + 24, 7, 15), 0.5, c.deep); shape(box(x - 7, y + 6, 14, 5, 2), Hue.brick, shade: 0, line: 0.7) }
            }

        case ("beds", 1): // mallows behind woven withies
            for i in 0..<9 { mallow(22 + CGFloat(i) * 36, [0, 14, 4, 18, -2, 10, 2, 16, 6][i], h - 14, mix[i % 3]) }
            for i in 0..<14 { let x = 18 + CGFloat(i) * 22.6; leafAt(x, 56, -60, 12); leafAt(x, 56, -120, 12, Hue.moss); flower(x, 47 + CGFloat(i % 3) * 3, 7.5, mix[(i + 1) % 3], petals: 8) }
            wattle(6, w - 6, h - 23, h - 1, 14, wd, up: 4)
        case ("beds", 2): // real beds, with blankets of flowers
            for x in [2, 168] as [CGFloat] { moved(x, 0) { flowerBed(d, mix) } }
        case ("beds", _):
            wood(box(4, h - 22, w - 8, 20, 2), wd, grain: 2); shape(blob([(8, h - 20), (w / 2, h - 30), (w - 8, h - 20)]), Hue.walnut, shade: 0)
            for i in 0..<19 { let x = 16 + CGFloat(i) * 16.5, y = 26 + CGFloat((i * 7) % 5) * 5; line([(x, h - 22), (x, y)], 1.1, Hue.moss); leafAt(x, h - 32, i.isMultiple(of: 2) ? -40 : -140, 14); flower(x, y, 11, mix[i % 3], petals: 6) }

        case ("veg", 1): // raised beds, with ribbons against the birds
            func planter(_ x: CGFloat, _ y: CGFloat, _ wide: CGFloat, _ high: CGFloat, _ grow: () -> Void) {
                shape(blob([(x + 3, y + 5), (x + wide / 2, y - 4), (x + wide - 3, y + 5)], tension: 0.5), Hue.walnut, shade: 0); grow(); wood(box(x, y + 3, wide, high, 2), wd, grain: 1); for q in [x - 2, x + wide - 6] { wood(box(q, y - 2, 8, high + 6, 2), d.paint, grain: 0) }
            }
            planter(4, 24, 98, 22) { for c in 0..<4 { cabbage(21 + CGFloat(c) * 21, 22, 10.5) } }
            planter(116, 24, 98, 22) { for c in 0..<6 { carrot(128 + CGFloat(c) * 14.5, 26) } }
            planter(24, 66, 152, 24) { for c in 0..<7 { let x = 38 + CGFloat(c) * 13; leafAt(x, 64, -120, 13); leafAt(x, 64, -60, 13, Hue.moss); berry(x, 61 + CGFloat(c % 2) * 4, 5.5) }; pumpkin(150, 58, 17, d.paint) }
            for x in [29, 124] as [CGFloat] { tube([(x, 68), (x, 37)], 3.4, wd.shade, line: 0.7) }; line([(29, 40), (76, 47), (124, 40)], 0.7)
            for (i, x) in ([38, 52, 66, 80, 94, 108] as [CGFloat]).enumerated() { let y = 47 - abs(x - 76) * 0.12; cloth(blob([(x - 4, y), (x + 5, y - 0.5), (x + 4, y + 12), (x, y + 9), (x - 5, y + 13)], tension: 0.3), i.isMultiple(of: 2) ? fab : fab.insideOut, scale: 0.5, shade: 0, line: 0.7) }
        case ("veg", 2): // a scarecrow and a very big pumpkin
            for (y, x0, x1) in [(38, 14, w - 14), (64, 10, w - 10), (88, 14, w - 14)] as [(CGFloat, CGFloat, CGFloat)] { shape(blob([(x0, y + 4), ((x0 + x1) / 2, y - 4), (x1, y + 4), (x1 - 8, y + 8), (x0 + 8, y + 8)], tension: 0.5), Hue.walnut, shade: 0.1) }
            /// The rows are little hills, and everything stands on them.
            func ground(_ x: CGFloat, _ row: CGFloat) -> CGFloat { let u = (x - w / 2) / 98; return row - 4 + 8 * u * u }
            for x in [24, 120, 146, 172, 196] as [CGFloat] { cabbage(x, ground(x, 38) - 6, 10) }; for x in [22, 39, 106, 122] as [CGFloat] { carrot(x, ground(x, 64) + 0.5) }
            scarecrow(72, d); for x in [26, 45, 100, 119] as [CGFloat] { let y = ground(x, 88) - 2; leafAt(x, y + 2, -120, 12); leafAt(x, y + 2, -60, 12, Hue.moss); berry(x, y, 5.5) }; pumpkin(164, 66, 25, d.paint)
        case ("veg", _):
            for r in 0..<3 { let y = 34 + CGFloat(r) * 24; shape(blob([(8, y + 10), (w / 2, y + 3), (w - 8, y + 10), (w - 14, y + 20), (14, y + 20)]), Hue.walnut, shade: 0.1)
                for c in 0..<6 { let x = 26 + CGFloat(c) * 33; switch r { case 0: shape(oval(x, y + 2, 11, 9.5), Hue.leaf); line([(x - 6, y + 2), (x, y - 4), (x + 6, y + 2)], 0.6, Hue.moss); case 1: for a in [-120, -90, -60] as [CGFloat] { leafAt(x, y + 5, a, 14, Hue.moss) }; shape(oval(x, y + 7, 5.5, 4), Hue.apricot.mixed(Hue.terracotta, 0.4), shade: 0, line: 0.7); default: c.isMultiple(of: 2) ? shape(oval(x, y + 3, 13, 10), d.paint.mixed(Hue.terracotta, 0.3)) : berry(x, y + 5, 6); leafAt(x, y - 4, -60, 11) } } }

        case ("gate", 1): // withies, the way villages do it
            for (x, y, r) in [(6, 16, 14), (w - 7, 8, 16)] as [(CGFloat, CGFloat, CGFloat)] { tube([(x, 80), (x + 1, y + 30), (x, y)], 4, Hue.moss, line: 0.8); leafAt(x, y + 30, x < 50 ? -25 : 205, 15); sunflower(x, y, r) }
            wattle(5, 46, 52, 126, 13, wd, up: 9); wattle(w - 46, w - 5, 52, 126, 13, wd, up: 9)
            for i in 0..<5 { let x = 59 + CGFloat(i) * 13.6; wood(blob([(x, 124), (x, 50 + CGFloat(abs(i - 2)) * 3), (x + 5.5, 43 + CGFloat(abs(i - 2)) * 3), (x + 11, 50 + CGFloat(abs(i - 2)) * 3), (x + 11, 124)], tension: 0.3), d.paint, grain: 0) }
            wood(poly([(60, 108), (66, 112), (124, 70), (118, 66)]), d.paint.light, grain: 0); for y in [62, 106] as [CGFloat] { wood(box(57, y, 70, 8, 2), d.paint.light, grain: 0) }; heartCut(92, 56, 5.5, d.trim); shape(oval(120, 90, 3.6, 3.6), Hue.brass, shade: 0, line: 0.8)
            for x in [49, w - 49] as [CGFloat] { wood(blob([(x - 6, 127), (x - 5, 30), (x, 26), (x + 5, 30), (x + 6, 127)], tension: 0.3), wd, grain: 2, vertical: true) }
            clayJug(49, 34, 1, d.paint); clayJug(w - 49, 34, 1, d.trim); clayJug(24, 50, 0.72, d.trim); clayJug(w - 25, 50, 0.72, d.paint)
        case ("gate", 2): // carved, with a roof of its own
            mirrored(w) {
                for i in 0..<3 { let x = 1 + CGFloat(i) * 14; wood(blob([(x, 126), (x, 64), (x + 2, 56), (x + 6.5, 50), (x + 11, 56), (x + 13, 64), (x + 13, 126)], tension: 0.45), d.paint.light, grain: 0); heartCut(x + 6.5, 68, 3.4, d.paint); paint(poly([(x + 6.5, 84), (x + 9.5, 90), (x + 6.5, 96), (x + 3.5, 90)]), d.paint) }
                for y in [76, 108] as [CGFloat] { wood(box(-3, y, 48, 5, 2), d.paint, grain: 0) }; wood(box(43, 16, 13, 112, 2), d.paint, grain: 0); for y in [40, 46, 100, 106] as [CGFloat] { line([(43, y), (56, y)], 0.8) }; wood(poly([(56, 34), (72, 20), (56, 20)]), d.paint, grain: 0)
                wood(blob([(58, 124), (58, 62), (70, 52), (91, 46), (91, 124)], tension: 0.2), d.paint.light, grain: 0); for a in [-168, -146, -124, -102] as [CGFloat] { let r = a * .pi / 180; line([(91 + cos(r) * 12, 78 + sin(r) * 12), (91 + cos(r) * 28, 78 + sin(r) * 28)], 1.8, d.paint) }
                heartCut(74, 100, 7, d.trim); for y in [64, 114] as [CGFloat] { tube([(56, y), (68, y)], 2.6, Hue.iron, line: 0.5) }
            }
            shape(oval(w / 2, 78, 9, 9), Hue.sunshine, shade: 0.08, line: 0.9); line([(w / 2, 46), (w / 2, 124)], 1); outline(oval(w / 2 + 6, 96, 3.4, 4.4), 1, Hue.brass.shade)
            line([(w / 2, 20), (w / 2, 30)], 0.7); glow(w / 2, 37, 22, Hue.sunshine, 0.8); shape(box(w / 2 - 5.5, 32, 11, 11, 2), Hue.sunshine, shade: 0, line: 0.8); shape(poly([(w / 2 - 8, 33), (w / 2, 27), (w / 2 + 8, 33)]), Hue.iron, shade: 0, line: 0.7)
            let roof = blob([(24, 20), (50, -7), (w / 2, -8), (w - 50, -7), (w - 24, 20)], tension: 0.12)
            shape(roof, wd, shade: 0.06) { for r in (0..<4).reversed() { for c in 0..<17 { shape(archwayDown(16 + CGFloat(c) * 9.4 + (r.isMultiple(of: 2) ? 0 : 4.7), -10 + CGFloat(r) * 7.6, 9.4, 11), (r * 3 + c) % 4 == 0 ? wd.light : wd, shade: 0, line: 0.5) } } }; outline(roof)
            shape(hem(22, w - 22, 18, 23, 14, 2.5), d.paint.light, shade: 0, line: 0.8)
            for (x, y, k) in [(40, 28, 0), (52, 38, 1), (44, 52, 2), (140, 30, 1), (133, 42, 0), (142, 56, 2), (48, 66, 0)] as [(CGFloat, CGFloat, Int)] { leafAt(x, y, 25, 12); leafAt(x, y, 165, 11, Hue.moss); rose(x, y, 6.5, mix[k]) }
        case ("gate", _):
            for x in [10, 30, w - 36, w - 16] as [CGFloat] { wood(blob([(x - 6, h - 3), (x - 6, 42), (x, 32), (x + 6, 42), (x + 6, h - 3)], tension: 0.2), d.trim, grain: 0) }; for y in [60, 94] as [CGFloat] { wood(box(0, y, 42, 7, 2), d.trim, grain: 0); wood(box(w - 46, y, 46, 7, 2), d.trim, grain: 0) }
            for x in [50, w - 58] as [CGFloat] { wood(box(x, 20, 11, h - 23, 2), d.trim, grain: 0); shape(oval(x + 5.5, 16, 7, 7), d.paint) }
            for i in 0..<4 { let x = 72 + CGFloat(i) * 14; wood(blob([(x - 5, h - 6), (x - 5, 50 - sin(CGFloat(i) / 3 * .pi) * 10), (x, 40 - sin(CGFloat(i) / 3 * .pi) * 10), (x + 5, 50 - sin(CGFloat(i) / 3 * .pi) * 10), (x + 5, h - 6)], tension: 0.2), d.paint.light, grain: 0) }; for y in [62, 98] as [CGFloat] { wood(box(64, y, 57, 6, 2), d.paint, grain: 0) }; dot(114, 82, 3.4, Hue.brass)
            for (x, y) in [(52, 34), (60, 50), (132, 28), (138, 46), (54, 70)] as [(CGFloat, CGFloat)] { leafAt(x, y, 20, 12); rose(x, y, 6, Hue.white) }

        case ("birdbath", 1): // a teacup for birds
            shape(blob([(20, 92), (25, 76), (51, 76), (56, 92)], tension: 0.25), Hue.slate.light); shape(oval(38, 92, 22, 3), Hue.slate.light, shade: 0)
            shape(oval(38, 74, 36, 7), d.paint.light, shade: 0.14); shape(oval(38, 72.5, 20, 3.4), d.paint, shade: 0, line: 0.6); hoop(70, 51, 8, 9, 6, d.paint)
            shape(blob([(4, 36), (72, 36), (69, 54), (57, 69), (46, 73), (30, 73), (19, 69), (7, 54)], tension: 0.5), d.paint) {
                paint(blob([(-4, 45), (38, 51), (80, 45), (80, 56), (38, 62), (-4, 56)], tension: 0.6), Hue.cream)
                for k in -3...3 { let u = CGFloat(k) / 3; heartCut(38 + u * 26, 56.5 - u * u * 3, 3.1, d.paint) }
            }
            pool(38, 36, 34, 7.6, d.paint.light); line([(24, 40), (31, 41.5), (38, 40.5)], 0.6, Hue.white); bird(24, 26, 1, Hue.terracotta); bird(54, 28, -1, Hue.sea)
        case ("birdbath", 2): // two bowls and a bit of splashing
            shape(blob([(16, 92), (24, 80), (54, 80), (62, 92)], tension: 0.3), Hue.slate.light); shape(blob([(31, 60), (47, 60), (50, 82), (28, 82)], tension: 0.4), Hue.slate.light)
            shape(scallopBowl(39, 46, 39, 20), d.paint); for k in -3...3 { line([(39 + CGFloat(k) * 10.5, 54 - abs(CGFloat(k))), (39 + CGFloat(k) * 4, 63)], 0.6, d.paint.deep) }; pool(39, 46, 39, 8.6, d.paint.light)
            shape(blob([(35, 22), (43, 22), (45, 47), (33, 47)], tension: 0.4), Hue.slate.light, line: 0.9)
            let pen = ink; ink = Hue.sea // water gets a blue line
            for s in [-1, 1] as [CGFloat] { for (a, b, foot) in [(19, 25, 47), (10, 13, 50)] as [(CGFloat, CGFloat, CGFloat)] { tube([(39 + s * a, 17), (39 + s * b, 25), (39 + s * (b + 1), foot)], 4, Hue.sky, line: 0.45); line([(39 + s * b, 27), (39 + s * (b + 1), foot - 5)], 0.6, Hue.white); shape(oval(39 + s * (b + 1), foot, 5, 1.8), Hue.white, shade: 0, line: 0.45) } }
            for (x, y) in [(9, 36), (17, 41), (69, 37), (30, 38), (48, 37)] as [(CGFloat, CGFloat)] { dot(x, y, 1.3, Hue.sea.mixed(Hue.sky, 0.4)) }
            ink = pen
            shape(scallopBowl(39, 15, 22, 12), d.paint.light); pool(39, 15, 22, 5.2, d.paint.light)
            tube([(39, 16), (39, 8)], 4, Hue.slate.light, line: 0.8); bird(38, 3, 1, Hue.terracotta); moved(61, 41, scale: 0.9, flip: true) { bird(0, 0, 1, Hue.sea) }
        case ("birdbath", _):
            shape(blob([(w / 2 - 20, h - 2), (w / 2 - 12, h - 14), (w / 2 + 12, h - 14), (w / 2 + 20, h - 2)], tension: 0.3), Hue.slate.light); shape(blob([(w / 2 - 7, 48), (w / 2 + 7, 48), (w / 2 + 10, h - 12), (w / 2 - 10, h - 12)], tension: 0.4), Hue.slate.light)
            shape(blob([(3, 38), (w - 3, 38), (w - 16, 54), (w / 2, 58), (16, 54)]), d.paint); shape(oval(w / 2, 38, w / 2 - 3, 8), Hue.sky, shade: 0); bird(24, 28, 1, Hue.terracotta); bird(56, 30, -1, Hue.sea)

        case ("swing", 3): // a house in the tree
            for (x, y, k) in [(150, 26, 1), (200, 60, 0.85), (118, 34, 1.15), (186, 96, 0.8)] as [(CGFloat, CGFloat, CGFloat)] { bush(x, y, k, Hue.leaf) {} }
            shape(blob([(90, 279), (105, 256), (109, 200), (103, 150), (98, 110), (106, 60), (138, 60), (130, 110), (134, 150), (138, 200), (138, 256), (152, 279), (121, 273)], tension: 0.5), Hue.bark)
            tube([(116, 120), (70, 92), (30, 84)], 13, Hue.bark); tube([(122, 168), (160, 140), (186, 124)], 11, Hue.bark)
            for (y, i) in stride(from: CGFloat(134), to: 270, by: 17).enumerated().map({ ($1, $0) }) { tube([(191 + CGFloat(i % 2), y), (211, y + 1)], 4, d.paint.light, line: 0.8) }; for x in [191, 211] as [CGFloat] { line([(x, 122), (x + 1, 200), (x, 270)], 1.1, Hue.sand.deep) }
            wood(box(120, 64, 84, 54, 2), d.paint.light, grain: 0); for y in [75, 86, 97, 108] as [CGFloat] { line([(121, y), (203, y)], 0.5, d.paint.deep) }
            shape(archway(130, 80, 24, 38), d.paint, shade: 0.1); dot(149, 101, 1.8, Hue.brass); glow(180, 88, 24, Hue.sunshine, 0.7); shape(oval(180, 88, 12, 12), Hue.sunshine, shade: 0); line([(180, 76), (180, 100)], 0.8); line([(168, 88), (192, 88)], 0.8)
            shape(poly([(106, 70), (160, 22), (218, 70)]), d.paint, shade: 0.1) { for r in 0..<5 { for c in 0..<13 { outline(oval(100 + CGFloat(c) * 10 + CGFloat(r % 2) * 5, 28 + CGFloat(r) * 10, 5.2, 6), 0.45, d.paint.deep) } } }; heartCut(161, 54, 6, d.trim)
            line([(160, 24), (160, 2)], 1.1); shape(poly([(161, 2), (180, 8), (161, 14)]), d.paint.light, shade: 0, line: 0.9)
            wood(box(104, 116, 112, 8, 2), Hue.wood, grain: 1)
            for (x, y, k) in [(58, 58, 1.15), (100, 62, 0.72), (216, 118, 0.42)] as [(CGFloat, CGFloat, CGFloat)] { bush(x, y, k, Hue.leaf) {} }; for (x, y) in [(40, 48), (74, 66), (62, 34), (100, 58)] as [(CGFloat, CGFloat)] { berry(x, y, 6) }
            swingSeat(sway, d.paint)
        case ("swing", 1): // under a willow
            willow([(20, 128), (42, 120), (64, 116), (88, 122), (112, 124), (146, 158), (170, 196), (196, 186), (214, 160)], Hue.moss)
            shape(blob([(92, 279), (106, 258), (108, 210), (98, 150), (92, 100), (140, 100), (136, 150), (132, 210), (136, 258), (150, 279), (121, 273)], tension: 0.5), Hue.bark) { for (x, lean) in [(112, -3), (121, 2), (129, 4)] as [(CGFloat, CGFloat)] { line([(x, 140), (x + lean, 190), (x + lean * 0.4, 248)], 0.6, Hue.bark.deep) } }
            tube([(112, 136), (76, 104), (30, 88)], 12, Hue.bark); tube([(124, 138), (158, 108), (196, 96)], 12, Hue.bark)
            swingSeat(sway, d.paint)
            willow([(8, 120), (31, 112), (53, 106), (75, 102), (97, 112), (119, 104), (139, 130), (160, 170), (184, 214), (207, 182), (224, 142)], Hue.leaf)
            willow([(44, 70), (64, 82), (86, 72), (108, 88), (130, 76), (152, 98), (174, 84), (194, 66)], Hue.leaf.mixed(Hue.cream, 0.2), shoulder: 44)
        case ("swing", 2): // in blossom, in any colour she likes
            let bloom = d.paint.light.mixed(Hue.white, 0.2)
            shape(blob([(88, 279), (104, 258), (108, 222), (96, 176), (104, 124), (112, 60), (136, 60), (132, 124), (124, 176), (134, 222), (134, 258), (148, 279), (119, 273)], tension: 0.5), Hue.bark)
            tube([(112, 154), (76, 108), (30, 90)], 12, Hue.bark); tube([(116, 162), (148, 122), (192, 102)], 12, Hue.bark)
            swingSeat(sway, d.paint)
            for x in [42, 72] as [CGFloat] { for (i, t) in [0.24, 0.44, 0.64, 0.84].enumerated() { let at = (x + sway * CGFloat(t), 90 + 144 * CGFloat(t)); leafAt(at.0, at.1, i.isMultiple(of: 2) ? 30 : 150, 9); flower(at.0, at.1, 6, (i + Int(x)).isMultiple(of: 2) ? Hue.white : d.paint, petals: 5) } }
            for list in [[(86, 42, 24), (120, 27, 35), (158, 40, 26)], [(20, 78, 21), (48, 62, 31), (82, 74, 26), (102, 87, 15)], [(152, 92, 19), (184, 76, 31), (212, 90, 19)]] as [[(CGFloat, CGFloat, CGFloat)]] { shape(puffs(list), bloom, shade: 0.12) }
            for (i, (x, y, r)) in ([(84, 40, 7), (101, 22, 8), (119, 10, 6), (123, 33, 9), (142, 20, 8), (161, 40, 7), (143, 47, 5), (17, 80, 7), (32, 57, 8), (39, 78, 6), (54, 45, 6), (58, 68, 9), (78, 62, 7), (84, 84, 7), (101, 84, 5), (152, 93, 7), (168, 70, 8), (180, 90, 6), (190, 58, 6), (195, 78, 9), (213, 91, 6)] as [(CGFloat, CGFloat, CGFloat)]).enumerated() { flower(x, y, r, i.isMultiple(of: 2) ? Hue.white : d.paint, petals: 5) }
            for (x, y, a) in [(96, 138, 20), (152, 148, -30), (186, 134, 40), (170, 184, 10), (22, 136, -20), (14, 196, 35), (206, 176, -25), (190, 222, 5), (156, 240, 30), (62, 272, -10), (82, 264, 15), (40, 266, 8), (164, 274, -12), (184, 262, 14), (204, 272, 0)] as [(CGFloat, CGFloat, CGFloat)] { rotated(a, x, y) { shape(oval(x, y, 4.4, 2.8), bloom, shade: 0, line: 0.5) } }
        case ("swing", _):
            tube([(118, h - 2), (122, 180), (112, 110), (134, 60)], 30, Hue.bark); tube([(116, 120), (70, 92), (30, 84)], 13, Hue.bark)
            for (x, y, k) in [(60, 60, 1.2), (172, 70, 1.15), (116, 40, 1.35), (112, 84, 0.9)] as [(CGFloat, CGFloat, CGFloat)] { bush(x, y, k, Hue.leaf) {} }; for (x, y) in [(50, 60), (96, 26), (150, 50), (186, 82), (120, 76)] as [(CGFloat, CGFloat)] { berry(x, y, 6) }
            let s = [-5, 0, 5][frame % 3] as CGFloat; for x in [42, 72] as [CGFloat] { line([(x, 90), (x + s, h - 46)], 1.1, Hue.sand.deep) }; wood(box(34 + s, h - 48, 46, 8, 2), d.paint, grain: 0)

        case ("gbench", 1): // a love seat
            for x in [16, w - 16] as [CGFloat] { tube([(x, 66), (x + (x < 60 ? -4 : 4), 76), (x + (x < 60 ? 2 : -2), 89)], 5, d.paint) }; tube([(16, 80), (68, 72), (w - 16, 80)], 3.4, d.paint, line: 0.8)
            tube([(10, 60), (6, 30), (22, 4), (50, 4), (68, 26), (86, 4), (w - 22, 4), (w - 6, 30), (w - 10, 60)], 6, d.paint)
            for x in [22, 36, 50, 86, 100, 114] as [CGFloat] { tube([(x, x == 36 || x == 100 ? 7 : 11), (x, 58)], 3.4, d.paint, line: 0.7) }; tube([(68, 28), (68, 58)], 3.4, d.paint, line: 0.7); shape(blob([(68, 52), (54, 38), (57, 29), (64, 28), (68, 33), (72, 28), (79, 29), (82, 38)], tension: 0.7), d.paint.light, shade: 0.08)
            cloth(blob([(10, 54), (40, 52), (68, 55), (96, 52), (w - 10, 54), (w - 9, 63), (9, 63)], tension: 0.4), fab, scale: 1); wood(box(6, 61, w - 12, 9, 4), d.paint, grain: 0)
            mirrored(w) { tube([(10, 62), (1, 54), (2, 42), (14, 40)], 5, d.paint) }
            cloth(blob([(17, 36), (36, 33), (40, 54), (19, 56)], tension: 0.6), fab.insideOut, scale: 0.8); cloth(blob([(100, 33), (119, 36), (117, 56), (96, 54)], tension: 0.6), fab.insideOut, scale: 0.8)
        case ("gbench", 2): // all the way round a little tree
            tube([(68, 60), (67, 36), (68, 10)], 12, Hue.bark)
            shape(puffs([(28, 17, 14), (50, 8, 18), (80, 9, 19), (106, 18, 15)]), Hue.leaf, shade: 0.12) { for i in 0..<12 { let x = 20 + CGFloat(i * 37 % 94), y = 2 + CGFloat(i * 17 % 24); line([(x - 4, y), (x, y - 3), (x + 4, y)], 0.55, Hue.leaf.deep) } }
            for (i, (x, y, r)) in ([(27, 16, 6), (42, 5, 7), (54, 16, 6), (66, 4, 5.5), (80, 12, 8), (95, 3, 5.5), (108, 18, 7)] as [(CGFloat, CGFloat, CGFloat)]).enumerated() { flower(x, y, r, mix[i % 3], petals: 5) }
            for x in [12, 46, 90, w - 12] as [CGFloat] { wood(box(x - 4, 66, 8, x < 20 || x > 110 ? 18 : 24, 2), wd.shade, grain: 0) }
            shape(oval(68, 64, 65, 13), d.paint.shade, shade: 0); shape(oval(68, 60, 65, 13), d.paint, shade: 0.06) { for k in 0..<20 { let a = CGFloat(k) * .pi / 10 + 0.1; line([(68 + cos(a) * 17, 60 + sin(a) * 3.4), (68 + cos(a) * 66, 60 + sin(a) * 13.4)], 0.6, d.paint.deep) } }
            for k in 0..<9 { let t = CGFloat(k) / 8, x = 68 - cos(t * .pi) * 29; wood(box(x - 3.4, 33 + sin(t * .pi) * 4, 6.8, 25 + sin(t * .pi) * 2, 2), d.paint.light, grain: 0) }; tube([(38, 33), (50, 37.5), (68, 39), (86, 37.5), (98, 33)], 6, d.paint)
            for (x, f) in [(24, fab), (w - 24, fab.insideOut)] as [(CGFloat, Fabric)] { cloth(blob([(x - 17, 60), (x - 11, 53), (x + 11, 53), (x + 17, 60), (x + 11, 67), (x - 11, 67)], tension: 0.6), f, scale: 0.8) }
        case ("gbench", _):
            for x in [14, w - 22] as [CGFloat] { wood(box(x, 10, 8, h - 12, 2), wd.shade, grain: 0) }; for y in [12, 27, 42] as [CGFloat] { wood(box(8, y, w - 16, 10, 3), d.paint, grain: 1) }; wood(box(4, 58, w - 8, 11, 3), d.paint, grain: 1); for x in [2, w - 14] as [CGFloat] { wood(box(x, 42, 12, 6, 2), wd, grain: 0) }; cloth(blob([(18, 36), (44, 33), (48, 58), (20, 60)], tension: 0.6), fab, scale: 0.9)

        case ("longtable", 1): // planks, trestles and three runners
            for x in [36, w - 36] as [CGFloat] { tube([(x - 18, 76), (x + 18, 120)], 8, wd.shade); tube([(x + 18, 76), (x - 18, 120)], 8, wd.shade) }
            wood(box(4, 51, w - 8, 18, 4), wd.light, grain: 3); wood(box(1, 65, w - 2, 11, 4), wd, grain: 1)
            for x in [84, 150, 216] as [CGFloat] { cloth(poly([(x - 19, 51), (x + 19, 51), (x + 21, 66), (x + 21, 82), (x, 92), (x - 21, 82), (x - 21, 66)]), fab, scale: 1.1, shade: 0.06); line([(x - 20, 66), (x, 67), (x + 20, 66)], 0.5, fab.base.deep); line([(x - 18, 79), (x, 87.5), (x + 18, 79)], 1.2, d.trim, smooth: false) }
            for x in [36, 117, 183, w - 36] as [CGFloat] { shape(oval(x, 59, 12.5, 4.2), Hue.cream, shade: 0, line: 0.7); outline(oval(x, 59, 7.5, 2.3), 0.4) }
            for (x, lean) in [(86, -6), (w - 96, 6)] as [(CGFloat, CGFloat)] { wood(poly([(x, 108), (x + 10, 108), (x + 7 + lean, 122), (x + 1 + lean, 122)]), wd.shade, grain: 0) }; wood(box(64, 101, w - 128, 9, 4), wd.light, grain: 1)
            for (x, f) in [(80, fab.insideOut), (130, fab), (180, fab.insideOut)] as [(CGFloat, Fabric)] { cloth(box(x, 96, 40, 8, 4), f, scale: 0.8) }
        case ("longtable", 2): // laid for an occasion
            for i in 0..<6 { let x = 30 + CGFloat(i) * 48; wood(box(x - 13, 34, 4, 30, 1), wd.shade, grain: 0); wood(box(x + 9, 34, 4, 30, 1), wd.shade, grain: 0); shape(oval(x, 32, 16, 15), wd); cloth(oval(x, 32, 11.5, 10.5), i.isMultiple(of: 2) ? fab : fab.insideOut, scale: 0.8, shade: 0.06, line: 0.8) }
            cloth(hem(12, w - 12, 58, 114, 12, 4), fab, scale: 1.4, shade: 0.05); for k in 1..<12 { let x = 12 + CGFloat(k) * 23; line([(x, 84), (x + (k.isMultiple(of: 2) ? 2 : -2), 114)], 0.6, fab.base.deep) }
            let over = path { q in q.move(to: CGPoint(x: 8, y: 55)); q.addLine(to: CGPoint(x: w - 8, y: 55)); q.addLine(to: CGPoint(x: w - 8, y: 70)); for k in 0..<5 { let x = w - 8 - CGFloat(k) * 56.8; q.addQuadCurve(to: CGPoint(x: x - 56.8, y: 70), control: CGPoint(x: x - 28.4, y: 104)) }; q.closeSubpath() }
            shape(over, d.trim, shade: 0.05) { for k in 0..<5 { let x = 36.4 + CGFloat(k) * 56.8; for dy in [0, 6] as [CGFloat] { line([(x - 24, 70 + dy * 0.4), (x, 81 + dy), (x + 24, 70 + dy * 0.4)], 0.5, d.trim.deep.alpha(0.5)) } } }
            for k in 0...5 { bow(8 + CGFloat(k) * 56.8, 71, 8, fab.base) }; for x in stride(from: CGFloat(34), to: w - 20, by: 46) { shape(oval(x, 60, 13, 4), Hue.white, shade: 0, line: 0.7) }
        case ("longtable", _):
            for x in stride(from: CGFloat(30), to: w - 20, by: 48) { moved(x, 74, scale: 1) { wood(box(-11, -48, 5, 46, 2), wd.shade, grain: 0); wood(box(7, -48, 5, 46, 2), wd.shade, grain: 0); for y in [-44, -34] as [CGFloat] { wood(box(-8, y, 18, 5, 2), wd, grain: 0) } } }
            for x in [26, w / 2 - 4, w - 34] as [CGFloat] { wood(box(x, 74, 9, h - 76, 1), wd.shade, grain: 0) }
            wood(box(6, 58, w - 12, 14, 4), wd, grain: 2); cloth(blob([(10, 55), (w - 10, 55), (w - 12, 82)] + stride(from: w - 24, to: 12, by: -24).enumerated().map { i, x in (x, i.isMultiple(of: 2) ? 92 : 80) } + [(12, 82)], tension: 0.5), fab, scale: 1.3)
            for x in stride(from: CGFloat(34), to: w - 20, by: 46) { shape(oval(x, 59, 13, 4), Hue.cream, shade: 0, line: 0.7) }

        case ("feast", 1): // bread, honey and half the garden
            for x in [-2, w + 2] as [CGFloat] { tube([(x, h - 3), (x, 66)], 4.5, d.paint); shape(oval(x, 63, 5, 5), d.trim, shade: 0.1, line: 0.8) }
            garland(d, mix); serve(w / 2 - 44, 0.88, 92) { self.festiveBread(fab) }; serve(50, 0.44, 82) { self.bakeItem(6) }; serve(84, 0.34, 88) { self.berryItem(4) }; serve(w / 2 + 48, 0.5, 82) { self.clayItem(5) }; serve(w - 92, 0.46, 80) { self.berryItem(5) }
            moved(-2, h - 46, scale: 0.46) { bloomItem(5) }; moved(w - 48, h - 46, scale: 0.46) { bloomItem(5) }
        case ("feast", 2): // the big one
            balloonCloud(mix + [d.paint.light]); serve(w / 2 - 47, 0.94, 96) { self.towerCake(d) }
            serve(40, 0.44, 82) { self.bakeItem(6) }; serve(82, 0.46, 84) { self.clayItem(6) }; serve(w / 2 + 46, 0.5, 95) { self.bloomItem(4) }; serve(w - 88, 0.44, 80) { self.berryItem(5) }
            gift(28, h - 3, 40, 30, fab, d.paint, tied: false); gift(25, h - 33, 26, 20, fab.insideOut, d.paint); gift(w - 32, h - 3, 38, 38, fab.insideOut, d.paint)
        case ("feast", _):
            flags([(6, 20), (w / 2, 52), (w - 6, 20)], 12, 1.2, [Hue.terracotta, Hue.honey, d.paint, fab.base, Hue.sage]); for (x, y, t) in [(20, 44, Hue.terracotta), (38, 30, d.paint), (w - 24, 40, Hue.honey), (w - 42, 28, fab.base)] as [(CGFloat, CGFloat, Tone)] { line([(x, y + 18), (x + 3, y + 70)], 0.8); shape(blob([(x, y - 20), (x + 15, y - 8), (x + 13, y + 8), (x, y + 18), (x - 13, y + 8), (x - 15, y - 8)]), t) { paint(oval(x - 6, y - 8, 3, 5), t.light) } }
            serve(w / 2 - 38, 0.76, 98) { bakeItem(8) }; serve(46, 0.44, 82) { bakeItem(6) }; serve(w - 92, 0.44, 80) { berryItem(5) }; serve(w / 2 + 34, 0.5, 95) { bloomItem(4) }; serve(w / 2 - 84, 0.46, 84) { clayItem(6) }
            present(w - 30, h - 3, 36, 30, d.paint, d.trim); present(26, h - 3, 32, 36, fab.base, Hue.honey)
        default: break
        }

        /// Everything on the table stands on the same line.
        func serve(_ x: CGFloat, _ k: CGFloat, _ foot: CGFloat, _ draw: () -> Void) { moved(x, 193 - foot * k, scale: k, draw) }
    }

    // MARK: Parts

    /// Two ropes and a plank. Somebody stands on it, so it hangs at the same height in every tree.
    private func swingSeat(_ sway: CGFloat, _ t: Tone) {
        for x in [42, 72] as [CGFloat] { line([(x, 90), (x + sway, 234)], 1.1, Hue.sand.deep) }; wood(box(32 + sway, 232, 50, 9, 4), t, grain: 0)
    }

    /// One layer of a willow's crown, from the top down to the tips of its branches. The sides start hanging at `shoulder`.
    private func willow(_ tips: [(CGFloat, CGFloat)], _ t: Tone, shoulder: CGFloat = 96) {
        let gaps = zip(tips, tips.dropFirst()).map { a, b in let y = min(a.1, b.1); return ((a.0 + b.0) / 2, y - 12 - max(0, y - shoulder) * 0.35) }
        let first = tips[0].0, last = tips[tips.count - 1].0
        shape(path { p in
            p.move(to: CGPoint(x: first - 8, y: shoulder))
            for (i, tip) in tips.enumerated() {
                let left = i == 0 ? (first - 8, shoulder) : gaps[i - 1], right = i == gaps.count ? (last + 8, shoulder) : gaps[i]
                p.addCurve(to: CGPoint(x: tip.0, y: tip.1), control1: CGPoint(x: left.0 - 2, y: left.1 + (tip.1 - left.1) * 0.6), control2: CGPoint(x: tip.0 - 5, y: tip.1 - 8))
                p.addCurve(to: CGPoint(x: right.0, y: right.1), control1: CGPoint(x: tip.0 + 5, y: tip.1 - 8), control2: CGPoint(x: right.0 + 2, y: right.1 + (tip.1 - right.1) * 0.6))
            }
            p.addCurve(to: CGPoint(x: 116, y: 2), control1: CGPoint(x: last + 12, y: shoulder * 0.42), control2: CGPoint(x: 116 + (last - 116) * 0.55, y: 0))
            p.addCurve(to: CGPoint(x: first - 8, y: shoulder), control1: CGPoint(x: 116 - (116 - first) * 0.55, y: 0), control2: CGPoint(x: first - 14, y: shoulder * 0.42))
            p.closeSubpath()
        }, t, shade: 0.1) {
            for (x, y) in gaps { line([(x, y), (x + (116 - x) * 0.08, y * 0.62 + 7), (x + (116 - x) * 0.5, 17)], 0.7, t.deep) }
            for (x, y) in tips { line([(x, y - 11), (x + (116 - x) * 0.04, y * 0.8 - 8)], 0.6, t.deep) }
        }
    }

    private func paperStar(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        glow(x, y, r * 2.1, Hue.sunshine, 0.55); star(x, y, r, t, line: 1)
        for i in 0..<5 { let a = CGFloat(i) * 2 * .pi / 5 - .pi / 2, b = a + .pi / 5; paint(poly([(x, y), (x + cos(a) * r * 0.92, y + sin(a) * r * 0.92), (x + cos(b) * r * 0.48, y + sin(b) * r * 0.48)]), t.deep.alpha(0.3)); line([(x, y), (x + cos(a) * r * 0.9, y + sin(a) * r * 0.9)], 0.5, t.deep) }
        glow(x, y, r * 0.75, Hue.sunshine, 0.75)
    }

    private func jamJar(_ x: CGFloat, _ y: CGFloat, _ f: Fabric, _ band: Tone) {
        for s in [-1, 1] as [CGFloat] { line([(x, y), (x + s * 11, y + 16)], 0.6) }; glow(x, y + 32, 36, Hue.sunshine, 0.6)
        shape(blob([(x - 10, y + 16), (x + 10, y + 16), (x + 14, y + 23), (x + 13, y + 46), (x - 13, y + 46), (x - 14, y + 23)], tension: 0.4), Tone(0xDCEDEA, 0.78), shade: 0)
        shape(box(x - 6, y + 34, 12, 11, 2), Hue.cream, shade: 0.12, line: 0.7); flame(x, y + 29, 0.62); line([(x - 10, y + 24), (x - 10.5, y + 38)], 1, Hue.white)
        cloth(hem(x - 12, x + 12, y + 11, y + 17, 4, 3), f, scale: 0.5, shade: 0.06, line: 0.8); tube([(x - 10, y + 17), (x + 10, y + 17)], 2.6, band, line: 0.5)
    }

    /// Tall and a little crooked, with the biggest flowers at the bottom and buds at the top.
    private func mallow(_ x: CGFloat, _ top: CGFloat, _ ground: CGFloat, _ t: Tone) {
        let lean: CGFloat = Int(x).isMultiple(of: 4) ? 3 : -3, high = ground - 12 - top
        line([(x, ground), (x + lean * 0.3, (top + ground) / 2), (x + lean, top)], 1.5, Hue.moss); leafAt(x, ground - 8, -35, 16); leafAt(x, ground - 4, -145, 16, Hue.moss)
        for (dx, dy, r) in [(0, 0, 2.6), (-3.2, 6.5, 3), (3, 9.5, 3.2)] as [(CGFloat, CGFloat, CGFloat)] { shape(oval(x + lean + dx, top + dy - r * 0.7, r * 0.8, r), t, shade: 0, line: 0.6); shape(oval(x + lean + dx, top + dy + r * 0.3, r, r * 0.9), Hue.leaf, shade: 0, line: 0.6) }
        for (i, (k, r)) in ([(0.64, 6.5), (0.4, 8.5), (0.14, 10)] as [(CGFloat, CGFloat)]).enumerated() { flower(x + lean * k + (i.isMultiple(of: 2) ? 4 : -4), ground - 12 - high * k, r, t, petals: 5, heart: t.deep) }
    }

    /// Withies woven round a row of stakes. The weave has to show on dark wood too.
    private func wattle(_ x0: CGFloat, _ x1: CGFloat, _ top: CGFloat, _ bottom: CGFloat, _ gap: CGFloat, _ t: Tone, up: CGFloat) {
        let n = max(1, Int((x1 - x0) / gap)), d = (x1 - x0) / CGFloat(n), rows = Int((bottom - top) / 6.8), k = (bottom - top) / CGFloat(rows), withy = inkOn(t) == ink ? t : t.mixed(t.light, 0.35)
        paint(box(x0, top + 1, x1 - x0, bottom - top - 2, 2), t.deep)
        for c in 0...n { wood(box(x0 + CGFloat(c) * d - 3, top - up + (c.isMultiple(of: 2) ? 0 : 4), 6, bottom - top + up - (c.isMultiple(of: 2) ? 0 : 4), 2.5), t.shade, grain: 0) }
        for r in 0..<rows { for c in 0...n where (r + c).isMultiple(of: 2) {
            let x = x0 + CGFloat(c) * d, y = top + (CGFloat(r) + 0.5) * k, a = max(x - d, x0 - 5), b = min(x + d, x1 + 5)
            shape(blob([(a, y), (x - d * 0.4, y - k * 0.56), (x + d * 0.4, y - k * 0.56), (b, y), (x + d * 0.4, y + k * 0.56), (x - d * 0.4, y + k * 0.56)], tension: 0.6), [withy, withy.mixed(withy.light, 0.5), withy.mixed(withy.shade, 0.4)][(r * 2 + c) % 3], shade: 0.1, line: 0.8)
        } }
    }

    /// A bedstead that went outside and was planted. 160 wide.
    private func flowerBed(_ d: Finish.Dress, _ mix: [Tone]) {
        tube([(6, 72), (5, 18), (20, 0), (36, 18), (36, 56)], 5, d.paint); for x in [15, 26] as [CGFloat] { tube([(x, x < 20 ? 6 : 7), (x, 40)], 3, d.paint, line: 0.7) }; for x in [5, 36] as [CGFloat] { dot(x, 16, 4, Hue.brass); outline(oval(x, 16, 4, 4), 0.7) }
        shape(blob([(12, 44), (40, 30), (90, 26), (140, 34), (148, 50), (146, 64), (10, 64)], tension: 0.5), Hue.moss, shade: 0.1)
        cloth(blob([(10, 38), (24, 27), (44, 30), (47, 44), (32, 50), (11, 49)], tension: 0.6), d.fabric.insideOut, scale: 0.8)
        for r in 0..<3 { for c in 0..<8 { let x = 54 + CGFloat(c) * 12 + (r == 1 ? 6 : 0); if x < 146 { flower(x, 31 + CGFloat(r) * 10 + CGFloat((c * 5 + r * 3) % 3) * 1.4 + abs(x - 95) * 0.05, 7.8, mix[(c + r) % 3], petals: 6) } } }
        wood(box(6, 59, 146, 10, 3), d.wood, grain: 1); tube([(138, 72), (137, 38), (146, 26), (154, 38), (154, 72)], 5, d.paint); dot(146, 26, 4, Hue.brass); outline(oval(146, 26, 4, 4), 0.7)
    }

    private func cabbage(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        for s in [-1, 1] as [CGFloat] { shape(oval(x + s * r * 0.62, y + r * 0.25, r * 0.6, r * 0.62), Hue.moss.light.mixed(Hue.leaf, 0.5), shade: 0.1, line: 0.8) }
        shape(oval(x, y, r * 0.82, r * 0.8), Hue.leaf, shade: 0.12, line: 0.9); line([(x - r * 0.5, y + r * 0.1), (x, y - r * 0.5), (x + r * 0.5, y + r * 0.1)], 0.6, Hue.moss.deep); line([(x, y - r * 0.5), (x, y + r * 0.6)], 0.5, Hue.moss.deep)
    }

    private func carrot(_ x: CGFloat, _ y: CGFloat) {
        for a in [-125, -90, -55] as [CGFloat] { leafAt(x, y - 3, a, 13, Hue.moss) }; shape(oval(x, y, 4.8, 4.4), Hue.apricot.mixed(Hue.terracotta, 0.4), shade: 0, line: 0.7)
    }

    /// Standing on `y` plus its radius.
    private func pumpkin(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        tube([(x, y - r * 0.5), (x + r * 0.1, y - r * 0.95), (x + r * 0.35, y - r * 1.1)], max(3, r * 0.22), Hue.moss, line: 0.8); leafAt(x - r * 0.1, y - r * 0.7, 200, r * 0.8)
        for (dx, rx) in [(-0.62, 0.46), (0.62, 0.46), (-0.3, 0.5), (0.3, 0.5), (0, 0.42)] as [(CGFloat, CGFloat)] { shape(oval(x + dx * r, y, rx * r, r * (0.94 - abs(dx) * 0.28)), t, shade: 0.12, line: 0.85) }
    }

    private func scarecrow(_ x: CGFloat, _ d: Finish.Dress) {
        tube([(x, 94), (x, 24)], 6, d.wood); tube([(x - 42, 35), (x + 42, 33)], 5, d.wood)
        for s in [-1, 1] as [CGFloat] { for k in -2...2 { line([(x + s * 36, 34), (x + s * 47, 34 + CGFloat(k) * 4)], 1, Hue.honey.shade) } }
        for s in [-1, 1] as [CGFloat] { cloth(blob([(x + s * 8, 28), (x + s * 38, 27), (x + s * 40, 43), (x + s * 12, 47)], tension: 0.3), d.fabric, scale: 0.9) }
        cloth(poly([(x - 14, 28), (x + 14, 28), (x + 21, 74), (x + 14, 69), (x + 8, 77), (x, 70), (x - 8, 77), (x - 14, 69), (x - 21, 74)]), d.fabric, scale: 0.9)
        shape(box(x - 13, 52, 11, 11, 1), d.trim, shade: 0, line: 0.7); for y in [40, 49, 60] as [CGFloat] { dot(x + 3, y, 1.8, d.paint) }
        for s in [-1, 1] as [CGFloat] { for k in 0..<3 { line([(x + s * 10, 10), (x + s * (13 + CGFloat(k) * 1.6), 21 - CGFloat(k) * 3)], 1, Hue.honey.shade) } }
        shape(oval(x, 17, 12.5, 12), Hue.oat, shade: 0.1); for s in [-1, 1] as [CGFloat] { dot(x + s * 4.8, 16.4, 1.9); paint(oval(x + s * 8.4, 20.4, 2.8, 1.8), Hue.rose.alpha(0.8)) }
        line([(x - 5, 21.8), (x, 24.6), (x + 5, 21.8)], 0.8); shape(poly([(x - 1.8, 17.8), (x + 1.8, 17.8), (x, 20.8)]), d.paint, shade: 0, line: 0.4)
        tube([(x - 10, 28), (x, 31), (x + 10, 28)], 6, d.paint, line: 0.8)
        shape(blob([(x - 11, 8), (x - 9, -4), (x, -8), (x + 9, -4), (x + 11, 8)], tension: 0.5), Hue.honey, shade: 0.1); paint(box(x - 10.5, 3, 21, 4, 1), d.paint); shape(oval(x, 8, 21, 4.6), Hue.honey, shade: 0.12)
        bird(x - 32, 18, 1, Hue.sea)
    }

    private func sunflower(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        for i in 0..<13 { let a = CGFloat(i) * 360 / 13 + 8; shape(leafPath(x + cos(a * .pi / 180) * r * 0.34, y + sin(a * .pi / 180) * r * 0.34, a, r * 0.68), i.isMultiple(of: 2) ? Hue.sunshine : Hue.honey, shade: 0, line: 0.7) }
        shape(oval(x, y, r * 0.44, r * 0.42), Hue.walnut, shade: 0.1, line: 0.8); for (dx, dy) in [(-0.16, -0.1), (0.14, -0.14), (0, 0.06), (-0.14, 0.18), (0.18, 0.14)] as [(CGFloat, CGFloat)] { dot(x + dx * r, y + dy * r, r * 0.055, Hue.sand) }
    }

    /// Upside down on a stake to dry, as it has always been done.
    private func clayJug(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            outline(oval(13, -13, 6, 8), 2.6, t.shade); outline(oval(13, -13, 7.6, 9.6), 0.7)
            shape(blob([(-7, 2), (7, 2), (6, -5), (14, -15), (11, -26), (0, -29), (-11, -26), (-14, -15), (-6, -5)], tension: 0.5), t); line([(-12, -18), (-6, -15.5), (0, -18), (6, -15.5), (12, -18)], 0.9, t.deep); shape(oval(0, 2.5, 8, 2.2), t.light, shade: 0, line: 0.7)
        }
    }

    /// A shingle: an archway hanging down.
    private func archwayDown(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        path { p in p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x + w, y: y)); p.addLine(to: CGPoint(x: x + w, y: y + h * 0.6)); p.addQuadCurve(to: CGPoint(x: x, y: y + h * 0.6), control: CGPoint(x: x + w / 2, y: y + h * 1.3)); p.closeSubpath() }
    }

    /// Water in a bowl, with the rim all the way round.
    private func pool(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ rim: Tone) { shape(oval(x, y, rx, ry), rim, shade: 0); shape(oval(x, y + ry * 0.16, rx * 0.87, ry * 0.72), Hue.sky, shade: 0, line: 0.7) }

    private func scallopBowl(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ deep: CGFloat) -> CGPath {
        blob([(x - rx, y), (x + rx, y), (x + rx * 0.84, y + deep * 0.5), (x + rx * 0.5, y + deep * 0.9), (x + rx * 0.16, y + deep), (x - rx * 0.16, y + deep), (x - rx * 0.5, y + deep * 0.9), (x - rx * 0.84, y + deep * 0.5)], tension: 0.5)
    }

    /// The bunting from the board, in other colours.
    private func flags(_ pts: [(CGFloat, CGFloat)], _ n: Int, _ k: CGFloat, _ mix: [Tone]) {
        line(pts, 0.9)
        let flat = Rough.flatten(blob(pts, closed: false), step: 2).first?.points ?? []
        for i in 0..<n { let p = flat[min(flat.count - 1, (2 * i + 1) * flat.count / (2 * n))]; shape(poly([(p.x - 6.5 * k, p.y), (p.x + 6.5 * k, p.y), (p.x, p.y + 15 * k)]), mix[i % mix.count], shade: 0.1, line: 0.8) }
    }

    /// Leaves, flowers and paper globes across the table.
    private func garland(_ d: Finish.Dress, _ mix: [Tone]) {
        func at(_ t: CGFloat) -> (CGFloat, CGFloat) { (-2 + 324 * t, 72 + 24 * 4 * t * (1 - t)) }
        line([at(0), at(0.25), at(0.5), at(0.75), at(1)], 1, Hue.moss)
        for i in 1..<40 { let p = at(CGFloat(i) / 40); leafAt(p.0, p.1, i.isMultiple(of: 2) ? 60 : 130, 14, i.isMultiple(of: 3) ? Hue.moss : Hue.leaf); leafAt(p.0, p.1, i.isMultiple(of: 2) ? -50 : -130, 11) }
        for i in 0...10 { let p = at(0.03 + CGFloat(i) * 0.094); flower(p.0, p.1, i.isMultiple(of: 2) ? 11 : 8, mix[i % 3], petals: 6) }
        for (i, t) in [0.16, 0.36, 0.64, 0.84].enumerated() { let p = at(t), y = p.1 + (i == 1 || i == 2 ? 24 : 20); line([p, (p.0, y - 10)], 0.6); shape(oval(p.0, y, 11, 11), mix[(i + 1) % 3], shade: 0.1); for k in [-6, 0, 6] as [CGFloat] { line([(p.0 + k * 0.4, y - 10), (p.0 + k * 1.3, y), (p.0 + k * 0.4, y + 10)], 0.5, mix[(i + 1) % 3].deep) } }
    }

    private func balloonCloud(_ mix: [Tone]) {
        for (x, y) in [(14, 86), (306, 86)] as [(CGFloat, CGFloat)] { for k in [-5, 2, 8] as [CGFloat] { line([(x + k, y), (x + k * 1.6 - 2, y + 30), (x + k, y + 58)], 0.7, mix[0].deep) } }
        for i in 0..<46 {
            let t = CGFloat(i) / 45, x = 10 + 300 * t, y = 90 - 33 * 4 * t * (1 - t) + [-5, 7, 0, 9, -7, 4][i % 6], r = [13, 9, 15, 8, 11, 12][i * 5 % 6] as CGFloat, c = mix[(i * 3 + i / 4) % 4]
            shape(oval(x, y, r * 0.94, r), c, shade: 0.12) { paint(oval(x - r * 0.35, y - r * 0.4, r * 0.18, r * 0.28), c.light) }
        }
    }

    /// A round loaf with a plait and flowers, on an embroidered towel. Canvas 100 × 100, standing at 92.
    private func festiveBread(_ f: Fabric) {
        let crust: Tone = 0xDDA064
        shape(poly([(16, 80), (84, 80), (85, 124), (15, 124)]), Hue.white, shade: 0.06, line: 0.9)
        for (y, t) in [(96, f.base), (119, f.base)] as [(CGFloat, Tone)] { paint(box(16.5, y, 67, 2.6, 0), t) }; for k in 0..<5 { let x = 23.5 + CGFloat(k) * 13.2; paint(poly([(x, 101), (x + 5.6, 108.5), (x, 116), (x - 5.6, 108.5)]), Hue.brick); paint(poly([(x, 105), (x + 2.6, 108.5), (x, 112), (x - 2.6, 108.5)]), f.base); dot(x + 6.6, 102.5, 1.3, Hue.brick); dot(x + 6.6, 114.5, 1.3, Hue.brick) }
        for k in 0..<12 { line([(19 + CGFloat(k) * 5.7, 124), (19 + CGFloat(k) * 5.7, 130)], 0.8, f.base.shade) }
        shape(blob([(10, 84), (12, 60), (28, 44), (50, 40), (72, 44), (88, 60), (90, 84), (50, 90)], tension: 0.6), crust)
        for i in 0..<10 { let x = 12 + CGFloat(i) * 8.4; shape(blob([(x - 5, 76), (x + 1, 69), (x + 8, 72), (x + 5, 80), (x - 2, 82)], tension: 0.8), crust.light, shade: 0.1, line: 0.7) }
        for (x, y) in [(34, 56), (50, 50), (66, 56)] as [(CGFloat, CGFloat)] { flower(x, y, 8.5, 0xF6D9A6, petals: 6, heart: crust) }; for (x, a) in [(42, 60), (58, 120), (24, 150), (76, 30)] as [(CGFloat, CGFloat)] { leafAt(x, 60, a, 9, 0xF0C489) }
    }

    /// Three floors of cake in her colours. Canvas 100 × 100, standing at 96.
    private func towerCake(_ d: Finish.Dress) {
        shape(oval(50, 94, 46, 6), d.paint.light, shade: 0.1)
        for (x, y, wide, t) in [(10, 66, 80, d.fabric.base), (21, 38, 58, d.trim), (32, 13, 36, d.paint)] as [(CGFloat, CGFloat, CGFloat, Tone)] { shape(box(x, y, wide, 28, 4), t); shape(hem(x - 1, x + wide + 1, y - 2, y + 6, Int(wide / 9), 3.4), Hue.white, shade: 0, line: 0.8); for k in 0..<Int(wide / 12) { dot(x + 8 + CGFloat(k) * 12, y + 21, 1.9, Hue.sunshine) } }
        for (x, y, t) in [(26, 64, d.paint), (74, 64, d.paint), (34, 37, d.fabric.base), (66, 37, d.fabric.base)] as [(CGFloat, CGFloat, Tone)] { rose(x, y, 5.4, t) }
        for x in [40, 50, 60] as [CGFloat] { shape(box(x - 1.8, 0, 3.6, 12, 1), Hue.cream, shade: 0, line: 0.7); flame(x, -6, 0.5) }
    }

    /// A present wrapped in cloth.
    private func gift(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ f: Fabric, _ ribbon: Tone, tied: Bool = true) {
        cloth(box(x - w / 2, y - h, w, h, 2), f, scale: 0.8); paint(box(x - 3, y - h, 6, h, 0), ribbon); paint(box(x - w / 2, y - h * 0.58, w, 5, 0), ribbon); outline(box(x - w / 2, y - h, w, h, 2)); if tied { bow(x, y - h - 3, w * 0.28, ribbon) }
    }
}
