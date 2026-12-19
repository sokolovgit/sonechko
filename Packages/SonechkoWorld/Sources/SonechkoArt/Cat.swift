import CoreGraphics
import Foundation
import HearthInk

/// How the cat looks. Coat and markings are chosen by the player.
public struct CatLook: Hashable, Codable, Sendable {
    public enum Coat: Int, Codable, Sendable, CaseIterable { case ginger, cream, grey, black, calico, brown }
    public var coat: Coat
    /// 0 plain, 1 stripes, 2 patches, 3 socks
    public var marks: Int
    public init(coat: Coat = .ginger, marks: Int = 1) { self.coat = coat; self.marks = marks }

    var base: Tone {
        switch coat { case .ginger: 0xF2B274; case .cream: 0xFBEEDB; case .grey: 0xB9B6BC; case .black: 0x6A6069; case .calico: 0xFCF3E6; case .brown: 0xB88E6E }
    }
    var mark: Tone {
        switch coat { case .ginger: 0xD98A4C; case .cream: 0xD9B595; case .grey: 0x8F8B95; case .black: 0x4E454F; case .calico: 0xE79D5E; case .brown: 0x8A6248 }
    }
    var belly: Tone { coat == .black ? 0x8A7F88 : 0xFFF7EA }
}

/// Everything the cat can be seen doing. Each is a short loop of drawn frames.
public enum CatAct: String, Hashable, Codable, Sendable, CaseIterable {
    case sit, walk, sleep, wash, stretch, knead, bat, loaf
    public var frames: Int {
        switch self { case .sit, .sleep, .loaf: 10; case .walk: 8; case .wash, .knead, .bat: 8; case .stretch: 12 }
    }
}

extension Pen {
    /// Canvas 120 × 110, feet at y ≈ 100. `t` runs 0 ..< 1 through the loop.
    func cat(_ look: CatLook, _ act: CatAct, _ t: CGFloat) {
        let wave = sin(t * 2 * .pi), slow = sin(t * 2 * .pi + 0.8)
        let coat = look.base
        func stripes(_ list: [[(CGFloat, CGFloat)]]) { if look.marks == 1 { for s in list { line(s, 1.5, look.mark) } } }
        func patch(_ p: CGPath) { if look.marks == 2 || look.coat == .calico { paint(p, look.mark) } }
        func tail(_ pts: [(CGFloat, CGFloat)]) { tube(pts, 9.5, coat) ; if look.marks == 1, let e = pts.last { dot(e.0, e.1, 4, look.mark) } }
        func paw(_ x: CGFloat, _ y: CGFloat) { shape(oval(x, y, 6.2, 4.8), look.marks == 3 ? look.belly : coat, shade: 0.1, line: 0.85) }

        func head(_ x: CGFloat, _ y: CGFloat, tilt: CGFloat = 0, eyes: Int = 0) {
            rotated(tilt, x, y) {
                let blink = eyes == 0 && t > 0.86
                for s in [-1, 1] as [CGFloat] {
                    shape(blob([(x + s * 20, y - 4), (x + s * 19.5, y - 22), (x + s * 5, y - 15)], tension: 0.35), coat, shade: 0)
                    paint(blob([(x + s * 17, y - 9), (x + s * 17, y - 17.5), (x + s * 10, y - 14)], tension: 0.3), Hue.blush.alpha(0.8))
                }
                let skull = blob([(x, y - 16.5), (x + 17, y - 11), (x + 23.5, y + 3), (x + 16, y + 14.5), (x, y + 17), (x - 16, y + 14.5), (x - 23.5, y + 3), (x - 17, y - 11)])
                shape(skull, coat, shade: 0.09) {
                    stripes([[(x, y - 17), (x, y - 9)], [(x - 6.5, y - 16), (x - 5.5, y - 10)], [(x + 6.5, y - 16), (x + 5.5, y - 10)]])
                    patch(oval(x + 13, y - 9, 12, 10))
                    paint(oval(x, y + 11, 11.5, 8), look.belly.alpha(0.9))
                }
                for s in [-1, 1] as [CGFloat] {
                    if blink || eyes == 1 { line([(x + s * 13, y + 2.5), (x + s * 9, y + 4.6), (x + s * 5.5, y + 2.5)], 0.95) } else if eyes == 2 { line([(x + s * 13, y + 4), (x + s * 9, y + 1), (x + s * 5.5, y + 4)], 0.95) } else { paint(oval(x + s * 9, y + 2.5, 2.3, 2.9), Hue.ink.deep) }
                    paint(oval(x + s * 15.5, y + 8, 3.6, 2.1), Hue.rose.alpha(0.5))
                }
                paint(oval(x, y + 7, 1.9, 1.3), Hue.brick)
                line([(x - 4, y + 10.6), (x - 1.8, y + 11.4), (x, y + 8.6), (x + 1.8, y + 11.4), (x + 4, y + 10.6)], 0.65)
            }
        }

        switch act {
        case .sit:
            tail([(82, 92), (98, 88), (100 + wave * 2, 72), (93 + wave * 5, 60)])
            shape(blob([(60, 44 - wave * 0.8), (78, 60), (86, 84), (76, 100), (44, 100), (34, 84), (42, 60)]), coat) {
                stripes([[(84, 72), (74, 73)], [(86, 82), (75, 83)]])
                patch(oval(78, 80, 13, 16))
                paint(oval(60, 80, 12, 17), look.belly.alpha(0.9))
            }
            paw(50, 99); paw(70, 99)
            head(60, 36 - wave * 1.1, tilt: slow * 2)
        case .walk:
            let bob = abs(wave) * 2
            tail([(92, 66 - bob), (106, 56), (104 + wave * 4, 38), (98 + wave * 6, 28)])
            for (x, phase) in [(42, 0.0), (56, 0.5), (78, 0.25), (90, 0.75)] as [(CGFloat, CGFloat)] {
                let a = sin((t + phase) * 2 * .pi), lift = max(0, cos((t + phase) * 2 * .pi)) * 5
                tube([(x, 76 - bob), (x + a * 4, 88 - lift * 0.5), (x + a * 8, 97 - lift)], 9, look.marks == 3 ? look.belly : coat, line: 0.85)
            }
            shape(blob([(34, 64 - bob), (48, 52 - bob), (78, 50 - bob), (97, 60 - bob), (97, 78 - bob), (80, 87 - bob), (48, 86 - bob), (35, 78 - bob)]), coat) {
                stripes([[(64, 50 - bob), (64, 62 - bob)], [(74, 50 - bob), (74, 62 - bob)], [(84, 52 - bob), (83, 63 - bob)]])
                patch(oval(78, 58 - bob, 14, 11))
            }
            head(32, 50 - bob * 1.4, tilt: wave * 2)
        case .sleep, .loaf:
            let up = wave * 1.4
            if act == .sleep {
                shape(blob([(22, 84), (34, 66 - up), (64, 58 - up * 1.3), (94, 66 - up), (104, 84), (92, 99), (36, 100)]), coat) {
                    stripes([[(70, 58 - up), (72, 68 - up)], [(81, 60 - up), (82, 70 - up)], [(91, 65 - up), (90, 74 - up)]])
                    patch(oval(84, 72, 16, 13))
                }
                tail([(100, 88), (84, 102), (58, 102), (46, 97)])
                head(36, 80 - up * 0.4, tilt: -6, eyes: 1)
            } else {
                shape(blob([(24, 86), (34, 66 - up), (62, 60 - up), (92, 66 - up), (100, 86), (90, 100), (34, 100)]), coat) {
                    stripes([[(70, 60 - up), (71, 70 - up)], [(81, 62 - up), (81, 72 - up)]])
                    patch(oval(82, 74, 15, 13))
                }
                head(44, 60 - up, tilt: slow, eyes: t > 0.6 ? 1 : 0)
            }
        case .wash:
            tail([(82, 94), (100, 94), (106, 84)])
            shape(blob([(60, 44), (78, 60), (86, 84), (76, 100), (44, 100), (34, 84), (42, 60)]), coat) { patch(oval(78, 80, 13, 16)); paint(oval(60, 82, 12, 16), look.belly.alpha(0.9)) }
            paw(70, 99)
            head(60 - wave * 2, 38 + wave * 2, tilt: -10 + wave * 6, eyes: 1)
            tube([(46, 78), (36, 64), (44 + wave * 3, 50 + wave * 5)], 9, look.marks == 3 ? look.belly : coat, line: 0.85)
        case .stretch:
            let k = (1 - cos(t * 2 * .pi)) / 2
            tail([(94, 62 - k * 6), (106, 48 - k * 10), (102, 30 - k * 8)])
            for x in [84, 94] as [CGFloat] { tube([(x, 74), (x + 1, 97)], 9, coat, line: 0.85) }
            shape(blob([(30 - k * 4, 82 + k * 6), (50, 66 + k * 8), (80, 50 - k * 4), (98, 58 - k * 3), (98, 76), (78, 84), (50, 92), (32, 94)]), coat) { stripes([[(72, 54), (75, 64)], [(82, 50), (84, 61)]]) }
            for x in [0, 9] as [CGFloat] { tube([(44 + x, 88), (26 + x - k * 10, 97)], 9, coat, line: 0.85) }
            head(34 - k * 4, 70 + k * 10, tilt: -6 * k, eyes: k > 0.4 ? 1 : 0)
        case .knead:
            tail([(96, 84), (108, 72), (102 + wave * 3, 58)])
            shape(blob([(30, 80), (46, 62), (78, 58), (100, 74), (100, 94), (84, 100), (40, 100)]), coat) { stripes([[(70, 58), (71, 69)], [(81, 61), (81, 71)]]); patch(oval(84, 74, 14, 12)) }
            paw(34, 98 - max(0, wave) * 6)
            paw(50, 98 - max(0, -wave) * 6)
            head(40, 60 + abs(wave) * 1.2, tilt: wave * 3, eyes: 1)
        case .bat:
            tail([(82, 92), (100, 90), (104 + wave * 4, 74)])
            shape(blob([(60, 44), (78, 60), (86, 84), (76, 100), (44, 100), (34, 84), (42, 60)]), coat) { patch(oval(78, 80, 13, 16)); paint(oval(60, 82, 12, 16), look.belly.alpha(0.9)) }
            paw(70, 99)
            head(58, 38, tilt: -6 + wave * 3)
            tube([(44, 70), (28, 64 + wave * 4), (16 + wave * 2, 54 + wave * 12)], 9, coat, line: 0.85)
        }
    }
}
