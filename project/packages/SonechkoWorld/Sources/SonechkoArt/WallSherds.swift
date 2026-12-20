import CoreGraphics
import Foundation
import HearthInk

/// What stays in the sieve: terracotta outside, cream where somebody painted it.
extension Pen {
    func sherdItem(_ tier: Int) {
        switch tier {
        case 1: crumbOfClay()
        case 2: oneSherd()
        case 3: twoThatFit()
        case 4: halfACup()
        case 5: mendedBowl()
        case 6: tallPot()
        default: greatJar()
        }
    }

    private var clay: Tone { Hue.terracotta }
    private var break_: Tone { 0xC06A50 }

    private func crumbOfClay() {
        shape(blob([(30, 62), (36, 44), (52, 37), (66, 46), (70, 60), (58, 72), (40, 73)], tension: 0.3), clay) { paint(blob([(34, 56), (40, 45), (52, 41), (50, 48), (41, 54)], tension: 0.5), clay.light) }
        shape(blob([(72, 76), (80, 70), (86, 77), (79, 83)], tension: 0.3), clay, line: 0.9)
        shape(blob([(20, 80), (27, 75), (32, 81), (25, 86)], tension: 0.3), Hue.cream, line: 0.9)
        dot(44, 85, 2.2, clay.deep); dot(64, 85, 1.7, clay.deep)
    }

    private func oneSherd() {
        let edge = blob([(14, 34), (40, 20), (74, 18), (90, 28), (80, 48), (70, 66), (56, 84), (42, 70), (26, 58)], tension: 0.22)
        moved(2.5, 5) { shape(edge, break_, shade: 0) }
        shape(edge, clay) {
            paint(blob([(6, 44), (40, 30), (74, 27), (96, 36), (94, 46), (74, 38), (42, 42), (14, 56)], tension: 0.4), Hue.cream)
            for (x, y) in [(32, 41), (48, 36), (64, 34), (79, 36)] as [(CGFloat, CGFloat)] { dot(x, y, 3, clay.deep) }
        }
    }

    private func twoThatFit() {
        let left: [(CGFloat, CGFloat)] = [(6, 46), (16, 24), (40, 14)], bite: [(CGFloat, CGFloat)] = [(46, 30), (36, 42), (48, 54), (40, 70)]
        func half(_ p: CGPath) {
            moved(2, 4.5) { shape(p, break_, shade: 0) }
            shape(p, clay) { paint(blob([(-6, 50), (24, 40), (60, 38), (110, 48), (110, 60), (60, 50), (26, 52), (-4, 62)], tension: 0.5), Hue.cream) }
        }
        moved(-1, 4) { half(poly(left + bite + [(22, 72)])) }
        moved(9, 12) { half(poly([(44, 8), (66, 12), (82, 30), (84, 54), (70, 72), (44, 72)] + bite.reversed().map { ($0.0 + 4, $0.1 - 2) })) }
        for (a, b) in [((58, 8), (62, 1)), ((68, 12), (76, 7))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { line([a, b], 1.1, Hue.honey.deep) }
    }

    private func halfACup() {
        tube([(26, 36), (10, 35), (6, 52), (12, 67), (28, 68)], 8, clay.shade)
        let body = poly([(20, 26), (74, 26), (66, 38), (78, 50), (64, 60), (70, 74), (58, 88), (36, 88), (26, 76)])
        shape(blob([(20, 26), (30, 18), (50, 15), (70, 18), (78, 26), (50, 36)], tension: 0.6), break_, shade: 0)
        moved(3.5, 1.5) { shape(body, break_, shade: 0) }
        shape(body, clay) {
            paint(box(10, 40, 80, 18, 0), Hue.cream)
            line((0..<9).map { (18 + CGFloat($0) * 8, $0.isMultiple(of: 2) ? 53 : 45) }, 1.5, clay.deep)
            line([(27, 32), (32, 84)], 1.6, clay.light)
        }
        tube([(20, 26), (46, 31), (73, 26)], 5, Hue.cream, line: 0.8)
    }

    private func mendedBowl() {
        shape(box(36, 78, 30, 11, 3), clay.shade)
        shape(blob([(6, 36), (94, 36), (84, 66), (62, 82), (38, 82), (16, 66)], tension: 0.42), clay) {
            paint(blob([(4, 44), (50, 54), (96, 44), (94, 56), (50, 67), (8, 56)], tension: 0.5), Hue.cream)
            for x in [20, 35, 50, 65, 80] as [CGFloat] { let d = abs(x - 50) * 0.14; dot(x, 60 - d, 3.2, clay.deep) }
        }
        shape(oval(50, 36, 45, 12), Hue.cream, shade: 0); paint(oval(50, 38, 37, 8), break_)
        // Where it was put together again.
        for seam in [[(30, 45), (36, 58), (29, 70), (38, 82)], [(36, 58), (50, 62), (58, 56), (70, 63), (78, 72)], [(58, 56), (62, 46)]] as [[(CGFloat, CGFloat)]] { line(seam, 2, Hue.brass, smooth: false) }
    }

    private func tallPot() {
        paint(oval(54, 92, 26, 4.5), Hue.walnut.alpha(0.16))
        rotated(7, 50, 92) {
            for s in [-1, 1] as [CGFloat] { tube([(50 + s * 12, 18), (50 + s * 25, 18), (50 + s * 29, 30), (50 + s * 19, 40)], 5.5, clay.shade, line: 0.9) }
            shape(blob([(36, 10), (64, 10), (61, 24), (70, 40), (73, 60), (66, 82), (60, 92), (40, 92), (34, 82), (27, 60), (30, 40), (39, 24)], tension: 0.5), clay) {
                paint(box(10, 41, 80, 21, 0), Hue.cream)
                line((0..<9).map { (20 + CGFloat($0) * 8, $0.isMultiple(of: 2) ? 57 : 46) }, 1.8, clay.deep, smooth: false)
                paint(box(10, 78, 80, 4, 0), Hue.cream)
            }
            shape(oval(50, 10, 15, 5), break_, shade: 0)
        }
    }

    private func greatJar() {
        for s in [-1, 1] as [CGFloat] { tube([(50 + s * 17, 21), (50 + s * 36, 18), (50 + s * 44, 31), (50 + s * 37, 47)], 7.5, clay.shade) }
        shape(blob([(34, 16), (66, 16), (68, 25), (86, 38), (90, 58), (78, 82), (62, 95), (38, 95), (22, 82), (10, 58), (14, 38), (32, 25)], tension: 0.5), clay, shade: 0.12) {
            paint(blob([(0, 36), (50, 44), (100, 36), (100, 60), (50, 70), (0, 60)], tension: 0.5), Hue.cream)
            line((0..<13).map { i in let x = 4 + CGFloat(i) * 7.7; return (x, 53 + (i.isMultiple(of: 2) ? 5 : -5) - abs(x - 50) * 0.12) }, 2.2, clay.deep)
            paint(blob([(0, 78), (50, 86), (100, 78), (100, 82), (50, 90), (0, 82)], tension: 0.5), Hue.cream)
        }
        shape(oval(50, 15, 21, 6.5), Hue.cream, shade: 0); paint(oval(50, 16, 15, 3.8), break_.deep)
        for seam in [[(30, 27), (36, 40), (27, 54), (34, 70), (26, 84)], [(34, 70), (52, 76), (60, 92)], [(36, 40), (56, 34), (70, 27)]] as [[(CGFloat, CGFloat)]] { line(seam, 1.8, Hue.brass, smooth: false) }
    }

    // MARK: Where sherds come from

    func sieve() {
        for (x, y, r) in [(22, 76, 2.6), (33, 86, 2), (44, 79, 3), (56, 88, 2.4), (67, 78, 2.8), (79, 84, 2), (50, 95, 2), (28, 95, 1.6), (72, 94, 1.7)] as [(CGFloat, CGFloat, CGFloat)] { dot(x, y, r, Hue.earth) }
        // The hoop, then the mesh with what stayed in it.
        shape(blob([(3, 42), (97, 42), (95, 56), (78, 67), (50, 71), (22, 67), (5, 56)], tension: 0.45), clay, shade: 0.12) { paint(blob([(0, 52), (50, 66), (100, 52), (100, 57), (50, 71), (0, 57)], tension: 0.6), Hue.cream) }
        shape(oval(50, 41, 47, 21), clay.light, shade: 0)
        shape(oval(50, 42, 41, 16.5), Hue.white, shade: 0, line: 0.9) {
            for k in stride(from: CGFloat(-40), through: 100, by: 7) { line([(k, 22), (k + 40, 62)], 0.55, Hue.sand.deep, smooth: false); line([(k + 40, 22), (k, 62)], 0.55, Hue.sand.deep, smooth: false) }
            paint(blob([(26, 46), (36, 40), (50, 42), (66, 39), (74, 46), (62, 53), (42, 54)], tension: 0.8), Hue.earth)
        }
        shape(poly([(22, 40), (37, 17), (50, 38), (34, 47)]), clay); line([(30, 30), (43, 30)], 2.6, Hue.cream)
        shape(blob([(54, 43), (60, 24), (79, 27), (77, 45)], tension: 0.25), Hue.cream); dot(67, 35, 3.2, clay.deep)
        shape(blob([(42, 50), (49, 41), (58, 49), (50, 56)], tension: 0.3), clay, line: 0.9)
    }
}
