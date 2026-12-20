import CoreGraphics
import HearthFigure
import HearthInk

/// Knitted on the board, and then somebody's.
extension Garment {
    public static let booties = Garment("Booties", .shoes, shoe: Hue.sky, shaft: Tube(wide: V2(8, 6.8), reach: 0.5) { pen, c in
        pen.band(c, 0, c.height * 0.5, c.tone.light)
        pen.ribs(c, 0, c.height * 0.5, every: 3)
        pen.round(c, c.height * 0.5, 0.7)
    }, toe: { pen, c in
        for y in [8, 11, 14] as [CGFloat] { for x in stride(from: CGFloat(-24), to: 24, by: 3) { pen.line([(x, y), (x + 1.1, y + 1.5), (x + 2.2, y)], 0.4, c.tone.deep) } }
        pen.band(c, c.height * 0.84, c.height, c.tone.light)
    })

    public static let mittens = Garment("Mittens", .accessory, trims: [Body(widths: [V2(0.4, 68), V2(0.4, 60)], shade: 0, base: .sheer, pen: 0, hugs: true) { pen, c in
        pen.line([c.at(-10.5, 5, back: true), c.at(0, 3.4, back: true), c.at(10.5, 5, back: true)], 0.65, Hue.walnut)
    }], hand: Hue.brick)

    /// It was going to be a short one.
    public static let longScarf = Garment("Long scarf", .accessory, trims: [
        Body(widths: [V2(15.4, 66), V2(23, 61.4), V2(23.4, 56.4), V2(18.6, 52)], depth: 0.94, shade: 3, draw: wound),
        Body(widths: [V2(14.4, 72), V2(20.4, 68.4), V2(21, 63), V2(16.4, 58.8)], depth: 0.94, shade: 3, draw: wound),
    ], ends: [
        Strand(path: [V3(-6, 56, 19), V3(-8, 42, 22), V3(-8.6, 28, 22.6), V3(-8.6, 13, 22.4)], wide: [4.8, 5.4, 5.6, 5.8], depth: 0.34, draw: striped),
        Strand(path: [V3(9, 57, 18.4), V3(11.6, 44, 22), V3(12.4, 31, 22.6), V3(12.4, 18, 22.4)], wide: [4.8, 5.4, 5.6, 5.8], depth: 0.34, draw: striped),
    ])
    private static let wound: Drawing = { pen, c in
        c.cover(pen)
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 8) { pen.line([(x, 0), (x + 4, c.height)], 0.45, c.tone.deep) }
        for x in stride(from: -c.around / 2, to: c.around / 2, by: c.around / 5) { pen.paint(pen.poly([(x, -1), (x + 6, -1), (x + 11, c.height + 1), (x + 5, c.height + 1)]), c.tone.clearest([c.second, Hue.white]).alpha(0.9)) }
    }
    private static let striped: Drawing = { pen, c in
        for y in stride(from: c.height * 0.16, to: c.height * 0.8, by: c.height * 0.2) { pen.band(c, y, c.height * 0.075, c.tone.clearest([c.second, Hue.white]).alpha(0.9)) }
        fringed(pen, c)
    }

    public static let cableJumper = Garment("Cable jumper", .top, body: Body(widths: [V2(10, 67.5), V2(17, 63.5), V2(22.6, 47), V2(24, 28), V2(20.4, 20.8), V2(16, 18.8)]) { pen, c in
        for x in stride(from: CGFloat(-3), through: 3, by: 1) { pen.cable(c, x * c.around / 7, c.row(64.5), c.row(25), 7.6) }
        pen.band(c, c.row(25), c.height, c.tone.light)
        pen.ribs(c, c.row(25), c.height + 1, every: 4)
        pen.round(c, c.row(25), 0.6)
    }, trims: [Body(widths: [V2(13, 71), V2(17.4, 68.2), V2(18, 64), V2(14.6, 60.6)], depth: 0.92, shade: 2) { pen, c in pen.ribs(c, 0, c.height, every: 4) }], sleeve: Tube(wide: V2(6, 5.7)) { pen, c in
        for s in [-1, 1] as [CGFloat] { pen.cable(c, s * c.around / 4, 2, c.height * 0.74, 6.6) }
        pen.band(c, c.height * 0.74, c.height, c.tone.light)
        pen.ribs(c, c.height * 0.74, c.height, every: 3.2)
        pen.round(c, c.height * 0.74, 0.6)
    })

    public static let cableCardigan = Garment("Cable cardigan", .coat, body: Body(widths: [V2(10, 67.5), V2(17.4, 63.5), V2(23, 47), V2(24.8, 28), V2(24.6, 18), V2(22, 14.6)], sway: 0.15, base: .sheer) { pen, c in
        let neck = [c.at(7.6, -2), c.at(6.8, 10), c.at(3.4, 19), c.at(0, 24)]
        pen.open(c, neck)
        for s in [-1, 1] as [CGFloat] {
            pen.cable(c, c.at(s * 9.4, 30).0, c.row(58), c.row(18.4), 6)
            pen.cable(c, s * c.around * 0.32, c.row(60), c.row(18.4), 6)
        }
        pen.cable(c, c.around / 2, c.row(60), c.row(18.4), 6)
        pen.cable(c, -c.around / 2, c.row(60), c.row(18.4), 6)
        pen.band(c, c.row(18.4), c.height, c.tone.light)
        pen.ribs(c, c.row(18.4), c.height + 1, every: 4)
        pen.round(c, c.row(18.4), 0.6)
        // One band from hem to hem, round the neck.
        for s in [-1, 1] as [CGFloat] { pen.shape(pen.blob([c.at(s * 7.6, -2), c.at(s * 6.8, 10), c.at(s * 3.4, 19), c.at(0, 24), c.at(s * 5, 22), c.at(s * 10.4, 11), c.at(s * 11.4, -2)], tension: 0.3), c.tone.light, shade: 0, line: 0.75) }
        pen.shape(pen.poly([c.at(-2.6, 24), c.at(2.6, 24), c.at(2.6, 54), c.at(-2.6, 54)]), c.tone.light, shade: 0, line: 0.6)
        for y in [27.5, 35, 42.5] as [CGFloat] { pen.button(c.at(0, y), 1.9, Hue.bark) }
        pockets(pen, c)
    }, sleeve: Tube(wide: V2(6.2, 6)) { pen, c in
        for s in [-1, 1] as [CGFloat] { pen.cable(c, s * c.around / 4, 2, c.height * 0.72, 6.2) }
        pen.band(c, c.height * 0.72, c.height, c.tone.light)
        pen.ribs(c, c.height * 0.72, c.height, every: 3.2)
        pen.round(c, c.height * 0.72, 0.6)
    })

    /// Everything small is in there: a spool of thread, a pencil, and somebody's bear.
    private static func pockets(_ pen: Pen, _ c: Unrolled) {
        let left = c.at(-14.4, 35), right = c.at(14.4, 35)
        pen.line([(left.0 + 3.6, left.1 + 2), (left.0 + 4.6, left.1 - 6)], 1.5, Hue.honey.deep)
        pen.line([(left.0 + 4.6, left.1 - 6), (left.0 + 4.9, left.1 - 7.6)], 0.8)
        pen.shape(pen.box(left.0 - 4.4, left.1 - 4.4, 5.6, 6, 0.8), Hue.brick, shade: 0.1, line: 0.5)
        pen.shape(pen.box(left.0 - 5, left.1 - 5.4, 6.8, 1.7, 0.6), Hue.wood, shade: 0, line: 0.45)
        for s in [-1, 1] as [CGFloat] { pen.shape(pen.oval(right.0 + s * 3, right.1 - 5.6, 1.7, 1.7), Hue.bark, shade: 0, line: 0.5) }
        pen.shape(pen.oval(right.0, right.1 - 2.2, 4.4, 4), Hue.bark, shade: 0.1, line: 0.55)
        for s in [-1, 1] as [CGFloat] { pen.dot(right.0 + s * 1.6, right.1 - 2.8, 0.55) }
        for p in [left, right] { pen.pocket(p, 12.6, 11, c.tone.light) }
    }

    /// Snow, as it falls on jumpers.
    private static let snow = [
        "s..s..s..s..", "............", ".....s......", "..s..s..s...", "...s.s.s....", "....sss.....", ".sssssssss..", "....sss.....", "...s.s.s....", "..s..s..s...", ".....s......", "............", "s..s..s..s..",
    ]
    private static let hills = ["s.....s.....", "ss...sss...s", "sss.sssss.ss", "............", "s..s..s..s.."]

    public static let matchingJumper = Garment("Matching jumper", .top, body: Body(widths: [V2(9.6, 67.5), V2(16.8, 63.5), V2(22, 47), V2(23.6, 28), V2(20, 20.8), V2(15.6, 18.8)]) { pen, c in
        let s: CGFloat = 1.28, tones: [Character: Tone] = ["s": c.tone.clearest([c.second, Hue.white])]
        pen.band(c, -1, c.height + 2, c.tone)
        pen.stitches(hills, round: c, c.row(62), s, tones)
        pen.stitches(snow, round: c, c.row(55.6), s, tones)
        pen.stitches(hills.reversed(), round: c, c.row(37.6), s, tones)
        pen.stitches(["s.....", "......"], round: c, c.row(29.6), s, tones)
        pen.band(c, c.row(24.4), c.height, tones["s"]!)
        pen.ribs(c, c.row(24.4), c.height + 1, every: 4, tones["s"]!.deep)
        pen.round(c, c.row(24.4), 0.6)
    }, trims: [Body(widths: [V2(11.4, 69), V2(15.2, 66.6), V2(15.8, 63.4), V2(13.4, 60.8)], shade: 0, pen: 1.3) { pen, c in
        let tone = c.tone.clearest([c.second, Hue.white])
        pen.band(c, -1, c.height + 2, tone)
        pen.ribs(c, 0, c.height, every: 4, tone.deep)
    }], sleeve: Tube(wide: V2(5.8, 5.4)) { pen, c in
        let s: CGFloat = 1.28, tones: [Character: Tone] = ["s": c.tone.clearest([c.second, Hue.white])]
        pen.band(c, -1, c.height + 2, c.tone)
        pen.stitches(snow, round: c, 3.4, s, tones)
        pen.band(c, c.height * 0.76, c.height, tones["s"]!)
        pen.ribs(c, c.height * 0.76, c.height, every: 3.2, tones["s"]!.deep)
        pen.round(c, c.height * 0.76, 0.6)
    })
}

extension Pen {
    /// Two strands twisted round each other, on a plain strip.
    func cable(_ cloth: Unrolled, _ x: CGFloat, _ from: CGFloat, _ to: CGFloat, _ wide: CGFloat) {
        let half = wide / 2, n = max(1, ((to - from) / (wide * 1.15)).rounded()), step = (to - from) / n
        paint(box(x - half - 1.4, from, wide + 2.8, to - from, 0), cloth.tone)
        for s in [-1, 1] as [CGFloat] { line([(x + s * (half + 1.2), from), (x + s * (half + 1.2), to)], 0.4, cloth.tone.deep) }
        for k in 0..<Int(n) {
            let y = from + CGFloat(k) * step
            let twist: [Spot] = [(x - half, y + step * 0.12), (x - half * 0.3, y + step * 0.05), (x + half * 0.75, y + step * 0.62), (x + half, y + step * 0.98), (x + half * 0.2, y + step * 1.02), (x - half * 0.85, y + step * 0.5)]
            shape(blob(twist, tension: 0.6), cloth.tone.light, shade: 0, line: 0.42)
        }
    }
}
