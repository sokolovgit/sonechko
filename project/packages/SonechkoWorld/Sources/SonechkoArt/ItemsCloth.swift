import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    func clothItem(_ tier: Int) {
        switch tier {
        case 1:
            shape(oval(50, 52, 25, 24), Hue.terracotta, shade: 0.12)
            outline(oval(50, 52, 18, 17), 0.6, Hue.brick)
            for (x, y) in [(44, 46), (56, 46), (44, 58), (56, 58)] as [(CGFloat, CGFloat)] { dot(x, y, 2.6) }
            line([(44, 46), (56, 58)], 1.1, Hue.cream)
            line([(56, 46), (44, 58)], 1.1, Hue.cream)
        case 2:
            shape(box(35, 30, 30, 42, 4), Hue.teal) { for y in stride(from: 33, through: 72, by: 5) { line([(34, CGFloat(y) + 2), (66, CGFloat(y) - 1.5)], 0.5, Hue.sea) } }
            wood(oval(50, 28, 23, 7.5), Hue.sand, grain: 0)
            dot(50, 27, 3, Hue.bark)
            wood(box(28, 69, 44, 11, 5), Hue.sand, grain: 1)
            line([(65, 60), (78, 58), (76, 70), (88, 76), (92, 70)], 0.9, Hue.sea)
        case 3:
            rotated(-7, 50, 50) {
                let n = 9
                let p = path { s in
                    let a: CGFloat = 20, b: CGFloat = 80, d = (b - a) / CGFloat(n)
                    s.move(to: CGPoint(x: a, y: a))
                    for i in 0..<n { s.addLine(to: CGPoint(x: a + (CGFloat(i) + 0.5) * d, y: a - 3.4)); s.addLine(to: CGPoint(x: a + CGFloat(i + 1) * d, y: a)) }
                    for i in 0..<n { s.addLine(to: CGPoint(x: b + 3.4, y: a + (CGFloat(i) + 0.5) * d)); s.addLine(to: CGPoint(x: b, y: a + CGFloat(i + 1) * d)) }
                    for i in 0..<n { s.addLine(to: CGPoint(x: b - (CGFloat(i) + 0.5) * d, y: b + 3.4)); s.addLine(to: CGPoint(x: b - CGFloat(i + 1) * d, y: b)) }
                    for i in 0..<n { s.addLine(to: CGPoint(x: a - 3.4, y: b - (CGFloat(i) + 0.5) * d)); s.addLine(to: CGPoint(x: a, y: b - CGFloat(i + 1) * d)) }
                }
                cloth(p, .rose)
                shape(blob([(82, 54), (84, 83), (54, 82), (66, 70)]), Hue.blush, shade: 0)
            }
        case 4:
            for (i, f) in [Fabric.sky, .honey, .rose].enumerated() {
                let y = 60 - CGFloat(i) * 15
                cloth(blob([(17, y + 2), (24, y - 5), (76, y - 5), (84, y + 4), (80, y + 14), (22, y + 14), (15, y + 9)]), f, scale: 0.8)
                line([(24, y + 5), (70, y + 5)], 0.5)
            }
        case 5:
            cloth(blob([(16, 24), (50, 29), (84, 24), (79, 52), (85, 80), (50, 75), (15, 80), (21, 52)]), .honey)
            for (x, y) in [(40, 46), (60, 46), (41, 60), (59, 60)] as [(CGFloat, CGFloat)] { line([(50, 53), (x, y)], 0.6) }
            shape(oval(50, 53, 4, 3.6), Hue.cream, shade: 0, line: 0.8)
        case 6:
            cloth(blob([(14, 42), (30, 30), (72, 29), (87, 40), (88, 70), (74, 79), (26, 80), (12, 70)]), .sage)
            cloth(blob([(14, 42), (30, 30), (72, 29), (87, 40), (84, 50), (50, 55), (17, 53)]), .sage, shade: 0.08)
            for x in stride(from: CGFloat(18), through: 84, by: 6) { line([(x, 77), (x - 1, 86)], 0.7) }
        case 7:
            shape(oval(50, 57, 41, 24), Hue.terracotta, shade: 0.08)
            shape(oval(50, 56.5, 32, 18), Hue.cream, shade: 0, line: 0.5)
            shape(oval(50, 56, 23.5, 12.5), Hue.teal, shade: 0, line: 0.5)
            shape(oval(50, 55.5, 13, 6.5), Hue.honey, shade: 0, line: 0.5)
            for k in 0..<22 {
                let a = CGFloat(k) / 22 * 2 * .pi
                line([(50 + cos(a) * 41, 57 + sin(a) * 24), (50 + cos(a) * 46, 57 + sin(a) * 28)], 0.6)
            }
        default:
            let q = blob([(12, 26), (50, 20), (88, 26), (90, 60), (86, 80), (50, 86), (14, 80), (10, 60)])
            shape(q, Hue.cream, shade: 0) {
                let fabrics: [Fabric] = [.rose, .sky, .honey, .sage]
                for r in 0..<4 { for col in 0..<4 { cloth(box(8 + CGFloat(col) * 21, 17 + CGFloat(r) * 18, 21, 18, 0), fabrics[(r * 3 + col) % 4], scale: 0.62, shade: 0, line: 0.45) } }
            }
            shadow(q, Hue.cream, 0.12)
            outline(q)
            line([(16, 30), (50, 24), (84, 30)], 0.5, Hue.cream)
        }
    }

    /// Parts 1 to 3, then five baskets that grow up.
    func sewProducer(_ tier: Int) {
        switch tier {
        case 1: for (i, dx) in [-10, 0, 11].enumerated() { line([(50 + CGFloat(dx) * 0.5, 84), (48 + CGFloat(dx), 50), (44 + CGFloat(dx) * 1.7, 16 + CGFloat(i) * 5)], 2.1, i == 1 ? Hue.bark : Hue.sand.deep) }
        case 2:
            for i in 0..<7 { let d = CGFloat(i - 3); tube([(50 + d * 5, 86), (50 + d * 3.4, 52), (50 + d * 7.5, 15 + abs(d) * 3)], 5, i.isMultiple(of: 2) ? Hue.sand : Hue.wood, line: 0.8) }
            shape(box(33, 47, 34, 9, 4), Hue.terracotta)
        case 3: basket(fill: 0, lining: nil, big: 0.92)
        case 4: basket(fill: 2, lining: nil, big: 1)
        case 5: basket(fill: 3, lining: .rose, big: 1.02)
        case 6:
            wood(box(12, 50, 76, 36, 5), Hue.wood)
            for (i, f) in [Fabric.rose, .sky, .honey].enumerated() { cloth(oval(28 + CGFloat(i) * 22, 46, 13, 10), f, scale: 0.7) }
            wood(poly([(8, 44), (42, 30), (44, 37), (12, 52)]), Hue.sand, grain: 1)
            wood(poly([(92, 44), (58, 30), (56, 37), (88, 52)]), Hue.sand, grain: 1)
            line([(14, 67), (86, 67)], 0.8)
            shape(box(44, 60, 12, 12, 3), Hue.brass)
        case 7:
            wood(box(14, 22, 72, 68, 5), Hue.wood, grain: 0)
            for r in 0..<3 { wood(box(20, 40 + CGFloat(r) * 16, 60, 13, 3), Hue.sand, grain: 1); dot(50, 46.5 + CGFloat(r) * 16, 2.6, Hue.brass) }
            for (i, t) in [Hue.terracotta, Hue.teal, Hue.honey, Hue.plum].enumerated() { spool(27 + CGFloat(i) * 15, 27, t) }
            cloth(blob([(60, 38), (78, 38), (83, 58), (72, 55), (66, 60)]), .rose, scale: 0.7)
        default:
            wood(box(8, 72, 84, 12, 4), Hue.wood)
            shape(blob([(18, 72), (18, 34), (28, 24), (74, 24), (82, 32), (82, 50), (72, 50), (70, 42), (38, 42), (36, 72)], tension: 0.35), Hue.sea)
            shape(oval(84, 37, 8, 11), Hue.brass)
            line([(76, 50), (76, 68)], 1.1)
            shape(box(71, 46, 10, 8, 2), Hue.brass)
            cloth(blob([(40, 69), (74, 66), (95, 70), (96, 80), (70, 76), (44, 77)]), .rose, scale: 0.7)
            line([(26, 33), (40, 31), (60, 33)], 0.8, Hue.honey)
            spool(40, 18, Hue.terracotta)
        }
    }

    private func spool(_ x: CGFloat, _ y: CGFloat, _ t: Tone) {
        shape(box(x - 4.5, y - 5, 9, 10, 2), t, shade: 0.2, line: 0.8)
        shape(box(x - 6, y - 8, 12, 4, 2), Hue.sand, shade: 0, line: 0.8)
        shape(box(x - 6, y + 4, 12, 4, 2), Hue.sand, shade: 0, line: 0.8)
    }

    private func basket(fill: Int, lining: Fabric?, big k: CGFloat) {
        moved(50, 56, scale: k) {
            tube([(-30, -8), (-22, -34), (0, -44), (22, -34), (30, -8)], 5.5, Hue.wood)
            if fill > 0 {
                cloth(oval(-15, -12, 16, 12), .rose, scale: 0.8)
                cloth(oval(14, -13, 17, 12), .sky, scale: 0.8)
                if fill > 2 { cloth(oval(0, -19, 13, 10), .honey, scale: 0.8); line([(8, -18), (20, -38)], 1.3, Hue.slate); dot(20.5, -39, 2.6, Hue.terracotta) }
            }
            let body = blob([(-37, -8), (0, -4), (37, -8), (33, 14), (26, 29), (0, 32), (-26, 29), (-33, 14)], tension: 0.6)
            shape(body, Hue.sand, shade: 0.15) {
                for r in 0..<5 { for c in 0..<11 where (r + c).isMultiple(of: 2) { paint(box(-40 + CGFloat(c) * 7.4, -6 + CGFloat(r) * 7.6, 6.8, 6.6, 2), Hue.bark.alpha(0.33)) } }
            }
            if let lining { cloth(blob([(-40, -12), (0, -8), (40, -12), (38, 1), (27, -1), (18, 6), (6, 1), (-6, 7), (-18, 1), (-29, 5), (-39, 0)]), lining, scale: 0.7) } else { tube([(-37, -8), (0, -4), (37, -8)], 6, Hue.wood) }
        }
    }
}
