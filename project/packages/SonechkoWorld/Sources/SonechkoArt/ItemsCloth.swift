import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Cloth: soft and wide, with a pinked, stitched or fringed edge

    func clothItem(_ tier: Int) {
        let p = own(.cloth)
        switch tier {
        case 1:
            line([(58, 62), (78, 78), (91, 68), (82, 54), (94, 40)], 1.1, Hue.brass)
            shape(wavy(46, 60, 32, 31, 13), p.main, shade: 0.1)
            shape(oval(46, 59, 21.5, 20.5), Hue.white, shade: 0.08, line: 0.6)
            for (x, y) in [(39, 52), (53, 52), (39, 66), (53, 66)] as [(CGFloat, CGFloat)] { dot(x, y, 3) }
            line([(39, 52), (53, 66)], 1.5, Hue.brass)
            line([(53, 52), (39, 66)], 1.5, Hue.brass)
        case 2:
            line([(60, 66), (78, 76), (86, 56), (80, 38), (79, 18)], 1, p.deep)
            shape(blob([(30, 26), (59, 26), (63, 52), (59, 80), (30, 80), (26, 52)], tension: 0.5), p.main) {
                for y in stride(from: CGFloat(26), through: 90, by: 6) { line([(22, y + 3), (67, y - 3)], 0.6, p.deep) }
            }
            for y in [21, 85] as [CGFloat] { shape(box(20, y - 6, 49, 12, 5), Hue.cream, shade: 0.16) }
            line([(78, 91), (81, 10)], 1.5, Hue.slate)
            outline(oval(80.6, 16, 1.8, 4), 0.7)
        case 3:
            line([(20, 80), (12, 85), (18, 91), (10, 95)], 0.9, p.deep)
            rotated(-9, 50, 50) {
                // Left over from something with an armhole. The white triangle is its corner, folded in.
                let scrap = pinked([(11, 16), (90, 14), (91, 86), (9, 88)], 11).subtracting(oval(4, 30, 33, 28)).subtracting(poly([(99, 51), (56, 94), (99, 94)]))
                cloth(scrap, Fabric(p.deep.mixed(PaintBox.toy.main, 0.2), .flowers), scale: 1.6)
                shape(poly([(91, 59), (64, 86), (65, 60)]), Hue.white, shade: 0.1)
            }
            line([(47, 66), (63, 48)], 1.1, Hue.slate)
            shape(oval(64, 46.5, 4.4, 4.4), Hue.brass, shade: 0, line: 0.8)
        case 4:
            let f = Fabric(p.main, .gingham), cord: Tone = 0xE2C48C
            /// One thick fold: round on the left, open on the right.
            func fold(_ y: CGFloat, _ right: CGFloat) {
                cloth(path { c in
                    c.move(to: CGPoint(x: right, y: y)); c.addLine(to: CGPoint(x: 25, y: y))
                    c.addCurve(to: CGPoint(x: 25, y: y + 15.5), control1: CGPoint(x: 7, y: y), control2: CGPoint(x: 7, y: y + 15.5))
                    c.addLine(to: CGPoint(x: right, y: y + 15.5)); c.closeSubpath()
                }, f, scale: 1.1, shade: 0.12)
                line([(21, y + 8), (50, y + 8.4), (right - 1, y + 7.6)], 0.8)
            }
            fold(79, 90); fold(64, 86); fold(49, 89)
            cloth(blob([(19, 49), (24, 40), (36, 24), (92, 21), (89, 36), (87, 49)], tension: 0.25), Fabric(Hue.white, .dots, accent: p.deep), scale: 1.3, shade: 0.06)
            rotated(-24, 60, 34) {
                line([(34, 36), (80, 34)], 1.4, PaintBox.green.deep); leafAt(44, 36, 150, 10, PaintBox.green.main); leafAt(48, 35, -150, 9, PaintBox.green.main)
                for k in 0..<5 { let x = 63 + CGFloat(k) * 5; for s in [-1, 1] as [CGFloat] { shape(oval(x, 34.5 + s * 3, 3.6, 3.1), s < 0 ? PaintBox.bloom.main : PaintBox.bloom.pale, shade: 0, line: 0.6) } }
            }
            for l in [[(61, 22.5), (54, 48), (54, 93)], [(28, 35), (60, 35.5), (90, 32.5)]] as [[(CGFloat, CGFloat)]] { tube(l, 3.6, cord, line: 0.75) }
            for s in [-1, 1] as [CGFloat] { outline(blob([(57, 35), (57 + s * 9, 27), (57 + s * 11, 36)], tension: 0.9), 1.5, cord.deep) }
            shape(oval(57, 35, 3.2, 3), cord, shade: 0, line: 0.8)
        case 5:
            for (x, a) in [(14, 36), (86, -36)] as [(CGFloat, CGFloat)] { tassel(x, 86, a) }
            let pillow = blob([(11, 34), (29, 36), (41, 40), (50, 48), (59, 40), (71, 36), (89, 34), (86, 61), (88, 88), (50, 85), (12, 88), (14, 61)], tension: 0.7)
            shape(pillow, p.main) {
                paint(box(0, 52, 100, 25, 0), Hue.white)
                for y in [52, 77] as [CGFloat] { line([(0, y), (100, y)], 0.6, p.deep) }
                for i in 0..<7 { let x = 10 + CGFloat(i) * 13.4; for (k, t) in [(1, p.deep), (0.45, Hue.white)] as [(CGFloat, Tone)] { paint(poly([(x, 64.5 - 10 * k), (x + 6.6 * k, 64.5), (x, 64.5 + 10 * k), (x - 6.6 * k, 64.5)]), t) } }
            }
            for l in [[(50, 47), (49.4, 50), (50, 53)], [(44, 44), (39, 49)], [(56, 44), (61, 49)]] as [[(CGFloat, CGFloat)]] { line(l, 0.8) }
        case 6:
            // Somebody is under it already.
            let fur: Tone = 0xFBEEDB, tip: Tone = 0xD9B595
            tube([(76, 86), (92, 84), (96, 68), (88, 58)], 8, fur); shape(blob([(93, 64), (95, 57), (87, 53), (83, 58), (87, 63)], tension: 0.7), tip, shade: 0, line: 0.9)
            for i in 0..<13 { let x = 11 + CGFloat(i) * 6; line([(x, 84), (x + (x - 46) * 0.05, 95)], 1.2, Hue.straw.shade) }
            shape(blob([(6, 87), (9, 64), (14, 42), (17, 19), (28, 27), (38, 27), (50, 18), (55, 37), (70, 46), (82, 62), (87, 87), (74, 90), (60, 87), (46, 90), (32, 87), (18, 90)], tension: 0.5), p.main, shade: 0.1) {
                for x in [-2, 23, 48, 73, 98] as [CGFloat] { line([(34 + (x - 34) * 0.4, 14), (38 + (x - 38) * 0.75, 50), (x, 96)], 6, Hue.white.alpha(0.85)) }
                for y in [42, 62, 82] as [CGFloat] { let fold = [(0, y + 4), (24, y - 1), (50, y + 1), (72, y + 8), (100, y + 20)] as [(CGFloat, CGFloat)]; line(fold, 6, Hue.white.alpha(0.6)); line(fold, 1.2, PaintBox.toy.main) }
            }
            for x in [22, 38] as [CGFloat] { shape(oval(x, 90, 7, 5), fur, shade: 0.08, line: 0.95); for d in [-2, 2] as [CGFloat] { line([(x + d, 90), (x + d, 94)], 0.7) } }
        case 7:
            // Half unrolled: a fat roll at the back, the rest comes towards you.
            let red = PaintBox.toy.main
            func at(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) { let w = 34 + v * 12; return (50 - w + u * w * 2, 53 + v * 31) }
            for i in 0..<12 { let u = (CGFloat(i) + 0.5) / 12, e = at(u, 1); line([(e.0, e.1 - 1), (e.0 + (u - 0.5) * 5, e.1 + 7)], 1.4, Hue.straw.shade) }
            shape(poly([at(0, 0), at(1, 0), at(1, 1), at(0, 1)]), p.main, shade: 0.05) {
                func band(_ a: CGFloat, _ b: CGFloat, _ t: Tone) { paint(poly([at(-0.1, a), at(1.1, a), at(1.1, b), at(-0.1, b)]), t) }
                band(0.74, 1, Hue.white)
                paint(poly([at(0, 1)] + (0...16).map { at(CGFloat($0) / 16, $0.isMultiple(of: 2) ? 1 : 0.79) } + [at(1, 1)]), red)
                for v in [0.22, 0.74] as [CGFloat] { line([at(0, v), at(1, v)], 1, red) }
                for (u, r) in [(0.14, 0.07), (0.32, 0.1), (0.5, 0.12), (0.68, 0.1), (0.86, 0.07)] as [(CGFloat, CGFloat)] { for (k, t) in [(1, Hue.white), (0.62, red), (0.28, Hue.brass)] as [(CGFloat, Tone)] { shape(poly([at(u, 0.48 - r * 2.1 * k), at(u + r * k, 0.48), at(u, 0.48 + r * 2.1 * k), at(u - r * k, 0.48)]), t, shade: 0, line: k == 1 ? 0.7 : 0) } }
                paint(poly([at(0, 0), at(1, 0), at(1, 0.17), at(0, 0.17)]), Tone(0xA8615C, 0.45))
            }
            shape(box(12, 28, 76, 30, 13), p.main, shade: 0.2) {
                for x in [20, 69] as [CGFloat] { paint(box(x, 0, 11, 60, 0), Hue.white); for k in 0..<4 { paint(poly([(x + 1.5, 28 + CGFloat(k) * 8), (x + 9.5, 32 + CGFloat(k) * 8), (x + 1.5, 36 + CGFloat(k) * 8)]), red) } }
                for y in [37, 47] as [CGFloat] { line([(12, y), (88, y)], 0.8, p.deep.deep) }
            }
            for x in [12, 88] as [CGFloat] { shape(oval(x, 43, 8, 15), p.pale, shade: 0); outline(oval(x, 43, 5.4, 10.2), 0.8, red); outline(oval(x, 43, 2.8, 5.4), 0.8, red) }
        case 8:
            let quilt = blob([(10, 12), (30, 9), (50, 11), (70, 9), (90, 12), (92, 32), (90, 52), (92, 72), (90, 92), (70, 94), (50, 92), (30, 94), (10, 92), (8, 72), (10, 52), (8, 32)], tension: 0.9)
            shape(quilt, p.deep, shade: 0) {
                let f: [Fabric] = [Fabric(p.deep, .flowers), Fabric(Hue.white, .dots, accent: p.deep), Fabric(p.deep, .dots), Fabric(Hue.straw, .plain), Fabric(p.main, .gingham), Fabric(PaintBox.clay.main, .plain), Fabric(Hue.white, .plain)]
                for (i, k) in [3, 0, 6, 2, 1, 4, 5, 0, 0, 6, 0, 3, 5, 2, 1, 4].enumerated() {
                    let x = 14.5 + CGFloat(i % 4) * 18, y = 16 + CGFloat(i / 4) * 18
                    cloth(box(x, y, 18, 18, 0), f[k], scale: 0.8, shade: 0, line: 0.5)
                    switch i {
                    case 0: star(x + 9, y + 9, 6.5, Hue.white, line: 0.5)
                    case 2, 12: shape(heart(x + 9, y + 9, 6), i == 2 ? p.deep : Hue.white, shade: 0, line: 0.5)
                    case 6: shape(blob([(x + 12, y + 3), (x + 4.5, y + 6), (x + 5, y + 13), (x + 13, y + 15), (x + 8.5, y + 9)], tension: 0.8), Hue.white, shade: 0, line: 0.5)
                    case 9: shape(poly([(x + 4, y + 15), (x + 4, y + 8), (x + 9, y + 3), (x + 14, y + 8), (x + 14, y + 15)]), Hue.brass, shade: 0, line: 0.5)
                    case 11: leafAt(x + 4, y + 13, -42, 13, PaintBox.green.main)
                    default: break
                    }
                }
            }
            shadow(quilt, Hue.white, 0.08)
            outline(quilt)
        case 9: hammock()
        case 10: canopy()
        case 11: tapestry()
        default: storyQuilt()
        }
    }

    /// A cushion with pinched corners.
    private func cushion(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ tilt: CGFloat, _ f: Fabric) {
        rotated(tilt, x, y) { cloth(blob([(x - w, y - h), (x, y - h * 0.82), (x + w, y - h), (x + w * 0.88, y), (x + w, y + h), (x, y + h * 0.82), (x - w, y + h), (x - w * 0.88, y)], tension: 0.6), f, scale: 0.9) }
    }

    private func hammock() {
        let p = own(.cloth)
        /// From one end of the hammock to the other, hanging `sag` deep in the middle.
        func sling(_ sag: CGFloat, _ round: CGFloat = 0.75) -> [(CGFloat, CGFloat)] { (0...12).map { let t = CGFloat($0) / 12; return (12 + t * 76, 37 + sag * pow(sin(t * .pi), round)) } }
        for (x, lean) in [(8.6, -1), (91.4, 1)] as [(CGFloat, CGFloat)] {
            wood(poly([(x - 2.6 + lean, 22), (x + 2.6 + lean, 22), (x + 2.6, 94), (x - 2.6, 94)]), PaintBox.wood.main, grain: 0)
            tube([(x - 3 + lean * 0.8, 32), (x + 3 + lean * 0.8, 33)], 4, Hue.straw, line: 0.8)
        }
        for s in [-1, 1] as [CGFloat] { line([(50 + s * 41, 33), (50 + s * 36, 40)], 2, Hue.straw.deep) }
        shape(blob(sling(7) + sling(24).reversed(), tension: 0.4), p.deep, shade: 0)
        cushion(36, 43, 16, 13, -14, Fabric(Hue.white, .dots, accent: p.deep))
        cushion(62, 47, 10.5, 9, 13, Fabric(PaintBox.wool.main, .plain))
        for i in 0..<9 {
            let t = 0.14 + CGFloat(i) * 0.09, x = 12 + t * 76, y = 37 + 49 * pow(sin(t * .pi), 0.5)
            shape(blob([(x - 1.1, y - 2), (x + 1.1, y - 2), (x + 2.3, y + 8), (x - 2.3, y + 8)], tension: 0.2), i.isMultiple(of: 2) ? Hue.white : p.deep, shade: 0, line: 0.7)
        }
        let body = blob(sling(21) + sling(49, 0.5).reversed(), tension: 0.4)
        shape(body, p.main) {
            line(sling(42, 0.5), 4, p.deep)
            line(sling(27, 0.7), 7, Hue.white)
            for i in 1..<12 { let a = sling(27, 0.7)[i]; paint(poly([(a.0, a.1 - 4.4), (a.0 + 3, a.1), (a.0, a.1 + 4.4), (a.0 - 3, a.1)]), p.deep) }
        }
        rotated(10, 86.5, 20) {
            shape(blob([(80.5, 19), (81.5, 10), (86.5, 8), (91.5, 10), (92.5, 19)], tension: 0.6), Hue.straw, shade: 0.1); paint(box(81, 15, 11, 3.4, 0), p.deep)
            shape(oval(86.5, 19.5, 9.5, 3), Hue.straw, shade: 0)
        }
    }

    private func canopy() {
        let p = own(.cloth)
        func at(_ side: CGFloat, _ dx: CGFloat, _ y: CGFloat) -> (CGFloat, CGFloat) { (50 + side * dx, y) }
        for x in [35, 50, 65] as [CGFloat] { line([(50, 4), (x, 16)], 1.1, Hue.brass.deep) }
        shape(oval(50, 5, 2.6, 2.6), Hue.brass, shade: 0, line: 0.8)
        shape(blob([(36, 22), (64, 22), (80, 88), (50, 92), (20, 88)], tension: 0.3), p.deep, shade: 0)
        for (x, y, r) in [(45, 41, 4), (57, 50, 3.2), (46, 58, 2.6)] as [(CGFloat, CGFloat, CGFloat)] { star(x, y, r, Hue.brass, line: 0.5) }
        for s in [-1, 1] as [CGFloat] {
            cloth(blob([at(s, 1, 22), at(s, 17, 20), at(s, 26, 46), at(s, 35.5, 70), at(s, 45, 91), at(s, 32, 94), at(s, 20, 91), at(s, 27, 72), at(s, 24, 60), at(s, 13, 44)], tension: 0.5), Fabric(p.main, .flowers), scale: 0.95)
            line([at(s, 9, 32), at(s, 26, 60)], 0.8, p.deep); line([at(s, 32, 68), at(s, 37, 90)], 0.8, p.deep)
            tube([at(s, 22.5, 63), at(s, 34, 60)], 4, Hue.brass, line: 0.8)
        }
        shape(frilled([(33, 15), (67, 15), (70, 26), (57, 29), (43, 29), (30, 26)], [0, 0, 2, 2, 2, 0], 4), Hue.white, shade: 0.06) {
            for i in 0..<3 { let x = 36.7 + CGFloat(i) * 13.3; paint(poly([(x - 3, 12), (x + 3, 12), (x + 3.5, 40), (x - 3.5, 40)]), p.main) }
        }
        shape(oval(50, 15, 17, 4.4), p.main, shade: 0)
        cushion(41, 83, 12, 9, -8, Fabric(Hue.white, .gingham, accent: p.deep))
        cushion(60, 86, 9, 7.5, 9, Fabric(Hue.straw, .plain))
        shape(blob([(35, 95.5), (39, 87), (49, 89), (60, 87), (63, 95.5), (49, 94)], tension: 0.2), PaintBox.paper.main, shade: 0)
        for s in [-1, 1] as [CGFloat] { shape(blob([(49, 89), (49 + s * 5, 86), (49 + s * 10, 86.5), (49 + s * 12, 93), (49 + s * 6, 92), (49, 93.5)], tension: 0.4), Hue.white, shade: 0, line: 0.8) }
    }

    func tapestry(of home: Likeness? = nil) {
        let p = own(.cloth), ground: CGFloat = 65
        line([(31, 12), (50, 3), (69, 12)], 1, Hue.straw.deep, smooth: false)
        for (x, y) in [(32, 85), (50, 87), (68, 85)] as [(CGFloat, CGFloat)] { tassel(x, y - 2, 0) }
        shape(poly([(23, 14), (77, 14), (77, 76), (68, 86), (59, 76), (50, 88), (41, 76), (32, 86), (23, 76)]), p.deep, shade: 0.08) {
            for i in 0..<10 { let x = 23 + CGFloat(i) * 6; for y in [18.5, 73.5] as [CGFloat] { paint(poly([(x, y - 2.6), (x + 2.6, y), (x, y + 2.6), (x - 2.6, y)]), Hue.white) } }
            for x in [32, 50, 68] as [CGFloat] { paint(heart(x, 80, 2.8), Hue.white) }
            paint(box(27, 23, 46, 46, 0), p.pale)
            for k in 0..<12 { let a = CGFloat(k) * .pi / 6; line([(50 + cos(a) * 8.4, 34.6 + sin(a) * 8.4), (50 + cos(a) * 11, 34.6 + sin(a) * 11)], 1.2, Hue.brass) }
            shape(oval(50, 34.6, 6.3, 6.3), Hue.brass, shade: 0, line: 0.7)
            paint(blob([(16, 54), (30, 47), (44, 53), (60, 46), (84, 53), (84, 72), (16, 72)]), p.deep)
            paint(box(27, ground, 46, 5, 0), PaintBox.green.main)
        }
        outline(box(27, 23, 46, 46, 0), 0.7)
        for s in [-1, 1] as [CGFloat] {
            shape(blob([(50 + s * 12, 33), (50 + s * 15, 30.6), (50 + s * 18, 33), (50 + s * 21.6, 29.8), (50 + s * 20.8, 35.8), (50 + s * 16.4, 38)], tension: 0.5), PaintBox.clay.deep, shade: 0, line: 0.7)
            dot(50 + s * 14.8, 33.3, 0.8)
        }
        var people: [(CGFloat, CGFloat, Tone, Tone, Tone)] = [(33, 16, PaintBox.curio.main, Hue.silver, Hue.cream), (41.6, 21, PaintBox.toy.main, PaintBox.wood.deep, Hue.cream), (50, 11.5, PaintBox.wool.main, Hue.brass, Hue.cream), (58.4, 20, PaintBox.paper.main, PaintBox.wood.main, Hue.cream)]
        if let home {
            let step = min(9, 27 / CGFloat(max(1, home.people.count - 1))), first = 45.6 - step * CGFloat(home.people.count - 1) / 2
            people = home.people.enumerated().map { (first + CGFloat($0) * step, $1.height, $1.cloth, $1.hair, $1.skin) }
        }
        for (a, b) in zip(people, people.dropFirst()) { line([(a.0 + 2, ground - a.1 * 0.46), (b.0 - 2, ground - b.1 * 0.46)], 1.4, Hue.ink) }
        for (x, high, dress, hair, skin) in people {
            shape(poly([(x - 4, ground), (x + 4, ground), (x + 1.8, ground - high * 0.68), (x - 1.8, ground - high * 0.68)]), dress, shade: 0, line: 0.6)
            let y = ground - high * 0.68 - 2.2
            shape(oval(x, y, 3, 3), skin, shade: 0, line: 0.6)
            paint(blob([(x - 3, y), (x - 2, y - 3), (x + 2, y - 3), (x + 3, y), (x, y - 1.2)], tension: 0.6), hair)
            for s in [-1, 1] as [CGFloat] { dot(x + s * 1.1, y + 0.6, 0.45) }
        }
        if home == nil || home?.cat != nil {
            shape(blob([(63.6, ground), (63.2, ground - 6), (64.4, ground - 10), (65.7, ground - 8), (67.2, ground - 10), (68.2, ground - 6), (69, ground)], tension: 0.2), home?.cat ?? Hue.white, shade: 0, line: 0.6)
            line([(68.6, ground - 1), (71, ground - 3), (70.2, ground - 6)], 1)
        }
        wood(box(13, 8.5, 74, 4.6, 2), PaintBox.wood.main, grain: 0)
        for x in [27, 38.5, 50, 61.5, 73] as [CGFloat] { shape(box(x - 3, 7.5, 6, 8.5, 1), p.main, shade: 0, line: 0.8) }
        for x in [12, 88] as [CGFloat] { shape(oval(x, 10.8, 4, 4), Hue.brass) }
    }

    private func storyQuilt() {
        let p = own(.cloth)
        func square(_ e: CGFloat, _ bulge: CGFloat) -> CGPath { frilled([(e, e), (100 - e, e), (100 - e, 100 - e), (e, 100 - e)], [5], bulge) }
        func corner(_ d: CGFloat) -> CGPath { poly([(110, d), (d, 110), (110, 110)]) }
        let quilt = square(8, 4.6).subtracting(corner(49))
        shape(quilt, Hue.brass, shade: 0, line: 0)
        paint(square(10.6, 4).subtracting(corner(46)), p.main)
        clipped(quilt) {
            for i in 0..<8 {
                let x = 24 + CGFloat(i % 3) * 26, y = 24 + CGFloat(i / 3) * 26, patch = box(x - 11, y - 11, 22, 22, 2)
                shape(patch, [PaintBox.paper.main, p.pale, Hue.white, Hue.white, p.pale, p.deep, p.deep, PaintBox.clay.pale][i], shade: 0, line: 0.7)
                clipped(patch) { moved(x, y) { scene(i) } }
            }
            for x in [37, 63] as [CGFloat] { for y in [37, 63] as [CGFloat] { dot(x, y, 1.7, Hue.brass) } }
        }
        outline(quilt)
        cloth(blob([(92, 66), (70, 62), (64, 64), (62, 70), (66, 92), (80, 80)], tension: 0.25), Fabric(Hue.white, .dots, accent: Hue.brass), scale: 0.9, shade: 0.1)
        line([(73, 73), (84, 85), (93, 81), (90, 91), (97, 94)], 1.1, Hue.brass.deep)
        line([(67, 79), (78, 68)], 1.8, Hue.slate)
    }

    /// The small pictures on the story quilt, 23 wide, around 0, 0.
    private func scene(_ i: Int) {
        switch i {
        case 0:
            shape(blob([(1, -8), (-7, -5), (-8, 3), (-1, 8), (6, 5), (-1, 3), (-3, -2)], tension: 0.8), Hue.straw, shade: 0, line: 0.6)
            for (x, y, r) in [(6, -5, 2.6), (8, 5, 2), (1, -2, 1.6)] as [(CGFloat, CGFloat, CGFloat)] { star(x, y, r, Hue.white, line: 0) }
        case 1:
            paint(oval(0, 13, 16, 7), PaintBox.green.main)
            shape(box(-6, -2, 12, 10, 0), Hue.white, shade: 0, line: 0.6); shape(poly([(-8.5, -1), (0, -9), (8.5, -1)]), PaintBox.toy.main, shade: 0, line: 0.7)
            shape(box(-2, 1.5, 4, 6.5, 0), Hue.brass, shade: 0, line: 0.5)
        case 2:
            shape(box(-1.6, 0, 3.2, 10, 0), PaintBox.wood.main, shade: 0, line: 0.6)
            shape(wavy(0, -3, 8.5, 7.5, 7, dip: 0.86), PaintBox.green.main, shade: 0, line: 0.7); for (x, y) in [(-4, -4), (2, -6), (4, 0), (-2, 1)] as [(CGFloat, CGFloat)] { dot(x, y, 1.5, PaintBox.toy.main) }
        case 3:
            for y in [5, 9] as [CGFloat] { line([(-12, y), (-8, y - 1.6), (-4, y), (0, y - 1.6), (4, y), (8, y - 1.6), (12, y)], 1.4, PaintBox.clay.deep) }
            shape(poly([(-7, 1), (7, 1), (4, 5), (-4, 5)]), PaintBox.toy.main, shade: 0, line: 0.6); line([(0, 1), (0, -9)], 0.8); shape(poly([(1, -8), (7, -1), (1, -1)]), Hue.white, shade: 0, line: 0.6)
        case 4:
            for k in 0..<10 { let a = CGFloat(k) * .pi / 5; line([(cos(a) * 8, sin(a) * 8), (cos(a) * 10.6, sin(a) * 10.6)], 1.5, Hue.brass.deep) }
            shape(oval(0, 0, 6.8, 6.8), Hue.brass, shade: 0, line: 0.8); for s in [-1, 1] as [CGFloat] { line([(s * 2.8 - 1.3, -0.6), (s * 2.8, -1.6), (s * 2.8 + 1.3, -0.6)], 0.7) }; line([(-2, 2), (0, 3), (2, 2)], 0.7)
        case 5:
            shape(blob([(-8, 6), (-8, 0), (-2, -4), (5, -3), (8, 3), (6, 7)], tension: 0.7), Hue.white, shade: 0, line: 0.7)
            shape(blob([(-9, 6), (-9, 1), (-7.5, -2), (-5.6, 0.4), (-3.6, -2), (-2, 1.6), (-3, 6)], tension: 0.35), Hue.white, shade: 0, line: 0.7); line([(-7.4, 3), (-6.4, 3.6), (-5.4, 3)], 0.6)
        case 6:
            line([(-1, 10), (0, 2)], 1.2, PaintBox.green.deep); leafAt(0, 7, -20, 7, PaintBox.green.main); flower(0, -2.5, 7.5, Hue.white, petals: 6, heart: Hue.brass)
        default:
            shape(blob([(-6, -2), (6, -2), (5, 6), (-5, 6)], tension: 0.4), PaintBox.paper.main, shade: 0, line: 0.7); outline(oval(7, 1, 2.6, 3), 0.9); line([(-2, -5), (0, -8), (-2, -10)], 0.8)
        }
    }

    /// A round shape with a scalloped edge.
    func wavy(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ n: Int, dip: CGFloat = 0.92) -> CGPath {
        blob((0..<2 * n).map { i in
            let a = CGFloat(i) * .pi / CGFloat(n), k = i.isMultiple(of: 2) ? 1 : dip
            return (x + cos(a) * rx * k, y + sin(a) * ry * k)
        }, tension: 1)
    }

    func heart(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
        blob([(x, y + r), (x - r, y - r * 0.1), (x - r * 0.6, y - r * 0.85), (x, y - r * 0.4), (x + r * 0.6, y - r * 0.85), (x + r, y - r * 0.1)], tension: 0.7)
    }

    /// A shape whose sides bulge out in `n` round scallops each, going clockwise. A side with 0 stays straight.
    func frilled(_ corners: [(CGFloat, CGFloat)], _ n: [Int], _ bulge: CGFloat) -> CGPath {
        path { p in
            p.move(to: CGPoint(x: corners[0].0, y: corners[0].1))
            for i in corners.indices {
                let a = corners[i], b = corners[(i + 1) % corners.count], count = n[i % n.count], dx = b.0 - a.0, dy = b.1 - a.1, out = count == 0 ? 0 : 2 * bulge / hypot(dx, dy)
                for k in 0..<max(1, count) {
                    let end = CGFloat(k + 1) / CGFloat(max(1, count)), middle = (CGFloat(k) + 0.5) / CGFloat(max(1, count))
                    p.addQuadCurve(to: CGPoint(x: a.0 + dx * end, y: a.1 + dy * end), control: CGPoint(x: a.0 + dx * middle + dy * out, y: a.1 + dy * middle - dx * out))
                }
            }
            p.closeSubpath()
        }
    }

    /// Cut with pinking shears along every side, `n` teeth each.
    private func pinked(_ corners: [(CGFloat, CGFloat)], _ n: Int) -> CGPath {
        poly(corners.indices.flatMap { side in
            let a = corners[side], b = corners[(side + 1) % corners.count], long = hypot(b.0 - a.0, b.1 - a.1)
            return (0..<2 * n).map { i in
                let t = CGFloat(i) / CGFloat(2 * n), out: CGFloat = i.isMultiple(of: 2) ? 0 : 3.8 / long
                return (a.0 + (b.0 - a.0) * t + (b.1 - a.1) * out, a.1 + (b.1 - a.1) * t - (b.0 - a.0) * out)
            }
        })
    }

    private func tassel(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat) {
        rotated(angle, x, y) {
            shape(blob([(x - 2.5, y - 2), (x + 2.5, y - 2), (x + 5, y + 11), (x - 5, y + 11)], tension: 0.2), Hue.straw, shade: 0.1, line: 0.8)
            for d in [-1.6, 1.6] as [CGFloat] { line([(x + d * 0.6, y + 3), (x + d, y + 11)], 0.45) }
        }
    }
}
