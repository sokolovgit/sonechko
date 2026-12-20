import CoreGraphics
import Foundation
import HearthInk

/// Signs, cards and small pictures around the old wall.
extension Pen {
    // MARK: The way there

    /// Painted by the children, so of course it's a castle. The crown hangs there while an afternoon waits for her. Canvas 100 × 140.
    func signpost(waiting: Bool) {
        weight = 2
        paint(oval(50, 132, 32, 6), Hue.walnut.alpha(0.2))
        wood(box(44, 22, 12, 110, 2), Hue.bark, grain: 1, vertical: true)
        for (x, t) in [(30, Hue.leaf), (39, Hue.sage), (62, Hue.leaf)] as [(CGFloat, Tone)] { leafAt(x, 132, x < 50 ? -112 : -68, 15, t) }
        rotated(-3, 50, 50) {
            wood(poly([(6, 32), (74, 30), (96, 51), (74, 72), (6, 70)]), Hue.sand, grain: 1, shade: 0.08)
            for (x, y) in [(13, 38), (13, 63)] as [(CGFloat, CGFloat)] { dot(x, y, 1.5) }
            moved(20, 34, scale: 0.34) { crayonCastle() }
        }
        // A bucket stands at its foot, in case somebody forgets theirs.
        moved(62, 104, scale: 0.3) { toolItem(3) }
        guard waiting else { return }
        rotated(9, 50, 20) { shape(poly([(33, 28), (29, 7), (41, 16), (50, 2), (59, 16), (71, 7), (67, 28)]), Hue.sunshine, shade: 0.08, line: 0.9); dot(50, 19, 2.6, Hue.terracotta) }
    }

    /// One of the pits of an afternoon: finished, the one she's in, or still lawn. Canvas 100 × 100.
    func pitMark(_ state: WallArt.Mark) {
        weight = 3.4
        switch state {
        case .later:
            shape(blob([(10, 70), (26, 60), (50, 57), (74, 60), (90, 70), (74, 80), (50, 83), (26, 80)], tension: 0.6), Hue.sage, shade: 0.1, line: 0.8)
            for x in [34, 50, 66] as [CGFloat] { for d in [-6, 0, 6] as [CGFloat] { line([(x + d * 0.5, 70), (x + d, 54)], 0.8, Hue.forest) } }
        case .now, .done:
            shape(blob([(6, 68), (24, 54), (50, 50), (76, 54), (94, 68), (76, 84), (50, 88), (24, 84)], tension: 0.6), Ground.tone(2), shade: 0.08)
            shape(oval(50, 68, 30, 11), Ground.tone(5), shade: 0, line: 0.8)
            if state == .now { moved(26, 4, scale: 0.62) { toolItem(4) } } else { line([(50, 68), (50, 12)], 1.3, Hue.bark); shape(blob([(51, 12), (84, 20), (72, 29), (82, 38), (51, 38)], tension: 0.3), Hue.leaf, shade: 0.06, line: 0.9) }
        }
    }

    // MARK: Crayons

    private func crayon(_ pts: [(CGFloat, CGFloat)], _ tone: Tone, smooth: Bool = false) {
        let keep = wander
        wander = 1.5
        line(pts, 2, tone.alpha(0.75), smooth: smooth); line(pts.map { ($0.0 + 0.9, $0.1 + 0.7) }, 1.3, tone.alpha(0.6), smooth: smooth)
        wander = keep
    }

    /// About 130 × 110, standing on y = 110.
    private func crayonCastle() {
        crayon([(4, 108), (4, 40), (12, 40), (12, 30), (20, 30), (20, 40), (28, 40), (28, 30), (36, 30), (36, 108)], Hue.terracotta)
        crayon([(94, 108), (94, 40), (102, 40), (102, 30), (110, 30), (110, 40), (118, 40), (118, 30), (126, 30), (126, 108)], Hue.terracotta)
        crayon([(36, 66), (48, 66), (48, 56), (58, 56), (58, 66), (72, 66), (72, 56), (82, 56), (82, 66), (94, 66)], Hue.terracotta)
        crayon([(54, 108), (54, 92), (65, 80), (76, 92), (76, 108)], Hue.sea, smooth: true)
        for x in [20, 110] as [CGFloat] { crayon([(x, 30), (x, 8)], Hue.bark); crayon([(x, 8), (x + 18, 14), (x, 20)], Hue.sea) }
        for x in [15, 105] as [CGFloat] { crayon([(x, 56), (x + 9, 56), (x + 9, 68), (x, 68), (x, 56)], Hue.sea) }
    }

    /// What's really there, and what the children have added. Canvas 300 × 170.
    func invitation() {
        weight = 1.6
        paint(box(-4, -4, 308, 178, 0), 0xFFF9EA)
        // The sun, a cloud and a dragon, all in wax.
        crayon((0...14).map { i in let a = CGFloat(i) / 14 * 2 * .pi; return (44 + cos(a) * 15, 36 + sin(a) * 15) }, Hue.honey, smooth: true)
        for k in 0..<8 { let a = CGFloat(k) / 8 * 2 * .pi + 0.2; crayon([(44 + cos(a) * 21, 36 + sin(a) * 21), (44 + cos(a) * 31, 36 + sin(a) * 31)], Hue.honey) }
        crayon([(38, 38), (44, 43), (51, 37)], Hue.honey, smooth: true); dot(39, 32, 1.8, Hue.honey); dot(49, 32, 1.8, Hue.honey)
        moved(76, 4, scale: 1.14) { crayonCastle() }
        crayon([(250, 62), (262, 54), (279, 59), (287, 67), (276, 74), (266, 76), (267, 90), (277, 104), (275, 120), (266, 121), (262, 111), (250, 111), (248, 121), (239, 121), (237, 106), (228, 114), (226, 122), (221, 108), (235, 92), (246, 78), (250, 62)], Hue.moss, smooth: true)
        crayon([(249, 64), (241, 62), (244, 73), (234, 74), (238, 84), (227, 88), (231, 96)], Hue.terracotta); crayon([(252, 94), (240, 76), (258, 84), (262, 94), (252, 94)], Hue.sea)
        dot(267, 63, 2.1, Hue.forest); crayon([(266, 72), (274, 71), (280, 67)], Hue.forest, smooth: true); crayon([(289, 62), (298, 56), (294, 66), (300, 70), (290, 71)], Hue.honey)
        // The wall itself, at the foot of it.
        paint(blob([(-10, 180), (-10, 132), (70, 124), (150, 127), (230, 123), (310, 133), (310, 180)], tension: 0.5), 0xA7C27F)
        smallWall(88, 150)
        for (i, x) in [30, 56, 258].enumerated() { let x = CGFloat(x); crayon([(x, 160), (x, 142)], [Hue.terracotta, Hue.sea, Hue.plum][i]); crayon([(x - 8, 152), (x, 146), (x + 8, 150)], [Hue.terracotta, Hue.sea, Hue.plum][i]); outline(oval(x, 135, 6, 6), 1.4, Hue.walnut); crayon([(x - 6, 129), (x - 6, 122), (x - 2, 126), (x, 120), (x + 3, 126), (x + 7, 122), (x + 6, 129)], Hue.honey) }
        football(284, 156, 8)
    }

    private func smallWall(_ x: CGFloat, _ y: CGFloat) {
        paint(oval(x + 62, y, 72, 5), Hue.walnut.alpha(0.25))
        masonry(poly([(x, y), (x + 1, y - 18), (x + 14, y - 20), (x + 16, y - 33), (x + 46, y - 35), (x + 50, y - 42), (x + 84, y - 41), (x + 88, y - 30), (x + 110, y - 28), (x + 112, y - 14), (x + 124, y - 12), (x + 126, y)]), 8)
        for (k, dx) in [22, 60, 70, 98].enumerated() { for d in [-3, 1, 4] as [CGFloat] { let top = y - [33, 41, 41, 29][k]; line([(x + CGFloat(dx) + d, top), (x + CGFloat(dx) + d * 1.6, top - 8)], 0.8, Hue.moss) } }
    }

    // MARK: Small things in the air

    /// A lump that flies off when earth comes loose.
    func clod(_ i: Int) {
        let t = [Ground.tone(2), Ground.tone(3), Ground.tone(4)][i % 3]
        shape(blob((0..<7).map { k in let a = CGFloat(k) / 7 * 2 * .pi, d = 26 + chance(i, k) * 18; return (50 + cos(a) * d, 50 + sin(a) * d * 0.86) }, tension: 0.6), t, shade: 0.2, line: 1.5)
        dot(40, 42, 4, t.light)
    }

    /// Comes up, looks around and goes down again. Canvas 100 × 100.
    func surprisedWorm() { worm(46, 74, 1.75) }
}
