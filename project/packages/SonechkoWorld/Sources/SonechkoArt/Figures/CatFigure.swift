import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import simd

/// One bead of the cat's spine: where it is, half its width and half its depth.
struct Bead: Numbers {
    var x: Float = 0, y: Float = 0, z: Float = 0, wide: Float = 0, deep: Float = 0
    init() {}
    init(_ y: Float, _ z: Float, _ wide: Float, _ deep: Float, x: Float = 0) { (self.x, self.y, self.z, self.wide, self.deep) = (x, y, z, wide, deep) }
}

/// Everything that can move in a cat. x is its left side, y is up from the floor and z is where it's heading.
struct CatPose: Numbers {
    var rump = Bead(9.5, -10, 24, 18.5), loin = Bead(20, -8, 26, 18.5), back = Bead(33, -4, 21.5, 15.5), chest = Bead(44, 0, 15.5, 12.5), neck = Bead(52, 3, 9, 9)
    var head = Spot(0, 65.5, 7), turn: Float = 0, nod: Float = -11, tilt: Float = 0
    var frontLeft = Spot(10, 3.8, 12), frontRight = Spot(-10, 3.8, 12), backLeft = Spot(11.5, 3.8, 4), backRight = Spot(-11.5, 3.8, 4)
    var tail0 = Spot(16, 7, -14), tail1 = Spot(38, 7, -14), tail2 = Spot(42, 24, -12), tail3 = Spot(33, 38, -11)
    init() {}
}

public struct CatFigure {
    public let look: CatLook
    public init(_ look: CatLook) { self.look = look }

    enum Paper: Int, CaseIterable { case coat, sock, nose, ink, coatShade, sockShade, body, skull, tail, innerEar, muzzle, mouth, eye, shut, happy, cheek }
    enum Part: Int { case body, tail, head, nose, leftEar, rightEar, leg = 10, paw = 20 }

    /// The muzzle pushes the lower half of the face forward.
    static let skull = Profile([V2(0, 16.5), V2(17, 11), V2(23.5, -3), V2(16, -14.5), V2(0, -17)], rows: 13, depth: 0.8) { y in 4 * ramp(y, 4, -7) - 1.5 * ramp(y, -10, -17) }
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
            case .coatShade: .shade(coat)
            case .sockShade: .shade(sock)
            case .body: .wrapped(around: 150, 70) { pen in
                let turn: CGFloat = 150
                if patches { pen.paint(pen.oval(turn * 0.2, 48, 25, 17), mark) }
                if stripes {
                    for (y, long) in [(16, 0.16), (26, 0.18), (36, 0.2)] as [(CGFloat, CGFloat)] {
                        pen.line([(turn * (0.5 - long), y + 1.5), (turn * (0.5 - long * 0.5), y + 0.4), (turn * 0.5, y), (turn * (0.5 + long * 0.5), y + 0.4), (turn * (0.5 + long), y + 1.5)], 1.5, mark)
                    }
                    for y in [44, 53] as [CGFloat] { for s in [-1, 1] as [CGFloat] { pen.line([(s * turn * 0.23, y), (s * turn * 0.12, y + 1)], 1.5, mark) } }
                }
                pen.paint(pen.oval(0, 45, 13, 17), belly.alpha(0.9))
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
            case .innerEar: .drawing(16, 16) { pen in pen.paint(pen.blob([(-6.5, 7), (-0.5, -7), (6, 7)], tension: 0.3), Hue.blush.alpha(0.8)) }
            case .muzzle: .drawing(24, 17) { pen in pen.paint(pen.oval(0, 0, 11.5, 8), belly.alpha(0.9)) }
            case .mouth: .drawing(11, 6, fine: 2) { pen in pen.line([(-4, 0.3), (-1.8, 1.1), (0, -1.7), (1.8, 1.1), (4, 0.3)], 0.65) }
            case .eye: .drawing(6, 7, fine: 2) { pen in pen.paint(pen.oval(0, 0, 2.3, 2.9), Hue.ink.deep) }
            case .shut: .drawing(10, 5, fine: 2) { pen in pen.line([(-4, -1), (0, 1.1), (3.5, -1)], 0.95) }
            case .happy: .drawing(10, 5, fine: 2) { pen in pen.line([(-4, 1.5), (0, -1.5), (3.5, 1.5)], 0.95) }
            case .cheek: .drawing(8, 5) { pen in pen.paint(pen.oval(0, 0, 3.6, 2.1), Hue.rose.alpha(0.5)) }
            }
        }
    }

    private func shaded(_ solid: Solid, _ paper: Paper, _ depth: Float, ink: Float, _ melts: [(Part, Float)] = []) -> Solid {
        var s = solid
        s.shade = .init(paper.rawValue, depth: depth)
        s.ink = .init(Paper.ink.rawValue, width: ink, seed: s.id)
        s.melts = melts.map { ($0.0.rawValue, $0.1) }
        return s
    }

    /// The cat as solids. `root` stands on the floor and looks where the cat is heading.
    /// The body is 0 in the painter's order and the head 50 in front of or behind it. Everything else finds its place between them.
    func solids(_ p: CatPose, _ root: Frame, view: simd_float3x3) -> [Solid] {
        let pen: Float = 2.2
        func seen(_ rings: [Ring]) -> [Ring] { rings.map { Ring(view * $0.at, side: view * $0.side, front: view * $0.front) } }
        var out: [Solid] = []

        // Body, from the neck down, so that its drawing starts at the top when it sits.
        let beads = [p.neck, p.chest, p.back, p.loin, p.rump]
        let spine = [Ring].along(beads.map { root($0.x, $0.y, $0.z) }, beads.map { V2($0.wide, $0.deep) }, cuts: 2, side: -root.axes.columns.0).map { Ring($0.at, side: -$0.side, front: $0.front) }
        var body = Solid(Part.body.rawValue, .tube, spine, order: 0, fill: Paper.coat.rawValue)
        body.ends = V2(0.6, 0.42)
        body.wrap = Paper.body.rawValue
        out.append(shaded(body, .coatShade, 6, ink: pen))
        let trunk = Volume(seen(spine), ends: body.ends), middle = (view * spine[4].at).z

        let head = Frame(root(p.head.v), axes: root.axes).turned(p.turn, nod: p.nod, tilt: p.tilt)
        let face = Volume(seen(Self.skull.rings(head)), ends: .zero), top: Float = (view * (head.at - spine[2].at)).z > -12 ? 50 : -50
        /// Where something of this size at this point comes in the painter's order.
        func place(_ at: V3, _ size: Float, under: Float = 0) -> Float {
            let c = view * at, d = c.z + size - (trunk.front(c.xy).map { $0 + under } ?? middle), order = min(40, max(-40, d))
            guard top > 0, let cheek = face.front(c.xy), c.z + size > cheek else { return order }
            return top + 5 + min(40, c.z + size - cheek)
        }

        let t = [p.tail0, p.tail1, p.tail2, p.tail3].map { root($0.v) }
        var tail = Solid(Part.tail.rawValue, .tube, .along(t, [4.9, 4.8, 4.7, 4.6].map { V2($0, $0) }, cuts: 3, side: root.axes.columns.1), order: place((t[1] + t[2]) / 2, 2), fill: Paper.coat.rawValue)
        tail.wrap = Paper.tail.rawValue
        out.append(shaded(tail, .coatShade, 3.6, ink: pen * 0.95, [(.body, 1)]))

        for (i, paw) in [p.frontLeft, p.frontRight, p.backLeft, p.backRight].enumerated() {
            let s: Float = i % 2 == 0 ? 1 : -1, front = i < 2, hold = front ? p.chest : p.rump, foot = root(paw.v)
            let hip = root(hold.x + s * hold.wide * 0.5, hold.y - (front ? 6 : 0), hold.z + (front ? 2 : 0))
            let bend = reach(from: hip, to: foot + V3(0, 1, 0), 15, 15, hint: root.axes * V3(s * 0.3, 0, front ? -1 : 1))
            let sizes: [Float] = front ? [5.6, 5, 4.6] : [9, 7, 4.8]
            // Legs that hardly stand out from the body stay behind it, like the front ones of a sitting cat.
            let leg = Solid(Part.leg.rawValue + i, .tube, .along([hip, bend.middle, bend.end], sizes.map { V2($0, $0) }, cuts: 3, side: root.axes.columns.0), order: place((bend.middle + bend.end) / 2, 4.5, under: 9), fill: Paper.coat.rawValue)
            out.append(shaded(leg, .coatShade, 2.4, ink: pen * 0.95, [(.body, 1)]))
            out.append(shaded(Solid(Part.paw.rawValue + i, .egg, Self.toes.rings(Frame(foot, axes: root.axes)), order: place(foot, 6) + 1, fill: Paper.sock.rawValue), .sockShade, 1, ink: pen * 0.85))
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
        skull.patches = [feature(.muzzle, 0, -11, 12, 8.5, under: true, 0.5), feature(.mouth, 0, -10, 5.5, 3, 0.8)]
        for s in [-1, 1] as [Float] { skull.patches += [feature(.cheek, s * 15.5, -8, 4, 2.5), feature(.eye, s * 9, -2.5, 3, 3.5)] }
        out.append(shaded(skull, .coatShade, 3, ink: pen))
        if (view * head.axes.columns.2).z > -0.1 {
            out.append(Solid(Part.nose.rawValue, .egg, Self.nose.rings(head.moved(V3(0, -7, 21.2))), order: top + 2, fill: Paper.nose.rawValue))
        }
        for s in [-1, 1] as [Float] {
            let near = (view * (head.axes * simd_normalize(V3(s * 0.6, 0.8, -0.12)))).z
            let base = V3(s * 12, 8.6, -0.5), tip = V3(s * 19.3, 23, -2), wide = V3(7.8, -5.6 * s, -3 * s), deep = V3(s * 2.4, 0, 6)
            let ear = [1, 0.86, 0.62, 0.32, 0].map { (u: Float) -> Ring in
                let k = 1 - u * 0.86
                return Ring(head(base + (tip - base) * u), side: head.axes * (wide * k), front: head.axes * (deep * k))
            }
            var cone = Solid((s > 0 ? Part.leftEar : .rightEar).rawValue, .tube, ear, order: top + (near > 0 ? 3 : -3), fill: Paper.coat.rawValue)
            cone.ends = V2(0.9, 0.2)
            cone.patches = [Patch(Paper.innerEar.rawValue, phi: 0, row: 0.5, wide: 0.95, tall: 0.45, under: true)]
            out.append(shaded(cone, .coatShade, 0.1, ink: pen * 0.95, [(.head, ramp(near, 0.02, 0.3))]))
        }
        return out
    }

    static let toes = Profile([V2(0, 4.8), V2(5, 2.9), V2(6.2, 0), V2(4.6, -3.6), V2(0, -4.6)], rows: 7, depth: 1.15)

    /// For looking at the model before it can move.
    public func standIn(turn: Float, pitch: Float = 12) -> [Solid] {
        solids(CatPose().with { p in
            // The tail lies where we can see it: beside a cat that faces us, behind one that looks to the side.
            let k = pow(sin(turn.radians), 2) * 85
            for t in [\CatPose.tail0, \.tail1, \.tail2, \.tail3] { p[keyPath: t] = Spot(Frame().moved(V3(0, 0, -9)).turned(k)(p[keyPath: t].v - V3(0, 0, -9))) }
        }, Frame().turned(turn), view: Frame.rotation(0, nod: pitch))
    }
}
