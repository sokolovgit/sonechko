import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import simd

/// What the cat is made of. How it moves is in `CatLife`.
public struct CatFigure: Sendable {
    public let look: CatLook
    public init(_ look: CatLook) { self.look = look }

    enum Paper: Int, CaseIterable { case coat, sock, nose, ink, shade, body, skull, tail, leg, innerEar, muzzle, mouth, yawn, eye, shut, cheek }
    enum Part: Int { case body, tail, head, nose, leftEar, rightEar, leg = 10, paw = 20 }

    /// A round forehead, a short muzzle and a chin that steps back.
    static let skull = Profile([V2(0, 16.5), V2(17, 11), V2(23.5, -3), V2(16, -14.5), V2(0, -17)], rows: 13, depth: 0.8) { y in 2 + 2 * ramp(y, 0, -7) - 1.5 * ramp(y, -10, -17) }
    static let nose = Profile([V2(0, 1.3), V2(1.9, 0), V2(0, -1.3)], rows: 5, depth: 0.8)

    public var cutouts: [Cutout] {
        let coat = look.base, mark = look.mark, belly = look.belly, stripes = look.marks == 1, patches = look.marks == 2 || look.coat == .calico
        let sock = look.marks == 3 ? belly : coat
        return Paper.allCases.map { paper in
            switch paper {
            case .coat: .plain(coat)
            case .sock: .plain(sock)
            case .nose: .plain(Hue.brick)
            case .ink: .line(Hue.ink)
            case .shade: .shade
            case .body: .wrapped(around: 150, 70, on: coat) { pen in
                let turn: CGFloat = 150
                if patches {
                    pen.paint(pen.oval(turn * 0.2, 48, 25, 17), mark)
                    // And one that shows from the other side.
                    pen.paint(pen.oval(-turn * 0.36, 27, 19, 12), mark)
                }
                if stripes {
                    for (y, long) in [(17, 0.14), (26, 0.19), (35, 0.16), (45, 0.36), (54, 0.36)] as [(CGFloat, CGFloat)] {
                        pen.line([(turn * (0.5 - long), y + 1.5), (turn * (0.5 - long * 0.5), y + 0.4), (turn * 0.5, y), (turn * (0.5 + long * 0.5), y + 0.4), (turn * (0.5 + long), y + 1.5)], 1.5, mark)
                    }
                }
                pen.paint(pen.oval(0, 42, 12.5, 18), belly.alpha(0.9))
            }
            case .skull: .wrapped(around: 140, 46) { pen in
                func at(_ x: Float, _ y: Float) -> (CGFloat, CGFloat) { let p = Self.skull.spot(x, y); return (CGFloat(p.x) / (2 * .pi) * 140, CGFloat(p.y) * 46) }
                if patches { let c = at(13, 8); pen.paint(pen.oval(c.0 + 6, c.1 - 2, 17, 11), mark) }
                if stripes {
                    pen.line([at(0, 16.2), at(0, 9)], 1.5, mark)
                    for s in [-1, 1] as [Float] { pen.line([at(s * 6.5, 15), at(s * 5.8, 10)], 1.5, mark) }
                }
            }
            case .tail: .wrapped(around: 30, 60) { pen in
                if stripes { pen.paint(pen.box(-20, 51, 40, 12, 0), mark) }
            }
            case .leg: .wrapped(around: 34, 26, on: coat) { pen in
                pen.paint(pen.blob([(-30, 15), (-10, 13.5), (0, 15.5), (12, 13.5), (30, 15), (30, 34), (-30, 34)], tension: 0.3), sock)
            }
            case .innerEar: .drawing(16, 16) { pen in pen.paint(pen.blob([(-6.5, 7), (-0.5, -7), (6, 7)], tension: 0.3), Hue.blush.alpha(0.8)) }
            case .muzzle: .drawing(24, 17) { pen in pen.paint(pen.oval(0, 0, 11.5, 8), belly.alpha(0.9)) }
            case .mouth: .drawing(11, 6, fine: 2) { pen in pen.line([(-4, 0.3), (-1.8, 1.1), (0, -1.7), (1.8, 1.1), (4, 0.3)], 0.65) }
            case .yawn: .drawing(11, 12, fine: 2) { pen in
                let open = pen.blob([(-4, -4), (0, -5), (4, -4), (4.4, 1), (0, 5), (-4.4, 1)])
                pen.shape(open, Hue.brick, shade: 0, line: 0.5) { pen.paint(pen.oval(0, 4, 3, 3.4), Hue.rose) }
                for x in [-2.4, 2.4] as [CGFloat] { pen.paint(pen.poly([(x - 0.8, -4.4), (x + 0.8, -4.4), (x, -2.4)]), Hue.white) }
            }
            case .eye: .drawing(6, 7, fine: 2) { pen in pen.paint(pen.oval(0, 0, 2.3, 2.9), Hue.ink.deep) }
            case .shut: .drawing(10, 5, fine: 2) { pen in pen.line([(-4, -1), (0, 1.1), (3.5, -1)], 0.95) }
            case .cheek: .drawing(8, 5) { pen in pen.paint(pen.oval(0, 0, 3.6, 2.1), Hue.rose.alpha(0.5)) }
            }
        }
    }

    private func shaded(_ solid: Solid, _ depth: Float, ink: Float, _ melts: [(Part, Float)] = []) -> Solid {
        var s = solid
        s.shade = .init(Paper.shade.rawValue, depth: depth)
        s.ink = .init(Paper.ink.rawValue, width: ink, seed: s.id)
        s.melts = melts.map { ($0.0.rawValue, $0.1) }
        return s
    }

    /// Upper and lower bone of every leg, and how far a leg may stretch before the paw has to come along.
    static let bone: Float = 14, stretch: Float = 1.3

    /// Where a leg starts: front ones under the chest, hind ones under the rump. Paws go 0 front left, 1 front right, 2 hind left, 3 hind right.
    static func hip(_ i: Int, _ p: CatPose, _ root: Frame) -> V3 {
        let s: Float = i % 2 == 0 ? 1 : -1, front = i < 2, hold = front ? p.chest : p.rump
        return root(hold.x + s * hold.wide * 0.52, hold.y - (front ? 5 : 2), hold.z + (front ? 2 : 1))
    }

    /// The cat as solids. `root` stands on the floor and looks where the cat is heading; paws and tail are already in place, and every paw within reach.
    /// `free` says which paws are off the floor and busy. `behind` is whether the head was behind the body in the last picture, and is now.
    /// The body is 0 in the painter's order and the head 50 in front of or behind it. Everything else finds its place between them.
    func solids(_ p: CatPose, _ root: Frame, paws: [V3], free: [Float] = [0, 0, 0, 0], tail line: [V3], behind: inout Bool, view: simd_float3x3) -> [Solid] {
        let pen: Float = 2
        func seen(_ rings: [Ring]) -> [Ring] { rings.map { Ring(view * $0.at, side: view * $0.side, front: view * $0.front) } }
        var out: [Solid] = []

        // Body, from the neck down, so that its drawing starts at the top when it sits.
        let beads = [p.neck, p.chest, p.back, p.loin, p.rump]
        let spine = [Ring].along(beads.map { root($0.x, $0.y, $0.z) }, beads.map { V2($0.wide, $0.deep) }, cuts: 2, side: -root.axes.columns.0).map { Ring($0.at, side: -$0.side, front: $0.front) }
        let head = Frame(root(p.head.v), axes: root.axes).turned(p.turn, nod: p.nod, tilt: p.tilt)
        // The head is in front of the body while it's nearer to us than the neck. Turning away it goes behind, where the two hardly overlap,
        // and it stays on its side until that's clear, so a nod can't make it flicker.
        let ahead = (view * (head.at - spine[0].at)).z
        behind = behind ? ahead < 1.5 : ahead < -1.5
        let top: Float = behind ? -50 : 50
        var body = Solid(Part.body.rawValue, .tube, spine, order: 0, fill: Paper.coat.rawValue)
        body.ends = V2(0.6, p.round)
        body.wrap = Paper.body.rawValue
        // Seen from behind the neck goes into the head without a line.
        body.grows = behind ? .first : nil
        out.append(shaded(body, 6, ink: pen, behind ? [(.head, 1)] : []))
        let trunk = Volume(seen(spine), ends: body.ends), middle = (view * spine[4].at).z

        let face = Volume(seen(Self.skull.rings(head)))
        /// Where something of this size at this point comes in the painter's order.
        func place(_ at: V3, _ size: Float, under: Float = 0) -> Float {
            let c = view * at, d = c.z + size - (trunk.front(c.xy).map { $0 + under } ?? middle), order = min(40, max(-40, d))
            guard top > 0, let cheek = face.front(c.xy), c.z + size > cheek else { return order }
            return top + 5 + min(40, c.z + size - cheek)
        }

        // A cat seen from behind holds its tail towards us, in front of everything else.
        let tailOrder = place((line[1] + line[2]) / 2, 2)
        var tail = Solid(Part.tail.rawValue, .tube, .along(line, [4.9, 4.6, 4.2, 3.6].map { V2($0, $0) }, cuts: 3, side: root.axes.columns.1), order: behind ? max(1, tailOrder) : tailOrder, fill: Paper.coat.rawValue)
        tail.wrap = Paper.tail.rawValue
        out.append(shaded(tail, 3.6, ink: pen * 0.95, [(.body, 1)]))

        for (i, foot) in paws.enumerated() {
            let s: Float = i % 2 == 0 ? 1 : -1, front = i < 2, hip = Self.hip(i, p, root)
            let bend = reach(from: hip, to: foot + V3(0, 1, 0), Self.bone, Self.bone, hint: root.axes * (front ? V3(s * 0.15, 0, -1) : V3(s * 0.05, 0.7, 1)), stretch: Self.stretch)
            let sizes: [Float] = front ? [6, 5, 4.6] : [8.5, 6, 4.7]
            // Legs that hardly stand out from the body stay behind it, like the front ones of a sitting cat.
            var leg = Solid(Part.leg.rawValue + i, .tube, .along([hip, bend.middle, bend.end], sizes.map { V2($0, $0) }, cuts: 3, side: root.axes.columns.0), order: place((bend.middle + bend.end) / 2, 4.5, under: 9 - 13 * free[i]), fill: Paper.coat.rawValue)
            if look.marks == 3 { leg.wrap = Paper.leg.rawValue }
            leg.grows = free[i] > 0.02 ? .first : nil
            out.append(shaded(leg, 2.4, ink: pen * 0.95, [(.body, 1)]))
            let sole = Frame(foot + root.axes.columns.2 * 1.5, axes: root.axes).turned(nod: min(50, max(0, foot.y - 4) * 4))
            out.append(shaded(Solid(Part.paw.rawValue + i, .egg, Self.toes.rings(sole), order: max(place(foot, 6), leg.order) + 1, fill: Paper.sock.rawValue), 1, ink: pen * 0.85))
        }

        // Head
        var skull = Solid(Part.head.rawValue, .egg, Self.skull.rings(head), order: top, fill: Paper.coat.rawValue)
        skull.wrap = Paper.skull.rawValue
        // Seen from the side, a true face would be squeezed against the edge. It slides a little towards us instead.
        let looks = view * head.axes.columns.2, away = looks.x / max(0.001, simd_length(V2(looks.x, looks.z))), slide = -away * abs(away) * Float(15).radians
        func feature(_ paper: Paper, _ x: Float, _ y: Float, _ w: Float, _ h: Float, under: Bool = false, _ share: Float = 1) -> Patch {
            var p = Self.skull.patch(paper.rawValue, x, y, w, h, under: under)
            p.phi += slide * share
            return p
        }
        skull.patches = [feature(.muzzle, 0, -10.8, 13, 9, under: true, 0.5)]
        skull.patches.append(p.yawn < 0.15 ? feature(.mouth, 0, -10, 5.5, 3, 0.8) : feature(.yawn, 0, -10.5 - 1.5 * p.yawn, 4 + 1.5 * p.yawn, 6 * p.yawn, 0.6))
        let open = p.lids > 0.28
        for s in [-1, 1] as [Float] {
            skull.patches += [feature(.cheek, s * 15.5, -8, 4, 2.5), open ? feature(.eye, s * 9 + p.look.x, -2.5 + p.look.y, 3, 3.5 * p.lids) : feature(.shut, s * 9, -3.4, 5, 2.5)]
        }
        out.append(shaded(skull, 3, ink: pen))
        if looks.z > -0.1 {
            out.append(Solid(Part.nose.rawValue, .egg, Self.nose.rings(head.moved(V3(0, -7 + 1.5 * p.yawn, 20.8))), order: top + 2, fill: Paper.nose.rawValue))
        }
        for (s, ear) in [(1, p.earLeft), (-1, p.earRight)] as [(Float, Ear)] {
            let near = (view * (head.axes * simd_normalize(V3(s * 0.6, 0.8, -0.12)))).z
            // Folding an ear lays it back and out; turning it shows its inside to the side.
            let base = head.moved(V3(s * 12, 8.6, -0.5)).turned(s * ear.turn), lean = V3(s * 7.3, 14.4, -1.5)
            let tip = lean * (1 - 0.3 * ear.fold) + V3(s * 7, -9, -9) * ear.fold
            let wide = V3(7.8, -5.6 * s, -3 * s) * (1 - 0.15 * ear.fold), deep = V3(s * 2.4, 0, 6)
            let cone = [1, 0.86, 0.62, 0.32, 0].map { (u: Float) -> Ring in
                let k = 1 - u * 0.8
                return Ring(base(tip * u), side: base.axes * (wide * k), front: base.axes * (deep * k))
            }
            var solid = Solid((s > 0 ? Part.leftEar : .rightEar).rawValue, .tube, cone, order: top + (near > 0 ? 3 : -3), fill: Paper.coat.rawValue)
            solid.ends = V2(0.9, 0.2)
            solid.grows = near > 0 ? .last : nil
            solid.patches = [Patch(Paper.innerEar.rawValue, phi: 0, row: 0.58, wide: 0.72, tall: 0.36, under: true)]
            out.append(shaded(solid, 0.1, ink: pen * 0.95, [(.head, ramp(near, 0, 0.12))]))
        }
        return out
    }

    static let toes = Profile([V2(0, 4.8), V2(5, 2.9), V2(6.2, 0), V2(4.6, -3.6), V2(0, -4.6)], rows: 7, depth: 1.15)
}
