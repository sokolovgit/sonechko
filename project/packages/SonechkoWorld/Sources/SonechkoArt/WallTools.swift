import CoreGraphics
import Foundation
import HearthInk

extension Hue {
    /// Everything to dig with is steel blue, so a glance is enough to tell it from a sherd.
    static let steel: Tone = 0x7FA3C4
    static let steelDeep: Tone = 0x5B7FA3
    static let steelPale: Tone = 0xB4CEE0
    static let earth: Tone = 0x8F6745
}

/// What comes out of the tool roll.
extension Pen {
    func toolItem(_ tier: Int) {
        switch tier {
        case 1: toothbrush()
        case 2: trowel()
        case 3: bucket()
        case 4: spade()
        case 5: wheelbarrow()
        case 6: findsTable()
        default: bigTent()
        }
    }

    private func toothbrush() {
        rotated(-40, 50, 50) {
            // The bristles have been through a lot.
            shape(blob([(64, 46), (62, 27), (67, 31), (70, 23), (75, 30), (80, 22), (84, 30), (91, 25), (93, 46)], tension: 0.35), Hue.white, shade: 0.12)
            for x in [70, 76, 83] as [CGFloat] { line([(x, 44), (x - 0.5, 33)], 0.5, Hue.sand.deep) }
            paint(blob([(64, 27), (70, 24), (76, 29), (70, 32)], tension: 0.8), Hue.earth)
            shape(blob([(4, 54), (9, 46), (34, 45), (56, 48), (64, 44), (92, 44), (97, 50), (92, 57), (64, 57), (56, 55), (34, 60), (9, 60)], tension: 0.5), Hue.steel)
            line([(12, 50), (24, 49), (36, 49.5)], 1.2, Hue.steelPale)
            shape(oval(12, 53, 2.6, 2.6), Hue.steelDeep, shade: 0, line: 0.6)
        }
    }

    private func trowel() {
        rotated(38, 50, 50) {
            tube([(50, 40), (50, 50), (57, 53)], 5, Hue.steelDeep, line: 0.8)
            shape(blob([(50, 102), (32, 80), (28, 58), (40, 51), (60, 51), (72, 58), (68, 80)], tension: 0.4), Hue.steel) {
                paint(blob([(50, 98), (36, 79), (33, 60), (42, 56), (46, 76)], tension: 0.4), Hue.steelPale)
                paint(blob([(50, 106), (36, 86), (46, 88), (56, 84), (66, 87)], tension: 0.6), Hue.earth)
            }
            wood(blob([(44, 40), (42, 14), (45, 3), (55, 3), (58, 14), (56, 40)], tension: 0.5), Hue.wood, grain: 0)
            shape(box(42, 33, 16, 8, 2), Hue.brass, shade: 0.1, line: 0.8)
        }
    }

    private func bucket() {
        line([(16, 40), (20, 16), (50, 4), (80, 16), (84, 40)], 1.5, Hue.steelDeep.deep)
        wood(box(40, 1, 20, 8, 4), Hue.wood, grain: 0)
        shape(blob([(20, 39), (28, 24), (44, 19), (58, 22), (72, 27), (80, 39)], tension: 0.7), Hue.earth, shade: 0.12) {
            for (x, y) in [(36, 30), (52, 27), (64, 33)] as [(CGFloat, CGFloat)] { dot(x, y, 1.8, Hue.earth.light) }
        }
        shape(blob([(47, 24), (55, 15), (62, 25)], tension: 0.3), Hue.terracotta, shade: 0, line: 0.8)
        shape(blob([(13, 38), (87, 38), (77, 90), (66, 95), (34, 95), (23, 90)], tension: 0.18), Hue.steel) {
            paint(poly([(18, 38), (32, 38), (36, 96), (28, 96)]), Hue.steelPale.alpha(0.75))
            line([(16, 58), (50, 61), (84, 58)], 1, Hue.steelDeep); line([(20, 78), (50, 82), (80, 78)], 1, Hue.steelDeep)
        }
        tube([(13, 38), (32, 43), (50, 44), (68, 43), (87, 38)], 6, Hue.steelPale, line: 0.9)
        for x in [15, 85] as [CGFloat] { shape(oval(x, 40, 3.6, 3.6), Hue.steelDeep, shade: 0, line: 0.8) }
    }

    private func spade() {
        rotated(22, 50, 50) {
            // It has been bent by one stone too many.
            tube([(49, 14), (52, 34), (50, 56)], 7, Hue.wood)
            tube([(38, 5), (62, 5)], 7, Hue.wood)
            line([(40, 8), (48, 18)], 2, Hue.bark); line([(60, 8), (51, 18)], 2, Hue.bark)
            shape(blob([(28, 52), (72, 52), (73, 78), (63, 94), (50, 102), (37, 94), (27, 78)], tension: 0.3), Hue.steel) {
                paint(poly([(30, 50), (42, 50), (43, 104), (28, 92)]), Hue.steelPale.alpha(0.8))
                paint(blob([(22, 92), (34, 84), (46, 89), (58, 83), (78, 90), (60, 108), (36, 108)], tension: 0.6), Hue.earth)
            }
            shape(box(44, 46, 13, 20, 3), Hue.steelDeep, shade: 0.12, line: 0.9)
            for y in [52, 60] as [CGFloat] { dot(50.5, y, 1.5, Hue.steelPale) }
        }
    }

    private func wheelbarrow() {
        tube([(66, 62), (71, 90)], 5.5, Hue.steelDeep, line: 0.9)
        tube([(24, 74), (54, 64), (97, 42)], 6.5, Hue.wood)
        shape(blob([(14, 36), (28, 18), (44, 11), (62, 17), (78, 35)], tension: 0.7), Hue.earth, shade: 0.12) {
            for (x, y) in [(34, 26), (50, 20), (62, 28), (44, 32)] as [(CGFloat, CGFloat)] { dot(x, y, 1.9, Hue.earth.light) }
        }
        shape(poly([(54, 16), (66, 12), (64, 26)]), Hue.terracotta, shade: 0, line: 0.8)
        shape(blob([(5, 34), (86, 34), (71, 68), (30, 68)], tension: 0.16), Hue.steel) {
            paint(poly([(8, 34), (24, 34), (38, 70), (28, 70)]), Hue.steelPale.alpha(0.8))
            line([(14, 50), (78, 50)], 0.9, Hue.steelDeep)
        }
        tube([(5, 34), (86, 34)], 6, Hue.steelPale, line: 0.9)
        shape(oval(20, 78, 15, 15), Hue.iron, shade: 0.1); shape(oval(20, 78, 8.5, 8.5), Hue.steelPale, shade: 0, line: 0.8)
        for k in 0..<3 { let a = CGFloat(k) * .pi / 3 + 0.3; line([(20 - cos(a) * 8, 78 - sin(a) * 8), (20 + cos(a) * 8, 78 + sin(a) * 8)], 0.8) }
        dot(20, 78, 2.6)
    }

    private func findsTable() {
        for (x, lean) in [(18, -5), (82, 5)] as [(CGFloat, CGFloat)] { tube([(x - lean, 50), (x + lean, 92)], 6, Hue.wood); tube([(x + lean, 50), (x - lean, 92)], 6, Hue.wood) }
        // A cup, a sherd and a brush wait to be looked at.
        shape(blob([(18, 14), (38, 14), (35, 32), (21, 32)], tension: 0.3), Hue.terracotta) { paint(box(14, 19, 30, 4.5, 0), Hue.cream) }
        outline(oval(40, 22, 5, 5.5), 1.5, Hue.terracotta.shade)
        shape(poly([(46, 32), (52, 18), (62, 32)]), Hue.cream, shade: 0.1, line: 0.9)
        rotated(-8, 76, 28) { shape(box(66, 25, 22, 5, 2), Hue.wood, shade: 0, line: 0.8); shape(box(60, 24, 8, 8, 1), Hue.white, shade: 0, line: 0.8) }
        shape(blob([(5, 32), (95, 32), (96, 62), (84, 69), (73, 62), (62, 69), (50, 62), (38, 69), (27, 62), (16, 69), (4, 62)], tension: 0.35), Hue.steel, shade: 0.1) {
            for x in stride(from: CGFloat(14), to: 96, by: 18) { line([(x, 38), (x + 0.5, 62)], 2.4, Hue.steelPale) }
        }
        shape(box(3, 30, 94, 7, 2.5), Hue.steelPale, shade: 0.06)
    }

    private func bigTent() {
        for (x, y) in [(3, 92), (97, 92)] as [(CGFloat, CGFloat)] { line([(x < 50 ? 18 : 82, 52), (x, y)], 0.8, Hue.bark) }
        line([(50, 20), (50, 3)], 1.5, Hue.bark)
        shape(blob([(51, 3), (70, 6), (63, 10), (68, 15), (51, 14)], tension: 0.3), Hue.terracotta, shade: 0, line: 0.9)
        shape(blob([(50, 16), (66, 36), (84, 52), (92, 92), (8, 92), (16, 52), (34, 36)], tension: 0.22), Hue.steel, shade: 0.1) {
            for (a, b) in [(14, 24), (72, 82)] as [(CGFloat, CGFloat)] { paint(poly([(50, 12), (a, 96), (b, 96)]), Hue.cream) }
            paint(poly([(50, 12), (30, 96), (36, 96)]), Hue.steelPale); paint(poly([(50, 12), (64, 96), (70, 96)]), Hue.steelPale)
        }
        shape(blob([(50, 36), (63, 92), (37, 92)], tension: 0.12), Hue.steelDeep.deep, shade: 0)
        shape(blob([(50, 36), (44, 66), (28, 92), (40, 92), (49, 66)], tension: 0.35), Hue.cream, shade: 0.1, line: 0.9)
        shape(blob([(50, 36), (56, 66), (72, 92), (60, 92), (51, 66)], tension: 0.35), Hue.cream, shade: 0.1, line: 0.9)
        // The edge of the roof.
        shape(blob([(34, 35), (50, 15), (66, 35), (85, 52), (79, 59), (71, 52), (64, 56), (58, 46), (50, 50), (42, 46), (36, 56), (29, 52), (21, 59), (15, 52)], tension: 0.25), Hue.steel, shade: 0.06)
    }

    // MARK: Where tools come from

    /// A cloth roll lying open, with something in every pocket. `boil` makes it breathe like the producers at home.
    func toolRoll() {
        for (x, lean) in [(17, -6), (33, 3), (50, -2), (66, 5)] as [(CGFloat, CGFloat)] {
            rotated(lean, x, 60) {
                switch x {
                case 17: tube([(x, 60), (x, 30)], 5, Hue.wood, line: 0.9); shape(blob([(x - 7, 30), (x + 7, 30), (x + 5, 12), (x, 8), (x - 5, 12)], tension: 0.4), Hue.cream); shape(box(x - 7.5, 27, 15, 7, 1.5), Hue.brass, shade: 0, line: 0.8)
                case 33: wood(blob([(x - 6, 52), (x - 5, 22), (x, 14), (x + 5, 22), (x + 6, 52)], tension: 0.5), Hue.wood, grain: 0)
                case 50: shape(blob([(x - 8, 60), (x - 9, 30), (x, 10), (x + 9, 30), (x + 8, 60)], tension: 0.3), Hue.steelPale)
                default: tube([(x, 60), (x, 24)], 6, Hue.terracotta, line: 0.9); shape(box(x - 4.5, 12, 9, 14, 3), Hue.white, line: 0.9)
                }
            }
        }
        shape(blob([(6, 44), (78, 44), (84, 50), (84, 90), (76, 94), (8, 94), (3, 88), (3, 50)], tension: 0.22), Hue.steel, shade: 0.08) {
            paint(box(0, 80, 100, 18, 0), Hue.steelDeep.alpha(0.6))
            for x in [25, 41.5, 58.5] as [CGFloat] { line([(x, 46), (x, 92)], 0.9, Hue.steelPale) }
            line([(4, 50), (84, 50)], 0.9, Hue.steelPale)
        }
        // The end that's still rolled up, with its strap.
        shape(blob([(74, 42), (86, 38), (97, 44), (97, 92), (86, 97), (74, 93)], tension: 0.4), Hue.steel)
        shape(oval(85.5, 44, 11, 6.5), Hue.steelPale, shade: 0, line: 0.9); line([(80, 44), (86, 41), (91, 44), (87, 47), (84, 45)], 0.8)
        shape(box(73.5, 64, 24, 8, 2), Hue.brass, shade: 0.08, line: 0.9)
    }
}
