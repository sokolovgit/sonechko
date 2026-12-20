import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import simd

/// The numbers that make a grown-up, a grandparent or a child out of one skeleton. Lengths are in units of their own size.
public struct Build: Sendable {
    public var size: Float = 1, head: Float = 1
    /// A bent back, in degrees, and how far and fast the steps go.
    public var stoop: Float = 0, pace: Float = 84, stride: Float = 47
    /// How much they bounce when they walk.
    public var bounce: Float = 1

    public static func of(_ build: PersonLook.Build) -> Build {
        switch build {
        case .adult: Build()
        case .elder: Build(size: 0.95, stoop: 5, pace: 58, stride: 36, bounce: 0.8)
        // Babies need poses of their own, for crawling. Until then they're small children.
        case .child, .baby: Build(size: 0.72, head: 1.16, pace: 112, stride: 46, bounce: 1.6)
        }
    }
}

/// Everything that can move in a person. x is our right, y is up from the floor, z is where they're heading.
/// The numbers as they stand here are somebody who stands and looks at us.
struct PersonPose: Numbers {
    /// How far the hips are from where they are when standing, and their turn.
    var hips = Point3(), hipTurn: Float = 0
    /// The chest against the hips: to our right, forward, and round.
    var lean: Float = 0, bend: Float = 0, twist: Float = 0, shrug: Float = 0
    var turn: Float = 0, nod: Float = -11, tilt: Float = 0
    var look = Point3()
    /// Hands go with the chest.
    var left = Point3(-27, 37.5, 5), right = Point3(27, 37.5, 5)
    /// How close the elbows are to the body.
    var tuckLeft: Float = 0, tuckRight: Float = 0
    var footLeft = Point3(-10.5, 0, 0), footRight = Point3(10.5, 0, 0)
    /// 0 stands, 1 sits. Skirts spread over the knees.
    var sit: Float = 0
    /// 0 is upright, 1 lies on the back with the head to our left.
    var lie: Float = 0
    var squash: Float = 0
}

/// What the face shows. It's drawn, not modelled, so it can't be mixed, only swapped behind a blink.
struct Face: Equatable {
    enum Eyes: Int, CaseIterable { case open, shut, happy, wide, aside, oops }
    enum Mouth: Int, CaseIterable { case calm, laugh, round, wavy, crooked }
    var eyes = Eyes.open, mouth = Mouth.calm
    /// How open the eyes are, and how tall the mouth is.
    var lids: Float = 1, lips: Float = 1

    init(_ mood: Mood = .calm) {
        switch mood {
        case .calm: break
        case .happy, .love: (eyes, mouth) = (.happy, .laugh)
        case .surprised: (eyes, mouth) = (.wide, .round)
        case .sleepy: eyes = .shut
        case .thinking: (eyes, mouth) = (.aside, .crooked)
        case .proud: mouth = .laugh
        case .oops: (eyes, mouth) = (.oops, .wavy)
        }
    }
}

/// What a person is made of: a build, a look and clothes. How they move is in `PersonLife`.
public struct PersonFigure: Sendable {
    public let look: PersonLook, build: Build, wearing: [Garment], hairdo: Hairdo
    public let cutouts: [Cutout]

    private struct Dressed {
        var garment: Garment, profile: Profile?, trims: [(profile: Profile, cloth: Int)] = [], cap: Cap?
        var cloth = 0, plain = 0, lining = 0, cover = 0, sleeve = 0, sleeveWrap: Int?, leg = 0, shoe = 0
        init(_ garment: Garment) { self.garment = garment }
    }
    /// Something hollow on the head, with its border ready for use: hair, a hat, a hood.
    private struct Cap {
        var mass: Profile, border: [V3]

        init(_ mass: [V2], depth: Float, back: Float, fall: (depth: Float, back: Float)? = nil, edge: [V3]) {
            func down(_ y: Float) -> Float { ramp(y, -14, -42) }
            let m = Profile(mass, rows: fall == nil ? 14 : 18, depth: { depth + ((fall?.depth ?? depth) - depth) * down($0) }, ahead: { -back - ((fall?.back ?? back) - back) * down($0) })
            self.mass = m
            let edge = edge.map { V3($0.x.radians, m.row($0.y), $0.z) }, n = edge.count
            func at(_ i: Int) -> V3 { edge[(i + n) % n] + V3(i < 0 ? -2 * .pi : i >= n ? 2 * .pi : 0, 0, 0) }
            border = edge.indices.flatMap { i -> [V3] in
                let cuts = max(1, min(3, Int(simd_length((at(i + 1) - at(i)) * V3(32, 60, 0)) / 5) + 1))
                return (0..<cuts).map { curve(at(i - 1), at(i), at(i + 1), at(i + 2), Float($0) / Float(cuts)) }
            }
        }
    }
    private let dressed: [Dressed], hair: Cap, combed: [[V2]]
    /// What hangs and swings, on the head or on the body.
    private let soft: [(strand: Strand, onHead: Bool, paper: Int, tie: Int)]
    var chains: Int { soft.count }
    private let skin: Int, shade: Int, ink: Int, face: Int, mouths: Int, brow: Int, cheek: Int, hairTone: Int, hairBack: Int, hairLine: Int, rim: Int
    let props: PropPapers

    static let skull = Profile([V2(0, 28), V2(20, 23), V2(29.5, 4), V2(27, -14), V2(14, -25), V2(0, -27.5)], rows: 13, depth: 0.93)
    private static let fist = Profile([V2(0, 5.2), V2(4.4, 3), V2(5.3, -0.4), V2(4, -3.8), V2(0, -5.1)], rows: 7, depth: 0.95)
    private static let shoe = Profile([V2(0, 5.2), V2(5.6, 3.6), V2(8.1, -0.6), V2(6, -4.1), V2(0, -5.2)], rows: 7, depth: 1.28)
    private static let lobe = Profile([V2(0, 6), V2(4, 3.6), V2(5, 0), V2(4, -3.6), V2(0, -6)], rows: 6, depth: 0.9)

    public init(_ look: PersonLook, wearing: [Garment]? = nil) {
        self.look = look
        build = .of(look.build)
        self.wearing = (wearing ?? Garment.outfit(look)).sorted { $0.slot.rawValue < $1.slot.rawValue }
        hairdo = .of(look)
        var list: [Cutout] = []
        func add(_ c: Cutout) -> Int { list.append(c); return list.count - 1 }

        let dark = look.skin % 6 > 3, pupil: Tone = dark ? 0x33201D : Hue.ink.deep, pen: Tone = dark ? 0x4A2E27 : Hue.ink, hairs = look.hairTone
        skin = add(.plain(look.skinTone))
        shade = add(.shade)
        ink = add(.line(Hue.ink))
        hairTone = add(.plain(hairs))
        hairBack = add(.plain(hairs.shade))
        hairLine = add(.line(hairs.deep.alpha(0.6)))
        rim = add(.line(Hue.walnut))
        face = list.count
        for eyes in Face.Eyes.allCases {
            _ = add(.drawing(11, 10, fine: 2) { p in
                switch eyes {
                case .open: p.paint(p.oval(0, 0, 2.6, 3.3), pupil); p.dot(0.8, -1.2, 0.9, Hue.white)
                case .shut: p.line([(-4, -1), (0, 1.4), (4, -1)], 0.95, pen)
                case .happy: p.line([(-4.2, 2), (0, -2.4), (4.2, 2)], 1.05, pen)
                case .wide: p.shape(p.oval(0, 0, 3.4, 4), Hue.white, shade: 0, line: 0.6); p.paint(p.oval(0, 0, 1.8, 2.2), pupil)
                case .aside: p.paint(p.oval(1.6, -1.5, 2.5, 3.1), pupil); p.dot(2.3, -2.6, 0.8, Hue.white)
                case .oops: p.line([(-3.4, 2), (3.4, -2)], 1, pen)
                }
            })
        }
        mouths = list.count
        for mouth in Face.Mouth.allCases {
            _ = add(.drawing(14, 9, fine: 2) { p in
                switch mouth {
                case .calm: p.line([(-4.5, -1.3), (0, 1.3), (4.5, -1.3)], 0.85, pen)
                case .laugh: p.shape(p.blob([(-5.5, -2.6), (5.5, -2.6), (3, 2.9), (-3, 2.9)], tension: 0.6), Hue.brick, shade: 0, line: 0.7)
                case .round: p.shape(p.oval(0, 0, 3, 3.6), Hue.brick, shade: 0, line: 0.6)
                case .wavy: p.line([(-5, 1), (-1.5, -1.5), (2, 1), (5, -1)], 0.85, pen)
                case .crooked: p.line([(-3, 0.5), (4, -0.5)], 0.85, pen)
                }
            })
        }
        brow = add(.drawing(10, 4, fine: 2) { $0.line([(-3.6, 0.5), (0, -0.3), (3.6, 0.5)], 0.7, dark ? pupil : hairs.deep) })
        cheek = add(.drawing(12, 7) { $0.paint($0.oval(0, 0, 5.5, 3.2), Hue.rose.alpha(0.55)) })

        let hue = look.cloth
        dressed = self.wearing.map { g in
            var d = Dressed(g)
            d.plain = add(.plain(g.body?.base ?? g.shell?.tone ?? hue))
            if let body = g.body {
                let profile = Profile(body.widths, rows: 10, depth: body.depth), wide = CGFloat(profile.rows.map(\.wide).max() ?? 22)
                let cloth = Cloth(tone: hue, around: 2 * .pi * wide, height: CGFloat(body.widths[0].y - body.widths.last!.y), profile: profile)
                d.profile = profile
                d.cloth = add(.wrapped(around: cloth.around, cloth.height, on: body.base ?? hue) { body.draw($0, cloth) })
            }
            d.trims = g.trims.map { trim in
                let profile = Profile(trim.widths, rows: 5, depth: trim.depth), wide = CGFloat(profile.rows.map(\.wide).max() ?? 22), tone = trim.base ?? hue.light
                let cloth = Cloth(tone: hue, around: 2 * .pi * wide, height: CGFloat(trim.widths[0].y - trim.widths.last!.y), profile: profile)
                return (profile, add(.wrapped(around: cloth.around, cloth.height, on: tone) { trim.draw($0, cloth) }))
            }
            if let sleeve = g.sleeve {
                d.sleeve = add(.plain(sleeve.tone ?? hue))
                if let draw = sleeve.draw {
                    let cut = Profile([V2(sleeve.wide.x, 30), V2(sleeve.wide.y, 0)], rows: 6), cloth = Cloth(tone: hue, around: 33, height: 30, profile: cut)
                    d.sleeveWrap = add(.wrapped(around: 33, 30, on: sleeve.tone ?? hue) { draw($0, cloth) })
                }
            }
            if let leg = g.leg { d.leg = add(.plain(leg.tone ?? hue)) }
            if let shoe = g.shoe { d.shoe = add(.plain(shoe)) }
            if let shell = g.shell {
                let cap = Cap(shell.mass, depth: shell.depth, back: shell.back, edge: shell.edge), tone = shell.tone ?? hue, cloth = Cloth(tone: tone, around: 220, height: 72, profile: cap.mass)
                d.cap = cap
                d.lining = add(.plain(tone.shade))
                d.cover = add(.wrapped(around: cloth.around, cloth.height, on: tone) { shell.draw($0, cloth) })
            }
            return d
        }
        let cap = Cap(hairdo.mass, depth: hairdo.depth, back: hairdo.back, fall: hairdo.fall, edge: hairdo.edge)
        hair = cap
        combed = hairdo.strands.map { line in
            let p = line.map { V2($0.x.radians, cap.mass.row($0.y)) }, last = p.count - 1
            return (0...(last * 3)).map { k in let i = min(last - 1, k / 3); return curve(p[max(0, i - 1)], p[i], p[i + 1], p[min(last, i + 2)], Float(k - i * 3) / 3) }
        }
        let ribbon = add(.plain(hue)), locks = hairBack
        soft = hairdo.tails.map { s in (s, true, s.tone.map { add(.plain($0)) } ?? locks, ribbon) } + self.wearing.flatMap { g in g.ends.map { s in (s, false, add(.plain(s.tone ?? hue)), ribbon) } }
        props = PropPapers(add, ink: ink, shade: shade)
        cutouts = list
    }

    private func finish(_ solid: Solid, _ depth: Float, pen: Float = 1.9) -> Solid {
        var s = solid
        s.shade = .init(shade, depth: depth)
        // Small people are drawn with the same pen as big ones.
        s.ink = .init(ink, width: pen / build.size, seed: s.id)
        return s
    }

    /// Where the parts of the skeleton are for a pose.
    struct Skeleton { var root: Frame, hips: Frame, chest: Frame, neck: Frame, head: Frame }

    func skeleton(_ p: PersonPose, _ root: Frame) -> Skeleton {
        let hips = root.moved(p.hips.v).turned(p.hipTurn, about: V3(0, 26, 0))
        let chest = hips.turned(p.twist, nod: p.bend + build.stoop, tilt: p.lean, about: V3(0, 26, 0))
        let neck = chest.moved(V3(0, 70.5, 1 + build.stoop * 0.3)).turned(p.turn, nod: p.nod, tilt: p.tilt)
        return Skeleton(root: root, hips: hips, chest: chest, neck: neck, head: neck.moved(V3(0, 20.5 * build.head, 0)))
    }

    /// Where everything soft would hang if nobody moved: straight down from where it's tied on.
    func hang(_ bones: Skeleton, lie: Float) -> [[V3]] {
        soft.map { s in
            let from = s.onHead ? bones.head : bones.chest, big = s.onHead ? build.head : 1, start = from(s.strand.path[0] * big), down = lie > 0.5 ? from.axes : Self.upright(from)
            return s.strand.path.map { start + down * (($0 - s.strand.path[0]) * big) }
        }
    }
    /// And where it can be after swinging, because it lies on the clothes and never in them.
    func lay(_ line: [V3], _ i: Int, on bones: Skeleton) -> [V3] {
        let s = soft[i].strand
        return line.enumerated().map { k, p in k == 0 ? p : bones.chest(outside(bones.chest.local(p), by: s.wide[k] * s.depth + 0.5)) }
    }

    /// Only the turn of a part, without its nod and tilt.
    private static func upright(_ f: Frame) -> simd_float3x3 {
        let z = f.axes.columns.2, l = simd_length(V2(z.x, z.z))
        guard l > 0.05 else { return f.axes }
        return simd_float3x3(V3(z.z / l, 0, -z.x / l), V3(0, 1, 0), V3(z.x / l, 0, z.z / l))
    }

    /// The nearest place outside the clothes, seen from the chest, whatever is worn and however far it stands out.
    func outside(_ p: V3, by r: Float = 3) -> V3 {
        var q = p
        for d in dressed {
            guard let profile = d.profile, p.y < profile.rows[0].y, let low = profile.rows.last, p.y > low.y - 4 else { continue }
            let row = profile.row(p.y) * Float(profile.rows.count - 1), i = min(profile.rows.count - 2, Int(row)), a = profile.rows[i], b = profile.rows[i + 1], t = row - Float(i)
            let wide = a.wide + (b.wide - a.wide) * t + r, deep = a.deep + (b.deep - a.deep) * t + r, k = simd_length(V2(q.x / wide, q.z / deep))
            if k < 1 { q = k > 0.1 ? V3(q.x / k, q.y, q.z / k) : V3(q.x, q.y, deep) }
        }
        return q
    }

    /// The person as solids. Feet stand where they are; the hem is how far loose cloth lags behind.
    /// The body is 0 in the painter's order and the head 50. Everything else finds its place between them.
    func solids(_ p: PersonPose, _ bones: Skeleton, hands: [V3], feet: [V3], toes: [Float], hem: V2, hairLag: V3, ends: [[V3]] = [], face mask: Face, held: [Solid], view: simd_float3x3) -> [Solid] {
        func seen(_ rings: [Ring]) -> [Ring] { rings.map { Ring(view * $0.at, side: view * $0.side, front: view * $0.front) } }
        var out: [Solid] = []
        let root = bones.root, chest = bones.chest, hips = bones.hips, head = bones.head, big = build.head

        // Body: one barrel for every garment, from the shoulders down to the hem.
        func barrel(_ profile: Profile, sway: Float) -> [Ring] {
            profile.rows.map { r in
                // It bends between hips and chest, and what's below the hips swings.
                let up = ramp(r.y, 24, 52), low = max(0, 26 - r.y) / 16, loose = low * sway
                var drop = V3(hem.x * loose, 0, hem.y * loose), wide = r.wide, deep = r.deep
                if p.sit > 0 { drop += V3(0, low * 4, low * 9) * p.sit; deep += low * 7 * p.sit * sway; wide += low * 2 * p.sit }
                let at = V3(0, r.y, 0)
                let x = simd_normalize(hips.axes.columns.0 * (1 - up) + chest.axes.columns.0 * up), z = simd_normalize(hips.axes.columns.2 * (1 - up) + chest.axes.columns.2 * up)
                return Ring(hips(at + drop) * (1 - up) + chest(at) * up, side: x * wide, front: z * deep)
            }
        }
        var trunk: [Volume] = []
        for (layer, d) in dressed.enumerated() {
            func round(_ id: Int, _ rings: [Ring], _ order: Float, _ plain: Int, _ cloth: Int, _ depth: Float, _ pen: Float) {
                var s = Solid(id, .tube, rings, order: order, fill: plain)
                s.ends = .zero
                s.wrap = cloth
                out.append(finish(s, depth, pen: pen))
            }
            if let body = d.garment.body, let profile = d.profile {
                let rings = barrel(profile, sway: body.sway)
                round(layer, rings, Float(layer), d.plain, d.cloth, body.shade, body.pen)
                trunk.append(Volume(seen(rings)))
            }
            for (i, trim) in d.trims.enumerated() {
                let cut = d.garment.trims[i]
                round(10 + layer * 3 + i, barrel(trim.profile, sway: cut.sway), Float(layer) + 0.7, trim.cloth, trim.cloth, cut.shade, cut.pen)
            }
        }
        /// Hair swings after the head, its tips most. What's below the chin hangs straight down, however the head is held.
        func crown(_ cap: Cap, loose: Float = 1) -> [Ring] {
            let f = Frame(head.at + hairLag * 0.25 * loose, axes: head.axes), plumb = Self.upright(head), long = hairdo.fall != nil && p.lie < 0.5 && loose == 1
            return cap.mass.rows.enumerated().map { i, r in
                let low = Float(i) / Float(cap.mass.rows.count - 1), hang = long ? ramp(r.y, -14, -34) : 0
                var at = f(0, r.y * big, r.ahead * big), x = f.axes.columns.0, z = f.axes.columns.2
                if hang > 0 {
                    at = mix(at, f(0, -14 * big, 0) + V3(0, (r.y + 14) * big, 0) + plumb.columns.2 * (r.ahead * big), hang)
                    x = simd_normalize(mix(x, plumb.columns.0, hang))
                    z = simd_normalize(mix(z, plumb.columns.2, hang))
                }
                return Ring(at + hairLag * (low * low * loose), side: x * (r.wide * big), front: z * (r.deep * big))
            }
        }
        let mass = crown(hair)
        let top: Float = 50, skullRings = Self.skull.rings(head, scale: big), cheekbone = Volume(seen(skullRings)), mane = Volume(seen(mass)), middle = (view * chest(0, 45, 0)).z
        func place(_ at: V3, _ size: Float) -> Float {
            let c = view * at, d = c.z + size - (trunk.compactMap { $0.front(c.xy) }.max() ?? middle), order = min(40, max(-40, d + (d > 0 ? 4 : 0)))
            guard let front = cheekbone.front(c.xy) ?? mane.front(c.xy), c.z + size > front + 2 else { return order }
            return top + 12 + min(20, c.z + size - front)
        }

        // Legs and shoes, always under the hem
        let legs = dressed.last { $0.garment.leg != nil }, shoes = dressed.last { $0.garment.shoe != nil }
        for i in 0..<2 {
            let s: Float = i == 0 ? -1 : 1, hip = hips(V3(s * 9, 26, 0)), ankle = feet[i] + root.axes * V3(0, 6, -1)
            let knee = reach(from: hip, to: ankle, 10.5, 10.5, hint: root.axes * V3(s * 0.25, 0, 1), stretch: 1.5), wide = legs?.garment.leg?.wide ?? V2(6.2, 5.6)
            let near = (view * ((hip + ankle) / 2)).z - (view * root(0, 10, 0)).z
            let leg = Solid(20 + i, .tube, .along([hip, knee.middle, knee.end], [wide.x, (wide.x + wide.y) / 2, wide.y].map { V2($0, $0) }, cuts: 3, side: root.axes.columns.0), order: -20 + near * 0.5, fill: legs?.leg ?? skin)
            out.append(finish(leg, 3.4, pen: 1.75))
            if let d = shoes {
                let sole = Frame(feet[i] + root.axes * V3(s * 1, 3.2, 2.4), axes: root.axes).turned(s * 14, nod: toes[i])
                out.append(finish(Solid(24 + i, .egg, Self.shoe.rings(sole), order: -20 + near * 0.5 + 1, fill: d.shoe), 1.4, pen: 1.75))
            }
        }

        // Arms: the hand, then the sleeve over the wrist
        let sleeves = dressed.filter { $0.garment.sleeve != nil }
        for i in 0..<2 {
            let s: Float = i == 0 ? -1 : 1, shoulder = chest(V3(s * 16.5, 55 + p.shrug, 0)), tuck = i == 0 ? p.tuckLeft : p.tuckRight
            // Elbows point back, and to the side when the hands are busy in front.
            let busy = ramp(chest.local(hands[i]).z, 8, 18) * (1 - tuck * 0.5), elbow = mix(V3(s * 0.6, -0.2, -0.75), V3(s, -0.5, 0), busy) + V3(-s * 0.3, -0.6, 0) * tuck
            let arm = reach(from: shoulder, to: hands[i], 12.5, 10.5, hint: chest.axes * simd_normalize(elbow), stretch: 1.75)
            // A raised arm is in front of the head as soon as any part of it is, or hair would be caught in it.
            let raised = 4 + 4 * ramp(arm.end.y - shoulder.y, -8, 8)
            let along = [mix(shoulder, arm.middle, 0.6), arm.middle, mix(arm.middle, arm.end, 0.35), mix(arm.middle, arm.end, 0.7), arm.end].map { max(place($0, raised), place($0 + V3(0, 5, 0), raised)) }.max()!
            let order = along > top ? along : place((arm.middle + arm.end) / 2, 4), points = (view * simd_normalize(arm.end - arm.middle)).z
            for (layer, d) in sleeves.enumerated() {
                let sleeve = d.garment.sleeve!, wrist = arm.end + (arm.middle - arm.end) * (1.2 - 0.82 * sleeve.reach)
                var tube = Solid(30 + i * 4 + layer, .tube, .along([shoulder, arm.middle, wrist], [sleeve.wide.x, (sleeve.wide.x + sleeve.wide.y) / 2, sleeve.wide.y].map { V2($0, $0) }, cuts: 3, side: chest.axes.columns.2), order: order + Float(layer) * 0.8, fill: d.sleeve)
                tube.wrap = d.sleeveWrap
                tube.ends = V2(1, 0.45)
                out.append(finish(tube, 3.2, pen: 1.75))
            }
            let palm = Frame(arm.end, axes: chest.axes), fist = max(order, place(arm.end, 5) - 1)
            out.append(finish(Solid(40 + i, .egg, Self.fist.rings(palm), order: points > 0.55 ? fist + 2 : order - 0.8, fill: skin), 1.2, pen: 1.65))
        }

        // Head
        var skull = Solid(50, .egg, skullRings, order: top, fill: skin)
        let looks = view * head.axes.columns.2, away = looks.x / max(0.001, simd_length(V2(looks.x, looks.z))), slide = -away * abs(away) * Float(13).radians
        func feature(_ paper: Int, _ x: Float, _ y: Float, _ w: Float, _ h: Float) -> Patch {
            var q = Self.skull.patch(paper, x, y, w, h)
            q.phi += slide
            return q
        }
        let brows: Float = mask.eyes == .wide ? 3 : 0, shut = mask.lids < 0.3
        for s in [-1, 1] as [Float] {
            skull.patches.append(feature(cheek, s * 18, -13, 6, 3.5))
            let tile = face + (shut && [.open, .wide, .aside].contains(mask.eyes) ? Face.Eyes.shut : mask.eyes).rawValue, tall: Float = shut ? 1 : [.open, .wide, .aside].contains(mask.eyes) ? mask.lids : 1
            var eye = feature(tile, s * 11.5 + p.look.x, -5 + p.look.y - (shut ? 1 : 0), 5.5, 5 * tall)
            // The slanted eyes of an oops look at each other.
            if mask.eyes == .oops, s < 0 { eye.wide *= -1 }
            skull.patches.append(eye)
            skull.patches.append(feature(brow, s * 11.5, 2 + brows + (mask.eyes == .aside && s > 0 ? 2.5 : 0) - (shut ? 0.6 : 0), 5, 2))
        }
        skull.patches.append(feature(mouths + mask.mouth.rawValue, 0, mask.mouth == .calm ? -15.3 : -15.8, 7, 4.5 * mask.lips))
        if look.glasses {
            for s in [-1, 1] as [Float] {
                let lens = (0...14).map { k -> V2 in let a = Float(k) / 14 * 2 * .pi; return Self.skull.spot(s * 11.5 + 8.6 * sin(a), -5 + 7.8 * cos(a)) + V2(slide, 0) }
                skull.strokes.append(Stroke(rim, width: 1.6, lens, lift: 0.8))
                skull.strokes.append(Stroke(rim, width: 1.5, [Self.skull.spot(s * 20, -3.6) + V2(slide, 0), V2(s * Float(70).radians, Self.skull.row(-3)), V2(s * Float(96).radians, Self.skull.row(-3.5))], lift: 1))
            }
            skull.strokes.append(Stroke(rim, width: 1.5, [Self.skull.spot(-3, -4) + V2(slide, 0), Self.skull.spot(0, -3.4) + V2(slide, 0), Self.skull.spot(3, -4) + V2(slide, 0)], lift: 1.2))
        }
        out.append(finish(skull, 3.7))
        for s in hairdo.ears ? [-1, 1] as [Float] : [] {
            let at = head.moved(V3(s * 29, -6, -2.5) * big), near = (view * (head.axes * V3(s, 0, -0.1))).z
            var ear = finish(Solid(s < 0 ? 51 : 52, .egg, Self.lobe.rings(at, scale: big), order: near > 0 ? top + 2 : top - 2, fill: skin), 0.1, pen: 1.6)
            ear.melts = [(50, ramp(near, 0.02, 0.2) * 0.6)]
            out.append(ear)
        }

        // Hair: the far half behind everything, the near half over the head
        let covered = dressed.contains { $0.cap != nil }
        let locks = covered ? [] : hairdo.locks.map { l -> Tuft in
            let a = l.round.radians, b = l.up.radians
            return Tuft(head.axes * V3(sin(a) * cos(b), sin(b), cos(a) * cos(b)), height: l.height * big, spread: l.spread, along: head.axes * V3(cos(a), 0, -sin(a)), stretch: l.long)
        }
        for half in [Cut.Half.far, .near] {
            var s = Solid(half == .far ? 55 : 56, .egg, mass, order: half == .far ? -45 : top + 5, fill: half == .far ? hairBack : hairTone)
            s.cut = Cut(hair.border, half: half, hug: 0.9)
            s.tufts = locks
            if half == .near { s.strokes = combed.map { Stroke(hairLine, width: 1, $0, lift: 0.1) } }
            out.append(finish(s, half == .far ? 0 : 4.4))
        }
        let ball = Profile([V2(0, 0.92), V2(0.72, 0.64), V2(1, 0), V2(0.72, -0.64), V2(0, -0.92)], rows: 9)
        for (i, knot) in (covered ? [] : hairdo.knots).enumerated() {
            let at = head(knot.at * big) + hairLag * 0.5, size = knot.size * big
            var s = Solid(60 + i, .egg, ball.rings(Frame(at, axes: head.axes), scale: size), order: (view * (at - head.at)).z > 8 ? top + 6 : top - 3, fill: hairTone)
            s = finish(s, size * 0.3)
            out.append(s)
        }

        // Hats and hoods, over the hair
        for (layer, d) in dressed.enumerated() {
            guard let cap = d.cap, let shell = d.garment.shell else { continue }
            let rings = crown(cap, loose: 0.4)
            for half in [Cut.Half.far, .near] {
                var s = Solid(100 + layer * 3 + (half == .far ? 0 : 1), .egg, rings, order: half == .far ? -46 : top + 9, fill: half == .far ? d.lining : d.plain)
                s.cut = Cut(cap.border, half: half, hug: 0.92)
                if half == .near { s.wrap = d.cover }
                out.append(finish(s, half == .far ? 0 : 4.4))
            }
            if let bobble = shell.bobble {
                let at = head(V3(0, bobble.x, -shell.back) * big) + hairLag * 0.5
                out.append(finish(Solid(102 + layer * 3, .egg, ball.rings(Frame(at, axes: head.axes), scale: bobble.y * big), order: top + 10, fill: d.plain), bobble.y * 0.3))
            }
        }

        // Whatever hangs and swings
        for (i, line) in ends.enumerated() {
            let (strand, onHead, paper, tie) = soft[i], n = line.count, scale = onHead ? big : 1
            var rings = [Ring].along(line, strand.wide.map { V2($0, $0 * strand.depth) * scale }, cuts: strand.waves > 0 ? 5 : 2, side: (onHead ? head : chest).axes.columns.0)
            for k in rings.indices where strand.waves > 0 {
                let swell = 0.8 + 0.24 * abs(sin(Float(k) / Float(rings.count - 1) * .pi * Float(strand.waves)))
                rings[k].side *= swell
                rings[k].front *= swell
            }
            var s = Solid(80 + i * 2, .tube, rings, order: place(line[n / 2], strand.wide[n / 2]), fill: paper)
            s.ends = V2(0.6, strand.depth < 0.6 ? 0 : 0.8)
            s.strokes = (0..<strand.waves).map { k in let t = (Float(k) + 0.9) / Float(strand.waves); return Stroke(hairLine, width: 1, [V2(-1.3, t - 0.06), V2(0, min(1, t + 0.06)), V2(1.3, t - 0.06)], lift: 0.1) }
            out.append(finish(s, 2.6, pen: 1.7))
            if let end = strand.tie {
                let knot = ball.rings(Frame(end == .start ? line[0] : line[n - 1], axes: head.axes), scale: (end == .start ? 5 : 3.8) * scale)
                out.append(finish(Solid(81 + i * 2, .egg, knot, order: s.order + 1, fill: tie), 1, pen: 1.5))
            }
        }

        for var s in held {
            let c = s.rings[s.rings.count / 2].at
            s.order += place(c, 3)
            out.append(s)
        }
        return out
    }

    /// For looking at the model before it can move.
    public func standIn(turn: Float) -> [Solid] {
        let p = PersonPose(), root = Frame().turned(turn), bones = skeleton(p, root)
        return solids(p, bones, hands: [bones.chest(p.left.v), bones.chest(p.right.v)], feet: [root(p.footLeft.v), root(p.footRight.v)], toes: [0, 0], hem: .zero, hairLag: .zero, ends: hang(bones, lie: 0).enumerated().map { lay($1, $0, on: bones) }, face: Face(), held: [], view: Frame.rotation(0, nod: 12))
    }
}
