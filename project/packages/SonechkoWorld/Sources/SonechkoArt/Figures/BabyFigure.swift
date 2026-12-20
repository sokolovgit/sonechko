import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import simd

/// What moves by itself around a pose: where hands, knees and feet really are, and what lags behind.
struct BabyMoment {
    var hands: [V3], knees: [V3], feet: [V3]
    /// Where the toes point.
    var toes: [V3]
    /// How far the curl is behind the head.
    var curl: V3
    /// How far the blanket is pulled up, and how full the lungs are, 0 to 1.
    var cover: Float, air: Float
    var face: Face
    /// Whether the head covers the body or the body the head.
    var headFirst: Bool
}

/// What a baby is made of: a big head with one curl, a onesie, bare hands and bare feet. How it moves is in `BabyLife`.
public struct BabyFigure: Sendable {
    public let look: PersonLook
    /// What the onesie is sewn from. Nothing means plain cloth in the colour of the look.
    public let cloth: Cloth?
    public init(_ look: PersonLook, cloth: Cloth? = nil) {
        self.look = look
        self.cloth = cloth
    }

    /// Next to a grown-up. All lengths are in units of its own size.
    static let size: Float = 0.78

    enum Paper: Int, CaseIterable { case skin, shade, ink, curl, seam, onesie, body, button, limb, cuff, sole, cheek, blanket, eyes }
    enum Part: Int { case body, head, curl, blanket, thigh = 10, shin = 12, foot = 14, arm = 20, wrist = 22, hand = 24, ear = 30, finger = 40 }

    /// A big round forehead, and full cheeks low down.
    static let skull = Profile([V2(0, 26), V2(20, 20), V2(28, 0), V2(24.5, -16), V2(0, -25)], rows: 13, depth: { 0.95 + 0.06 * ramp($0, -14, 6) }, ahead: { 1.5 * ramp($0, 4, -12) - 0.7 })
    private static let lobe = Profile([V2(0, 5.5), V2(4, 3.4), V2(5, 0), V2(4, -3.4), V2(0, -5.5)], rows: 6, depth: 0.9)
    private static let fist = Profile([V2(0, 5.1), V2(4, 3.2), V2(5, 0), V2(4, -3.4), V2(0, -4.8)], rows: 7, depth: 0.94)
    private static let foot = Profile([V2(0, 7), V2(4.4, 5), V2(5.3, 1), V2(4.6, -3.4), V2(0, -5.6)], rows: 8, depth: 0.82)
    private static let finger = Profile([V2(0, 3.4), V2(1.9, 1.9), V2(2.1, -0.6), V2(0, -3.4)], rows: 5)
    /// A flap behind with two buttons, for obvious reasons. Degrees from the middle of the back, and how far down it is.
    private static let flap = [(-40, 1), (-42, 0.84), (-38, 0.68), (-30, 0.63), (-15, 0.61), (0, 0.6), (15, 0.61), (30, 0.63), (38, 0.68), (42, 0.84), (40, 1)].map { V2(.pi + Float($0.0).radians, Float($0.1)) }
    /// The one curl, with enough depth to be one from the side as well.
    private static let curl: [V3] = {
        let p = [V3(-1.5, 22, 0), V3(-5, 32.5, -3), V3(1.5, 37, -2), V3(5, 31.5, 1.5), V3(0, 28.5, 3)], last = p.count - 1
        return (0...(last * 4)).map { k in let i = min(last - 1, k / 4); return curve(p[max(0, i - 1)], p[i], p[i + 1], p[min(last, i + 2)], Float(k - i * 4) / 4) }
    }()

    public var cutouts: [Cutout] {
        let dark = look.skin % 6 > 3, pupil: Tone = dark ? 0x33201D : Hue.ink.deep, line: Tone = dark ? 0x4A2E27 : Hue.ink
        let tone = cloth?.fabric.base ?? look.cloth, fabric = cloth.flatMap { $0.pattern == .plain ? nil : $0.fabric }
        /// Small people are drawn with the same pen as big ones.
        func drawing(_ w: CGFloat, _ h: CGFloat, _ draw: @escaping @Sendable (Pen) -> Void) -> Cutout {
            .drawing(w, h, fine: 2) { p in
                p.weight /= CGFloat(Self.size)
                draw(p)
            }
        }
        @Sendable func weave(_ p: Pen, _ around: CGFloat, _ height: CGFloat) { if let fabric { p.weave(CGRect(x: -around / 2, y: 0, width: around, height: height), fabric, scale: 0.6) } }
        return Paper.allCases.flatMap { paper -> [Cutout] in
            switch paper {
            case .skin: [.plain(look.skinTone)]
            case .shade: [.shade]
            case .ink: [.line(Hue.ink)]
            case .curl: [.line(look.hairTone)]
            case .seam: [.line(tone.deep)]
            case .button: [drawing(6, 6) { $0.shape($0.oval(0, 0, 1.9, 1.9), Hue.cream, shade: 0, line: 0.4) }]
            case .onesie: [.plain(tone)]
            case .body: [.wrapped(around: 132, 40, on: tone) { p in
                weave(p, 132, 40)
                p.paint(p.oval(0, 23, 8.8, 9.2), tone.light.alpha(0.7))
            }]
            case .limb: [.wrapped(around: 40, 18, on: tone) { weave($0, 40, 18) }]
            case .cuff: [.wrapped(around: 36, 18, on: tone) { p in
                weave(p, 36, 18)
                p.paint(p.box(-20, 15.6, 40, 3, 0), tone.light.alpha(0.7))
            }]
            case .sole: [drawing(8, 11) { p in
                p.paint(p.oval(0, 1.8, 2.7, 3), Hue.rose.alpha(0.45))
                for (x, y, r) in [(-2.6, -2.6, 1.3), (-0.5, -3.6, 1), (1.3, -3.4, 0.9), (2.8, -2.5, 0.8)] as [(CGFloat, CGFloat, CGFloat)] { p.dot(x, y, r, Hue.rose.alpha(0.45)) }
            }]
            case .cheek: [drawing(13, 8) { $0.paint($0.oval(0, 0, 6, 3.6), Hue.rose.alpha(0.6)) }]
            case .blanket: [.wrapped(around: 96, 62, on: Fabric.honey.base) { $0.weave(CGRect(x: -48, y: 0, width: 96, height: 62), .honey, scale: 0.7) }]
            case .eyes:
                Face.Eyes.allCases.map { eyes in drawing(11, 10) { p in
                    switch eyes {
                    case .open: p.paint(p.oval(0, 0, 2.8, 3.4), pupil); p.dot(0.9, -1.3, 0.9, Hue.white)
                    case .shut: p.line([(-4, -1.2), (0, 1.2), (4, -1.2)], 0.95, line)
                    case .happy: p.line([(-4, 2), (0, -2), (4, 2)], 1, line)
                    case .wide: p.shape(p.oval(0, 0, 3.6, 4.2), Hue.white, shade: 0, line: 0.6); p.paint(p.oval(0, 0, 2, 2.5), pupil)
                    case .aside: p.paint(p.oval(1.5, -1.3, 2.7, 3.2), pupil); p.dot(2.2, -2.4, 0.8, Hue.white)
                    case .oops: p.line([(-3.4, 2), (3.4, -2)], 1, line)
                    }
                } } + Face.Mouth.allCases.map { mouth in drawing(13, 9) { p in
                    switch mouth {
                    case .calm: p.line([(-2.5, -0.5), (0, 0.5), (2.5, -0.5)], 0.8, line)
                    case .laugh: p.shape(p.blob([(-5, -2.7), (5, -2.7), (2.6, 2.8), (-2.6, 2.8)], tension: 0.6), Hue.brick, shade: 0, line: 0.6)
                    case .round: p.shape(p.oval(0, 0, 2.5, 2.9), Hue.brick, shade: 0, line: 0.6)
                    case .wavy: p.line([(-4.5, 1), (-1.5, -1.3), (1.5, 1), (4.5, -0.8)], 0.8, line)
                    case .crooked: p.line([(-2.8, 0.5), (3.2, -0.6)], 0.8, line)
                    }
                } }
            }
        }
    }
    private static func eyes(_ e: Face.Eyes) -> Int { Paper.eyes.rawValue + e.rawValue }
    private static func mouth(_ m: Face.Mouth) -> Int { Paper.eyes.rawValue + Face.Eyes.allCases.count + m.rawValue }

    // MARK: The skeleton

    /// `root` stands on the floor and looks where the baby is heading, and `seat` goes with the body when it rocks on its bottom.
    struct Bones { var root: Frame, seat: Frame, head: Frame }

    func bones(_ p: BabyPose, _ root: Frame) -> Bones {
        // A round bottom rolls along the floor a little.
        let way = V3(sin(p.roll.radians), 0, sin(p.tip.radians)) * p.pivot
        let seat = root.moved(way).turned(nod: p.tip, tilt: p.roll, about: V3(0, p.pivot, 0)).moved(V3(0, p.hop, 0))
        let neck = Frame(seat(p.head.v), axes: seat.axes).turned(p.turn, nod: p.nod, tilt: p.tilt)
        return Bones(root: root, seat: seat, head: neck.moved(V3(0, 14, 0)))
    }

    // MARK: One moment

    private func shaded(_ solid: Solid, _ depth: Float, ink: Float = 1.9, _ melts: [(id: Int, strength: Float)] = []) -> Solid {
        var s = solid
        if depth > 0.5 { s.shade = .init(Paper.shade.rawValue, depth: depth) }
        s.ink = .init(Paper.ink.rawValue, width: ink / Self.size, seed: s.id)
        s.melts = melts
        return s
    }

    /// The body is 0 in the painter's order, and the head is 50 in front of or behind it. Everything else finds its place between them.
    func solids(_ p: BabyPose, _ bones: Bones, _ m: BabyMoment, view: simd_float3x3) -> [Solid] {
        func seen(_ rings: [Ring]) -> [Ring] { rings.map { Ring(view * $0.at, side: view * $0.side, front: view * $0.front) } }
        let root = bones.root, seat = bones.seat, head = bones.head
        var out: [Solid] = []

        // The trunk, from the neck down
        let beads = p.beads.map { p[keyPath: $0] }, line = beads.map { seat($0.x, $0.y, $0.z) }, tummy = simd_normalize(seat.axes * p.tummy.v)
        let spine = [Ring].along(line, beads.map { V2($0.wide, $0.deep) }, cuts: 2, side: simd_cross(simd_normalize(line[3] - line[0]), tummy)).enumerated().map { i, r in
            let low = Float(i) / 6
            return Ring(r.at, side: -r.side, front: r.front).twisted((p.twist * (1 - low) + p.waggle * low).radians)
        }
        var body = Solid(Part.body.rawValue, .tube, spine, order: 0, fill: Paper.onesie.rawValue)
        body.ends = V2(0.4, p.round)
        body.wrap = Paper.body.rawValue
        body.strokes = [Stroke(Paper.seam.rawValue, width: 0.85 / Self.size, Self.flap)]
        body.patches = [-1, 1].map { Patch(Paper.button.rawValue, phi: .pi + $0 * Float(32).radians, row: 0.72, wide: 0.15, tall: 0.115) }
        out.append(shaded(body, 5))
        let trunk = Volume(seen(spine), ends: body.ends), middle = (view * spine[4].at).z

        let skull = Self.skull.rings(head), face = Volume(seen(skull)), top: Float = m.headFirst ? 50 : -50
        /// Where something of this size at this point comes in the painter's order.
        func place(_ at: V3, _ size: Float) -> Float {
            let c = view * at, order = min(40, max(-40, c.z + size - (trunk.front(c.xy) ?? middle)))
            guard top > 0, let cheek = face.front(c.xy), c.z + size > cheek else { return order }
            return top + 5 + min(40, c.z + size - cheek)
        }
        /// A limb in two pieces, because knees on the floor bend more than one could. The lower one grows out of the upper.
        func limb(_ ids: (Part, Part), _ i: Int, _ a: V3, _ joint: V3, _ b: V3, _ wide: V3, _ orders: (Float, Float)) -> [Solid] {
            func piece(_ id: Int, _ a: V3, _ b: V3, _ wide: V2, _ order: Float, _ paper: Paper, _ tip: Float, _ melts: [(id: Int, strength: Float)]) -> Solid {
                var s = Solid(id, .tube, .along([a, b], [V2(wide.x, wide.x), V2(wide.y, wide.y)], cuts: 2, side: root.axes.columns.0), order: order, fill: Paper.onesie.rawValue)
                s.wrap = paper.rawValue
                s.ends = V2(1, tip)
                return shaded(s, 2.8, ink: 1.85, melts)
            }
            let upper = ids.0.rawValue + i
            return [piece(upper, a, joint, V2(wide.x, wide.y), orders.0, .limb, 1, []), piece(ids.1.rawValue + i, joint, b, V2(wide.y, wide.z), max(orders.0 + 0.5, orders.1), .cuff, 0.45, [(upper, 1)])]
        }

        for (i, s) in [(0, -1), (1, 1)] as [(Int, Float)] {
            // Legs
            let hips = spine[6], hip = hips.at + hips.side * (s * 0.48) + hips.front * 0.35, knee = m.knees[i], ankle = m.feet[i]
            let leg = limb((.thigh, .shin), i, hip, knee, ankle, V3(7.4, 6.8, 5.6), (place((hip + knee * 2) / 3, 6.5), place((knee + ankle) / 2, 6)))
            out += leg
            let toes = simd_normalize(m.toes[i]), sole = simd_normalize(simd_cross(root.axes.columns.0, toes)), foot = Frame(ankle + toes * 2.2 + sole * 0.6, along: toes, front: sole)
            var bare = Solid(Part.foot.rawValue + i, .egg, Self.foot.rings(foot), order: leg[1].order + ((view * (ankle - knee)).z > -2 ? 1 : -1), fill: Paper.skin.rawValue)
            bare.patches = [Self.foot.patch(Paper.sole.rawValue, 0, 0.5, 4, 5.5)]
            if s < 0 { bare.patches[0].wide *= -1 }
            out.append(shaded(bare, 1.2, ink: 1.75))

            // Arms
            let high = spine[1], shoulder = high.at + high.side * (s * 0.8), arm = reach(from: shoulder, to: m.hands[i], 11.5, 10.5, hint: seat.axes * V3(s, -0.9, -0.25), stretch: 1.6)
            let points = [arm.middle, mix(arm.middle, arm.end, 0.5), arm.end], nearest = points.map { place($0, 5) }.max()!, way = simd_normalize(arm.end - arm.middle)
            // A raised arm is in front of the head as soon as any part of it is.
            let order = nearest > 50 ? nearest : m.cover > 0.4 && i == 1 ? 46 : place(points[1], 4.8)
            out += limb((.arm, .wrist), i, shoulder, arm.middle, mix(arm.end, arm.middle, 0.22), V3(5.6, 5.4, 4.9), (order, order))
            // Flat on the floor the fingers point ahead.
            let flat = 1 - ramp((root.local(arm.end)).y, 5, 12), fingers = simd_normalize(mix(way, root.axes.columns.2, flat * 0.9)), front = mix(seat.axes.columns.2, -root.axes.columns.1, flat)
            let palm = Frame(arm.end, along: fingers, front: front)
            let fist = Solid(Part.hand.rawValue + i, .egg, Self.fist.rings(palm), order: (view * way).z > -0.3 ? max(order + 1, place(arm.end, 4)) : order - 1, fill: Paper.skin.rawValue)
            out.append(shaded(fist, 1.1, ink: 1.75))
            func grow(_ k: Int, _ way: V3, _ long: Float, thick: Float = 1) {
                out.append(shaded(Solid(Part.finger.rawValue + i * 6 + k, .egg, Self.finger.rings(Frame(arm.end + way * long, along: way, front: palm.axes.columns.2), scale: thick), order: fist.order + 0.3, fill: Paper.skin.rawValue), 0, ink: 1.15, [(fist.id, 1)]))
            }
            if p.suck[i] > 0.3 { grow(5, simd_normalize(head(0, -14, 27) - arm.end), 3.8 * ramp(p.suck[i], 0.3, 0.8), thick: 1.35) }
            if p.open[i] > 0.05 {
                for (k, (a, long)) in ([(-96 * s, 0.85), (-50, 0.9), (-17, 1), (17, 1), (50, 0.9)] as [(Float, Float)]).enumerated() {
                    grow(k, palm.axes * V3(sin(a.radians), cos(a.radians), 0), 1.5 + 4.6 * p.open[i] * long)
                }
            }
        }
        out += self.head(m.face, p.look, head, skull, top, view) + [self.curl(head, m.curl, top, view)]
        if m.cover > 0.01 { out.append(blanket(m.cover, m.air, root)) }
        return out
    }

    private func head(_ mask: Face, _ look: Point3, _ head: Frame, _ rings: [Ring], _ top: Float, _ view: simd_float3x3) -> [Solid] {
        // Seen from the side, a true face would be squeezed against the edge. It slides a little towards us instead.
        let looks = view * head.axes.columns.2, away = looks.x / max(0.001, simd_length(V2(looks.x, looks.z))), slide = -away * abs(away) * Float(14).radians
        func feature(_ cutout: Int, _ x: Float, _ y: Float, _ w: Float, _ h: Float) -> Patch {
            var p = Self.skull.patch(cutout, x, y, w, h)
            p.phi += slide
            return p
        }
        var s = Solid(Part.head.rawValue, .egg, rings, order: top, fill: Paper.skin.rawValue)
        let round = [.open, .wide, .aside].contains(mask.eyes), shut = mask.lids < 0.3
        for side in [-1, 1] as [Float] {
            var eye = feature(Self.eyes(round && shut ? .shut : mask.eyes), side * 11 + look.x, -5.5 + look.y - (shut ? 0.8 : 0), 5.5, round && !shut ? 5 * mask.lids : 5)
            if mask.eyes == .oops, side < 0 { eye.wide *= -1 }
            s.patches += [feature(Paper.cheek.rawValue, side * 17, -12, 6.5, 4), eye]
        }
        s.patches.append(feature(Self.mouth(mask.mouth), look.x * 0.4, -14.8, 6.5, 4.5 * mask.lips))
        return [shaded(s, 3.7)] + ([-1, 1] as [Float]).enumerated().map { i, side in
            let near = (view * (head.axes * V3(side, 0, -0.1))).z
            let ear = Solid(Part.ear.rawValue + i, .egg, Self.lobe.rings(head.moved(V3(side * 27, -6, -2))), order: top + (near > 0 ? 2 : -2), fill: Paper.skin.rawValue)
            return shaded(ear, 0, ink: 1.75, [(Part.head.rawValue, ramp(near, 0.02, 0.2) * 0.6)])
        }
    }

    private func curl(_ head: Frame, _ lag: V3, _ order: Float, _ view: simd_float3x3) -> Solid {
        // However the head turns, the curl nearly faces us, or it would be a spike from the side.
        let looks = view * head.axes.columns.2, round = atan2(looks.x, looks.z), top = head.turned((0.5 * sin(round) - round).degrees), last = Float(Self.curl.count - 1)
        let rings = Self.curl.enumerated().map { i, c in let t = Float(i) / last; return Ring(top(c) + lag * (t * (2 - t)), side: top.axes.columns.0, front: top.axes.columns.2) }
        var s = Solid(Part.curl.rawValue, .line, rings, order: order + ((view * head.axes.columns.1).z > 0 ? 1 : -1), fill: Paper.skin.rawValue)
        s.ink = .init(Paper.curl.rawValue, width: 2.85 / Self.size, seed: 1)
        return s
    }

    /// It's pulled up from the foot end on the right, and every breath lifts it.
    private func blanket(_ cover: Float, _ air: Float, _ root: Frame) -> Solid {
        let right: Float = 35, left = right - 6 - 42 * cover, swell = ramp(cover, 0, 0.3)
        let shape: [(high: Float, deep: Float)] = [(27, 15), (32, 18), (33, 19), (30, 18), (25, 16), (18, 12)]
        let rings = shape.enumerated().map { i, s in
            let t = Float(i) / Float(shape.count - 1), chest = 1 - abs(t - 0.25) * 1.6, high = (s.high + 3.2 * air * max(0, chest)) * swell / 2
            return (at: root(left + (right - left) * t, high - 1, 5), size: V2(s.deep * (0.6 + 0.4 * swell), high))
        }
        var s = Solid(Part.blanket.rawValue, .tube, [Ring].along(rings.map(\.at), rings.map(\.size), cuts: 2, side: root.axes.columns.2), order: 44, fill: Paper.blanket.rawValue)
        s.ends = V2(0, 0.5)
        s.wrap = Paper.blanket.rawValue
        return shaded(s, 5)
    }
}

extension Frame {
    /// With its y axis along something, and its z axis as near to `front` as that allows.
    init(_ at: V3, along way: V3, front: V3) {
        let side = simd_cross(way, front), x = simd_normalize(simd_length(side) > 0.05 ? side : simd_cross(way, abs(way.x) < 0.9 ? V3(1, 0, 0) : V3(0, 1, 0)))
        self.init(at, axes: simd_float3x3(x, way, simd_cross(x, way)))
    }
}

extension Ring {
    /// Turned round its own middle.
    func twisted(_ a: Float) -> Ring {
        let w = simd_length(side), d = simd_length(front)
        guard abs(a) > 0.001, w > 0.001, d > 0.001 else { return self }
        let x = side / w, z = front / d
        return Ring(at, side: (x * cos(a) - z * sin(a)) * w, front: (z * cos(a) + x * sin(a)) * d)
    }
}
