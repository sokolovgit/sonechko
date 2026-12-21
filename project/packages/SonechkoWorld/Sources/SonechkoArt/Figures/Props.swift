import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import simd

/// Things people hold. They're made of the same solids, so they turn with the hand, and those that should stay upright do.
enum Prop: Sendable { case none, mug, book, spoon, needles, broom, hammer, can, box }

/// The drawings for them.
struct PropPapers: Sendable {
    fileprivate let cream: Int, tea: Int, wood: Int, bark: Int, terracotta: Int, page: Int, sage: Int, honey: Int, slate: Int, teal: Int, sea: Int, sky: Int, steam: Int, side: Int, lid: Int
    fileprivate let ink: Int, shade: Int

    init(_ add: (Cutout) -> Int, ink: Int, shade: Int) {
        self.ink = ink
        self.shade = shade
        cream = add(.wrapped(around: 42, 12, on: Hue.cream) { $0.paint($0.box(-24, 5, 48, 2.6, 0), Hue.teal) })
        tea = add(.plain(Hue.bark))
        wood = add(.plain(Hue.wood))
        bark = add(.plain(Hue.bark))
        terracotta = add(.plain(Hue.terracotta))
        page = add(.drawing(20, 24) { p in
            p.paint(p.box(-10, -12, 20, 24, 0), Hue.cream)
            for y in stride(from: CGFloat(-8), through: 8, by: 3.2) { p.line([(-7, y), (6.5, y + 0.3)], 0.35, Hue.sand.shade) }
        })
        sage = add(.wrapped(around: 90, 26, on: Fabric.sage.base) { p in for x in stride(from: CGFloat(-45), to: 45, by: 5.6) { p.paint(p.box(x, -1, 2.2, 28, 0), Fabric.sage.accent.alpha(0.75)) } })
        honey = add(.wrapped(around: 50, 16, on: Hue.honey) { p in for x in stride(from: CGFloat(-25), to: 25, by: 3.4) { p.line([(x, 1), (x, 15)], 0.4, Hue.honey.deep) } })
        slate = add(.plain(Hue.slate))
        teal = add(.plain(Hue.teal))
        sea = add(.plain(Hue.teal.shade))
        sky = add(.plain(Hue.sky.shade))
        steam = add(.line(Hue.white.alpha(0.85)))
        side = add(.drawing(38, 27) { p in
            p.paint(p.box(-19, -13.5, 38, 27, 0), Hue.sand)
            for y in [-5, 4] as [CGFloat] { p.line([(-17, y), (17, y + 0.4)], 0.45, Hue.sand.deep.alpha(0.6)) }
            p.shape(p.box(-5, -15, 10, 30, 0), Hue.oat, shade: 0, line: 0.5)
        })
        lid = add(.drawing(38, 27) { p in
            p.paint(p.box(-19, -13.5, 38, 27, 0), Hue.sand.light)
            p.shape(p.box(-5, -15, 10, 30, 0), Hue.oat, shade: 0, line: 0.5)
        })
    }
}

extension PropPapers {
    private func round(_ id: Int, _ p: Profile, _ f: Frame, _ paper: Int, order: Float = 0, wraps: Bool = false, shade depth: Float = 2, form: Solid.Form = .tube) -> Solid {
        var s = Solid(id, form, p.rings(f), order: order, fill: paper)
        s.ends = .zero
        if wraps { s.wrap = paper }
        s.shade = .init(shade, depth: depth)
        s.ink = .init(ink, width: 1.6, seed: id)
        return s
    }
    private func stick(_ id: Int, _ a: V3, _ b: V3, _ wide: Float, _ paper: Int, order: Float = 0) -> Solid {
        let way = simd_normalize(b - a), across = simd_normalize(simd_cross(way, abs(way.z) < 0.9 ? V3(0, 0, 1) : V3(1, 0, 0)))
        var s = Solid(id, .tube, .along([a, (a + b) / 2, b], [V2(wide, wide), V2(wide, wide), V2(wide, wide)], cuts: 1, side: across), order: order, fill: paper)
        s.ends = V2(0.8, 0.8)
        s.ink = .init(ink, width: 1.3, seed: id)
        return s
    }
    /// A flat thing with a drawing on it, like a page or the side of a box. The corners go round clockwise from the top left.
    private func card(_ id: Int, _ c: [V3], _ paper: Int, order: Float = 0, line: Float = 1.6) -> Solid {
        let top = Ring((c[0] + c[1]) / 2, side: (c[1] - c[0]) / 2, front: .zero), low = Ring((c[3] + c[2]) / 2, side: (c[2] - c[3]) / 2, front: .zero)
        var s = Solid(id, .card, [top, low], order: order, fill: paper)
        s.ink = .init(ink, width: line, seed: id)
        return s
    }

    /// - Parameters:
    ///   - right: the hand on our right, `left` the other one.
    ///   - body: where the person stands and looks.
    ///   - tip: degrees a mug is tipped towards the mouth, or a hammer swung back about the wrist.
    ///   - t: seconds, for steam and drops.
    func solids(_ prop: Prop, left: V3, right: V3, body: Frame, tip: Float = 0, t: Float) -> [Solid] {
        let up = body.axes.columns.1, ahead = body.axes.columns.2, aside = body.axes.columns.0
        switch prop {
        case .none: return []
        case .mug:
            let f = Frame(right + up * 1.5 + ahead * 2 - aside * 8, axes: body.axes).turned(nod: -tip, about: V3(0, 5, -6))
            let cup = Profile([V2(6.8, 6.4), V2(6.6, 1), V2(5.4, -5)], rows: 5, depth: 1), brew = Profile([V2(0.4, 6), V2(5.4, 5.6)], rows: 3, depth: 1)
            var out = [round(70, cup, f, cream, order: 1, wraps: true), round(71, brew, f, tea, order: 1.5, shade: 0)]
            out[1].ink = nil
            for k in 0..<2 {
                // Steam rises, sways and fades.
                let u = (t * 0.45 + Float(k) * 0.5).truncatingRemainder(dividingBy: 1), base = f.at + up * (8 + 12 * u) + aside * (Float(k) * 4 - 2)
                var s = Solid(72 + k, .tube, [Ring(base, side: aside * 0.1, front: ahead * 0.1), Ring(base + up * 0.1, side: aside * 0.1, front: ahead * 0.1)], order: 2, fill: cream)
                s.form = .line
                s.rings = (0...4).map { i in let y = Float(i) * 1.7; return Ring(base + up * y + aside * (sin(y * 0.8 + t * 3 + Float(k) * 2) * 1.3), side: aside, front: ahead) }
                s.ink = .init(steam, width: 1.5 * window(u, 0, 1, rise: 0.3, fall: 0.5), seed: 72 + k)
                out.append(s)
            }
            return out
        case .book:
            let middle: V3 = (left + right) / 2, tip: V3 = up * 12.5 - ahead * 5, wide: V3 = simd_normalize(right - left)
            let spine: V3 = middle + up * 3 + ahead * 2
            var out: [Solid] = []
            for s in [-1, 1] as [Float] {
                // Open towards the reader, so the spine is the point that's furthest away.
                let edge: V3 = spine + wide * (19 * s) - ahead * 6, a: V3 = s < 0 ? edge : spine, b: V3 = s < 0 ? spine : edge
                let cover: [V3] = [a + tip, b + tip, b - tip, a - tip], nearer: V3 = ahead * -1.6
                let pages = cover.map { (c: V3) -> V3 in c + nearer + (middle - c) * 0.07 }
                let id = s < 0 ? 70 : 72
                // Behind the fingers. Only the reader sees the pages.
                out += [card(id, cover, terracotta, order: -6), card(id + 1, [pages[1], pages[0], pages[3], pages[2]], page, order: -5, line: 0.9)]
            }
            return out
        case .spoon:
            return [stick(70, right + up * 9, right - up * 23 - aside * 3 + ahead * 4, 1.5, bark, order: 1)]
        case .needles:
            let m = (left + right) / 2
            let knit = Profile([V2(11.5, 1), V2(13, -8), V2(14.5, -17), V2(12, -21)], rows: 6, depth: 0.35)
            let low = ahead - up * 6, high = up * 13 + ahead * 5
            let one = stick(71, left - aside * 5 + low, right + aside + high, 0.9, bark, order: 2), two = stick(72, right + aside * 5 + low, left - aside + high, 0.9, bark, order: 2.4)
            return [round(70, knit, Frame(m + ahead * 3, axes: body.axes), sage, order: 0.5, wraps: true), one, two]
        case .broom:
            let way = simd_normalize(right - left), down: Float = (right.y - 13) / max(0.2, -way.y)
            let foot = right + way * down, head = left - way * 20
            let bristles = Profile([V2(4, 2), V2(6.5, -4), V2(9.5, -12)], rows: 5, depth: 0.6), brush = Frame(foot, axes: simd_float3x3(aside, -way, simd_cross(aside, -way)))
            return [stick(70, head, foot, 1.5, bark, order: 1), round(71, bristles, brush, honey, order: 1.5, wraps: true)]
        case .hammer:
            // It swings in a plane between ahead and aside, so that from the front its arc can be seen. The face looks where it goes.
            let back = simd_normalize(aside * 0.6 - ahead * 0.8), a = tip.radians, way = up * cos(a) + back * sin(a), goes = up * sin(a) - back * cos(a)
            let end = right + way * 21
            return [stick(70, right - way * 5, end, 1.6, bark, order: 1), stick(71, end - goes * 6, end + goes * 7, 4, slate, order: 2)]
        case .can:
            let f = Frame(right + aside * 7 - up * 6 + ahead * 2, axes: body.axes).turned(tilt: 14), spout = f(19, 9, 0)
            var out = [round(70, Profile([V2(8.6, 9), V2(9.4, 0), V2(9, -8.6)], rows: 5, depth: 0.95), f, teal, order: 1, shade: 3), stick(71, f(8, -4, 0), spout, 2, sea, order: 0.4)]
            for k in 0..<4 {
                let u = (t * 1.1 + Float(k) / 4).truncatingRemainder(dividingBy: 1), fall: Float = u * 3 + u * u * 40
                let at = spout + aside * (1 + u * 7) - up * fall, drop = Profile([V2(0, 1.9), V2(1.2, -0.4), V2(0, -1.5)], rows: 5)
                out.append(Solid(74 + k, .egg, drop.rings(Frame(at, axes: body.axes)), order: 2, fill: sky))
            }
            return out
        case .box:
            let middle: V3 = (left + right) / 2, m: V3 = middle + up * 7 + ahead * 7, x: V3 = aside * 19, y: V3 = up * 13.5, z: V3 = ahead * 11
            func wall(_ id: Int, _ at: V3, _ r: V3, _ u: V3, _ paper: Int, _ out: V3) -> Solid {
                let a = at - r, b = at + r
                return card(id, [a + u, b + u, b - u, a - u], paper, order: 0.5 + out.z)
            }
            let faces = [wall(70, m + z, x, y, side, ahead), wall(71, m - z, -x, y, side, -ahead), wall(72, m + x, -z, y, side, aside), wall(73, m - x, z, y, side, -aside)]
            return faces + [wall(74, m + y, x, -z, lid, up)]
        }
    }
}
