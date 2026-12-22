import CoreGraphics
import Foundation
import HearthInk

/// Interface pictures. Canvas 100 × 100.
public enum Icon: String, Sendable, CaseIterable {
    case coins, energy, star, heart
    case house, board, cupboard, album, shop, market, gear, gift, paint, paintPot, letter, calendar, people
    case lock, check, cross, plus, info, undo, next, back, swap, speaker, buzz, note, question, pencil, hanger, hug, twins
    /// Two small hearts leaning together: somebody does something with somebody.
    case together
}

public enum Ornament: Hashable, Sendable {
    case tray(columns: Int, rows: Int)
    case shadow, spark, petal, ring, selection, tick, sleep, dial(Int), sunBadge, growBadge
    /// A warm light behind a piece that has a twin.
    case halo
    /// The plain white shapes are tinted by whoever shows them.
    case cloud
    /// Three buttons on the rim of a mat, one for each piece of the next look. They're pale until that piece is in. As big as the mat, and lying in the same place.
    case buttons(Int)
    /// A paper pin pointing down at a spot in the home.
    case pin(ready: Bool)
    case dust, leafFall, snow
    case postbox(mail: Bool)
    /// A pointing hand; the fingertip is at 34, 10.
    case hand
    case appIcon

    var canvas: CGSize {
        switch self {
        case let .tray(c, r): CGSize(width: CGFloat(c) * 50 + 16, height: CGFloat(r) * 50 + 16)
        case .shadow: CGSize(width: 100, height: 38)
        case .buttons: CGSize(width: 100, height: 40)
        case .postbox: CGSize(width: 100, height: 150)
        default: CGSize(width: 100, height: 100)
        }
    }
}

extension Pen {
    func ornament(_ o: Ornament) {
        switch o {
        case let .tray(columns, rows):
            let w = CGFloat(columns) * 50 + 16, h = CGFloat(rows) * 50 + 16
            weight = 1.5
            paint(box(1, 2.5, w - 2, h - 3, 15), Hue.walnut.alpha(0.35))
            shape(box(1.5, 1, w - 3, h - 4.5, 14), 0xE9C79A, shade: 0)
            paint(box(5.5, 5, w - 11, h - 12, 10), Hue.sageGap)
            for i in 0..<(columns * rows) {
                let x = 8 + CGFloat(i % columns) * 50, y = 7 + CGFloat(i / columns) * 49.8
                let even = (i % columns + i / columns).isMultiple(of: 2)
                paint(box(x + 1.6, y + 1.6, 46.8, 46.6, 9), even ? Hue.sageDark : Hue.sagePale)
            }
        case .shadow:
            paint(oval(50, 19, 46, 15), Hue.walnut.alpha(0.2))
        case .halo:
            glow(50, 50, 50, 0xFFC83D, 0.95)
            glow(50, 50, 40, 0xFFF3C4, 1)
        case .spark: paint(blob((0..<8).map { i in let a = CGFloat(i) * .pi / 4, r: CGFloat = i.isMultiple(of: 2) ? 46 : 14; return (50 + cos(a) * r, 50 + sin(a) * r) }, tension: 0.15), 0xFFFFFF)
        case .petal: paint(oval(50, 50, 38, 24), 0xFFFFFF)
        case .ring: outline(oval(50, 50, 43, 43), 4, 0xFFFFFF)
        case .selection:
            for (sx, sy) in [(1, 1), (-1, 1), (1, -1), (-1, -1)] as [(CGFloat, CGFloat)] {
                let x = 50 - sx * 44, y = 50 - sy * 44
                tube([(x, y + sy * 20), (x + sx * 1.5, y + sy * 5), (x + sx * 5, y + sy * 1.5), (x + sx * 20, y)], 5.5, Hue.terracotta, line: 0.5)
            }
        case .tick:
            shape(oval(50, 50, 42, 42), Hue.leaf, shade: 0.1, line: 2)
            tube([(30, 52), (44, 66), (71, 34)], 11, Hue.white, line: 0)
        case .sleep: for (x, y, k) in [(26, 66, 1), (54, 42, 1.3)] as [(CGFloat, CGFloat, CGFloat)] { line([(x, y), (x + 18 * k, y), (x, y + 18 * k), (x + 18 * k, y + 18 * k)], 2, Hue.slate, smooth: false) }
        case let .dial(step):
            shape(oval(50, 50, 43, 43), Hue.cream, shade: 0, line: 2)
            let end = -CGFloat.pi / 2 + CGFloat(step) / 24 * 2 * .pi
            paint(path { p in p.move(to: CGPoint(x: 50, y: 50)); p.addArc(center: CGPoint(x: 50, y: 50), radius: 34, startAngle: -.pi / 2, endAngle: end, clockwise: false); p.closeSubpath() }, Hue.honey)
            dot(50, 50, 5)
        case .sunBadge:
            weight = 3.4
            shape(oval(50, 50, 45.5, 45.5), Hue.white, shade: 0.06)
            for k in 0..<8 { rotated(CGFloat(k) * 45, 50, 50) { shape(blob([(42, 31), (50, 12), (58, 31)], tension: 0.3), Hue.honey, shade: 0, line: 0.55) } }
            shape(oval(50, 50, 20.5, 20.5), Hue.sunshine, shade: 0.12, line: 0.8)
        case .growBadge: shape(poly([(50, 10), (88, 52), (64, 52), (64, 88), (36, 88), (36, 52), (12, 52)]), Hue.leaf, line: 2)
        case let .buttons(bits):
            for (i, (x, y)) in ([(21, 28), (36, 32.4), (52, 33.6)] as [(CGFloat, CGFloat)]).enumerated() {
                let sewn = bits & (1 << i) != 0
                shape(oval(x, y + 1, 6, 3.9), sewn ? Hue.brass.deep : Hue.silver.deep, shade: 0, line: 0.9)
                paint(oval(x, y, 5.6, 3.5), sewn ? Hue.sunshine : Hue.white)
                for d in [-1.9, 1.9] as [CGFloat] { paint(oval(x + d, y, 1, 0.8), sewn ? PaintBox.toy.deep : Hue.silver.deep) }
                if sewn { line([(x - 1.9, y), (x + 1.9, y)], 0.7, PaintBox.toy.main) }
            }
        case let .pin(ready):
            weight = 3
            shape(blob([(50, 4), (82, 16), (94, 44), (82, 70), (60, 82), (50, 97), (40, 82), (18, 70), (6, 44), (18, 16)], tension: 0.62), ready ? 0xFFE08A : Hue.white, shade: 0.06)
        case let .postbox(mail): postbox(mail: mail)
        case .dust: paint(blob([(14, 60), (20, 34), (44, 20), (70, 26), (88, 48), (80, 74), (52, 84), (26, 80)], tension: 0.95), 0xFFFFFF)
        case .leafFall: rotated(30, 50, 50) { paint(blob([(10, 50), (46, 24), (90, 50), (46, 76)], tension: 0.9), 0xFFFFFF) }
        case .appIcon:
            weight = 1.15
            wash(box(-2, -2, 104, 104, 0), 0xFFD98A, 0xFBE9BE)
            glow(50, 34, 62, Hue.white, 0.75)
            shape(blob([(-8, 112), (-8, 80), (22, 70), (52, 76), (82, 68), (108, 78), (108, 112)], tension: 0.6), 0xA9C77F, shade: 0, line: 0.9)
            shape(box(64, 18, 9, 20, 1), Hue.brick, shade: 0.15)
            wood(box(24, 48, 52, 39, 2), 0xFFF3DC, grain: 0, shade: 0.1)
            shape(poly([(14, 52), (33, 25), (67, 25), (86, 52)]), Hue.teal, shade: 0.08) { for r in 0..<3 { line([(10, 33 + CGFloat(r) * 7), (90, 33 + CGFloat(r) * 7)], 0.5, Hue.sea); for c in 0..<9 { let x = 12 + CGFloat(c) * 10 + CGFloat(r % 2) * 5; line([(x, 33 + CGFloat(r) * 7 - 7), (x, 33 + CGFloat(r) * 7)], 0.5, Hue.sea) } } }
            wood(box(11, 50, 78, 5, 2), Hue.white, grain: 0)
            shape(blob([(42, 87), (42, 70), (50, 63), (58, 70), (58, 87)], tension: 0.5), Hue.terracotta); dot(54, 77, 1.3, Hue.sunshine)
            for x in [29, 62] as [CGFloat] { glow(x + 5, 67, 12, Hue.sunshine, 0.8); shape(box(x, 62, 10, 11, 1.5), 0xFFE08A, shade: 0, line: 0.8); line([(x + 5, 62), (x + 5, 73)], 0.6); line([(x, 67.5), (x + 10, 67.5)], 0.6) }
            rotated(16, 46, 34) { moved(46, 33, scale: 0.4) { ladybug(0, open: 0) } }
        case .hand:
            weight = 2.6
            shape(blob([(27, 14), (34, 7), (41, 14), (43, 42), (52, 37), (59, 43), (66, 40), (73, 47), (81, 46), (87, 55), (86, 74), (76, 92), (46, 93), (32, 78), (14, 60), (17, 52), (28, 57)], tension: 0.45), 0xF7D2B2, shade: 0.1)
            line([(58, 45), (59, 56)], 0.7); line([(72, 49), (73, 58)], 0.7)
        case .snow: paint(oval(50, 50, 34, 34), 0xFFFFFF)
        case .cloud: paint(blob([(6, 62), (18, 40), (38, 30), (60, 34), (82, 44), (95, 62), (50, 72)], tension: 0.95), 0xFFFFFF)
        }
    }

    func icon(_ i: Icon) {
        weight = 2.9
        switch i {
        case .coins: coin(50, 50, 38)
        case .energy: sun(50, 50, 28, face: false)
        case .star: medal(50, 54, 44)
        case .heart: shape(blob([(50, 86), (16, 54), (18, 26), (36, 18), (50, 32), (64, 18), (82, 26), (84, 54)], tension: 0.7), Hue.terracotta) { paint(oval(32, 36, 7, 10), Hue.terracotta.light) }
        case .house:
            shape(box(60, 14, 13, 26, 2), Hue.brick)
            shape(box(20, 44, 60, 44, 4), Hue.cream); shape(poly([(8, 48), (50, 12), (92, 48)]), Hue.terracotta)
            shape(blob([(41, 88), (41, 66), (50, 58), (59, 66), (59, 88)], tension: 0.5), Hue.teal)
        case .board:
            shape(box(12, 12, 76, 76, 12), Hue.sand)
            for (x, y, t) in [(20, 20, Hue.terracotta), (53, 20, Hue.cream), (20, 53, Hue.cream), (53, 53, Hue.honey)] as [(CGFloat, CGFloat, Tone)] { shape(box(x, y, 27, 27, 6), t, shade: 0.1, line: 0.8) }
        case .cupboard:
            for x in [24, 68] as [CGFloat] { shape(box(x, 84, 8, 9, 2), Hue.walnut, shade: 0) }
            wood(box(14, 12, 72, 74, 5), Hue.wood, grain: 0); for x in [20, 52] as [CGFloat] { shape(box(x, 20, 28, 58, 4), Hue.sand, shade: 0.1, line: 0.8) }; dot(43, 50, 3.4, Hue.walnut); dot(57, 50, 3.4, Hue.walnut)
        case .album:
            shape(box(16, 12, 68, 76, 5), Hue.teal); paint(box(18, 14, 12, 72, 3), Hue.sea); shape(box(42, 26, 30, 26, 2), Hue.cream, shade: 0, line: 0.8); shape(blob([(57, 46), (49, 38), (53, 32), (57, 36), (61, 32), (65, 38)], tension: 0.7), Hue.terracotta, shade: 0, line: 0.5); line([(44, 64), (70, 64)], 0.8, Hue.cream); line([(48, 72), (66, 72)], 0.8, Hue.cream)
        case .shop:
            wood(box(16, 44, 68, 44, 3), Hue.cream, grain: 0); shape(box(24, 56, 24, 22, 2), Hue.sky, shade: 0, line: 0.8); shape(box(56, 56, 18, 32, 2), Hue.teal, line: 0.8)
            for k in 0..<4 { let x = 10 + CGFloat(k) * 20; shape(blob([(x + 2, 14), (x + 18, 14), (x + 20, 38), (x + 10, 50), (x, 38)], tension: 0.35), k.isMultiple(of: 2) ? Hue.terracotta : Hue.white, shade: 0.06, line: 0.9) }
        case .market:
            shape(blob([(14, 42), (86, 42), (76, 88), (24, 88)], tension: 0.18), Hue.sand) { for r in 0..<3 { for c in 0..<7 where (r + c).isMultiple(of: 2) { paint(box(12 + CGFloat(c) * 11, 46 + CGFloat(r) * 14, 10, 12, 2), Hue.bark.alpha(0.35)) } } }
            outline(blob([(26, 42), (34, 12), (66, 12), (74, 42)], closed: false), 1.7, Hue.bark)
        case .gear:
            shape(blob((0..<32).map { i in let a = CGFloat(i) / 32 * 2 * .pi, r: CGFloat = (i / 2).isMultiple(of: 2) ? 42 : 32; return (50 + cos(a) * r, 50 + sin(a) * r) }, tension: 0.3), Hue.slate.light); shape(oval(50, 50, 13, 13), Hue.cream, shade: 0)
        case .gift: present(50, 88, 66, 50, Hue.rose, Hue.sunshine)
        case .paint: tube([(30, 78), (62, 40)], 11, Hue.wood); shape(blob([(56, 44), (66, 52), (88, 24), (82, 12), (70, 18)], tension: 0.5), Hue.teal); shape(blob([(12, 92), (14, 78), (28, 70), (38, 82), (28, 92)], tension: 0.9), Hue.terracotta)
        case .paintPot:
            // A tin of paint with its wire handle up, a label round its middle and a drip over the rim.
            outline(blob([(25, 44), (29, 20), (50, 11), (71, 20), (75, 44)], closed: false), 1.3, Hue.iron)
            shape(blob([(22, 44), (78, 44), (78, 84), (64, 90), (36, 90), (22, 84)], tension: 0.18), Hue.silver) { paint(box(18, 58, 64, 17, 0), Hue.sky) }
            line([(23, 58), (77, 58)], 0.6); line([(23, 75), (77, 75)], 0.6)
            shape(oval(50, 44, 28, 9), Hue.silver, shade: 0.04)
            shape(oval(50, 45, 23, 6), Hue.rose, shade: 0, line: 0.7)
            shape(blob([(31, 46), (30, 61), (34, 67), (38, 61), (40, 48)], tension: 0.7), Hue.rose, shade: 0, line: 0.8)
        case .letter: shape(box(10, 24, 80, 54, 5), Hue.white, shade: 0.1); line([(13, 28), (50, 56), (87, 28)], 1, smooth: false); shape(blob([(50, 66), (41, 56), (45, 49), (50, 53), (55, 49), (59, 56)], tension: 0.7), Hue.terracotta, shade: 0, line: 0.7)
        case .calendar: shape(box(14, 18, 72, 70, 7), Hue.white, shade: 0.08); shape(box(14, 18, 72, 20, 7), Hue.terracotta, shade: 0); for x in [32, 68] as [CGFloat] { line([(x, 10), (x, 26)], 1.8) }; star(50, 63, 17, Hue.sunshine)
        case .people: moved(-4, 6, scale: 0.52) { head(PersonLook(hair: 1, hairColor: 2), 60, 90, 1.5, .happy, blink: false, turn: 0) }; moved(34, 22, scale: 0.46) { head(PersonLook(skin: 2, hair: 0, hairColor: 0), 80, 90, 1.5, .happy, blink: false, turn: 0) }
        case .lock: outline(blob([(32, 50), (32, 26), (50, 14), (68, 26), (68, 50)], closed: false), 2.4, Hue.slate); shape(box(22, 46, 56, 42, 8), Hue.honey); dot(50, 64, 5); line([(50, 64), (50, 76)], 1.4)
        case .check: tube([(20, 54), (42, 76), (82, 26)], 14, Hue.leaf)
        case .cross: tube([(26, 26), (74, 74)], 13, Hue.terracotta); tube([(74, 26), (26, 74)], 13, Hue.terracotta)
        case .plus: tube([(50, 22), (50, 78)], 14, Hue.leaf); tube([(22, 50), (78, 50)], 14, Hue.leaf); paint(box(44, 44, 12, 12, 2), Hue.leaf)
        case .info: shape(oval(50, 50, 40, 40), Hue.sky); dot(50, 30, 5.5); tube([(50, 46), (50, 72)], 8, Hue.ink, line: 0)
        case .undo: outline(blob([(30, 34), (56, 24), (80, 46), (72, 74), (44, 80)], closed: false), 3, Hue.sea); shape(poly([(12, 36), (38, 16), (40, 50)]), Hue.sea, shade: 0)
        case .next: shape(blob([(32, 16), (78, 50), (32, 84)], tension: 0.12), Hue.leaf)
        case .back: shape(blob([(68, 16), (22, 50), (68, 84)], tension: 0.12), Hue.sand)
        case .swap: for s in [false, true] { moved(s ? 100 : 0, s ? 100 : 0, scale: s ? -1 : 1) { outline(blob([(18, 46), (30, 26), (62, 24)], closed: false), 2.6, Hue.sea); shape(poly([(58, 10), (84, 26), (58, 42)]), Hue.sea, shade: 0) } }
        case .speaker: shape(poly([(14, 38), (32, 38), (54, 18), (54, 82), (32, 62), (14, 62)]), Hue.teal); line([(66, 36), (72, 50), (66, 64)], 1.6); line([(78, 26), (88, 50), (78, 74)], 1.6)
        case .buzz: rotated(-10, 50, 50) { shape(box(33, 16, 34, 68, 7), Hue.sea); paint(box(38, 24, 24, 46, 2), Hue.sky.light) }; line([(16, 34), (11, 50), (17, 66)], 1.6); line([(84, 34), (89, 50), (83, 66)], 1.6)
        case .note: line([(40, 72), (40, 22), (76, 14), (76, 62)], 1.9, smooth: false); shape(oval(30, 73, 13, 10), Hue.plum); shape(oval(66, 64, 13, 10), Hue.plum)
        case .question: line([(34, 34), (40, 20), (56, 18), (66, 30), (60, 44), (50, 52), (50, 64)], 4, Hue.sand.deep); dot(50, 80, 6.5, Hue.sand.deep)
        case .hanger:
            outline(blob([(50, 40), (50, 32), (60, 26), (56, 15), (44, 17)], closed: false), 2.6, Hue.slate)
            shape(blob([(50, 40), (90, 68), (86, 78), (50, 78), (14, 78), (10, 68)], tension: 0.3), Hue.wood)
            paint(blob([(50, 52), (70, 68), (30, 68)], tension: 0.2), 0xFFF8E8)
        case .pencil: rotated(40, 50, 50) { shape(box(41, 12, 18, 58, 2), Hue.honey); shape(box(41, 8, 18, 12, 3), Hue.rose, shade: 0); shape(poly([(41, 70), (59, 70), (50, 92)]), Hue.cream, shade: 0); dot(50, 88, 2.6) }
        case .twins:
            glow(50, 50, 48, 0xFFD45E, 0.9)
            for (x, y, t) in [(34, 56, Hue.rose), (66, 44, Hue.rose)] as [(CGFloat, CGFloat, Tone)] { shape(oval(x, y, 23, 23), t); for d in [-6, 6] as [CGFloat] { dot(x + d, y, 3.6) } }
        case .hug: shape(blob([(50, 84), (20, 56), (22, 30), (38, 22), (50, 36), (62, 22), (78, 30), (80, 56)], tension: 0.7), Hue.rose); tube([(14, 66), (30, 72), (50, 62)], 10, 0xF7D2B2); tube([(86, 66), (70, 72), (50, 62)], 10, 0xE9B88F)
        case .together:
            for (x, y, k, tilt, tone) in [(35, 43, 0.6, -16, Hue.rose), (65, 59, 0.54, 14, Hue.terracotta)] as [(CGFloat, CGFloat, CGFloat, CGFloat, Tone)] {
                rotated(tilt, x, y) {
                    moved(x - 50 * k, y - 52 * k, scale: k) { shape(blob([(50, 86), (16, 54), (18, 26), (36, 18), (50, 32), (64, 18), (82, 26), (84, 54)], tension: 0.7), tone) { paint(oval(32, 36, 7, 10), tone.light) } }
                }
            }
        }
    }
}
