import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import simd

/// The numbers that make a grown-up, a grandparent or a child out of one skeleton. Lengths are in units of their own size.
public struct Stature: Sendable {
    public var size: Float = 1, head: Float = 1
    /// A bent back, in degrees, and how far and fast the steps go.
    public var stoop: Float = 0, pace: Float = 84, stride: Float = 47
    /// How much they bounce when they walk.
    public var bounce: Float = 1

    public static func of(_ build: PersonLook.Build) -> Stature {
        switch build {
        case .adult: Stature()
        case .elder: Stature(size: 0.95, stoop: 5, pace: 58, stride: 36, bounce: 0.8)
        // A baby has a body of its own, `BabyFigure`. Drawn as a person it would be a small child.
        case .child, .baby: Stature(size: 0.72, head: 1.16, pace: 112, stride: 46, bounce: 1.6)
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
    public let look: PersonLook, stature: Stature, wearing: [Garment], hairdo: Hairdo
    public let cutouts: [Cutout]

    /// A piece of plain cloth, and the same with something drawn on it.
    struct Paper { var plain = 0, wrap: Int? }
    /// A part of a garment that lies round the body.
    struct Wrap { var cut: Garment.Body, profile: Profile, edge: [V3], paper: Paper }
    /// A garment with its drawings.
    struct Dressed {
        var garment: Garment, order: Float, body: Wrap?, trims: [Wrap] = [], arm: Garment.Tube?, cap: Cap?, brim: Wrap?
        var sleeve = Paper(), leg = Paper(), shoe = Paper(), shaft = Paper(), hand = Paper(), hat = Paper(), lining = 0
        init(_ garment: Garment, _ order: Float) { (self.garment, self.order) = (garment, order) }
    }
    /// Something that hangs and swings, on the head or on the body.
    struct Soft { var strand: Strand, onHead: Bool, isRibbon = false, paper: Paper, tie: Int }
    /// A flower on the hair: where it is, seen from the middle of the head, and where it looks.
    struct Bloom {
        enum Kind { case flower, leaf, braid }
        var at: V3, round: Float, size: Float, petals: Int, kind: Kind, plain: Int, drawing: Int?
    }
    /// Something hollow on the head, with its border ready for use: hair, a hat, a hood.
    struct Cap {
        var mass: Profile, border: [V3]

        init(_ mass: [V2], rows: Int? = nil, depth: Float, back: Float, fall: (depth: Float, back: Float)? = nil, edge: [V3]) {
            func down(_ y: Float) -> Float { ramp(y, -14, -42) }
            let m = Profile(mass, rows: rows ?? (fall == nil ? 14 : 18), depth: { depth + ((fall?.depth ?? depth) - depth) * down($0) }, ahead: { -back - ((fall?.back ?? back) - back) * down($0) })
            self.mass = m
            border = Self.border(edge.map { V3($0.x.radians, m.row($0.y), $0.z) })
        }

        /// A soft line through the points of a border, once round.
        static func border(_ edge: [V3]) -> [V3] {
            let n = edge.count
            func at(_ i: Int) -> V3 { edge[(i + n) % n] + V3(i < 0 ? -2 * .pi : i >= n ? 2 * .pi : 0, 0, 0) }
            return edge.indices.flatMap { i -> [V3] in
                let cuts = max(1, min(3, Int(simd_length((at(i + 1) - at(i)) * V3(32, 60, 0)) / 5) + 1))
                return (0..<cuts).map { curve(at(i - 1), at(i), at(i + 1), at(i + 2), Float($0) / Float(cuts)) }
            }
        }
    }
    /// The drawings everybody needs, by their place in the list. All eyes and all mouths follow each other.
    struct Papers { var skin = 0, shade = 0, ink = 0, eyes = 0, mouths = 0, brow = 0, cheek = 0, hair = 0, hairBack = 0, hairLine = 0, rim = 0, beard: Int?, moustache: Int?, freckles: Int?, spot: Int?, lashes: Int?, earring: Int? }
    let papers: Papers, dressed: [Dressed], hair: Cap, combed: [[V2]], soft: [Soft], blooms: [Bloom], props: PropPapers
    /// Shoulders that nothing covers.
    let shoulders: Profile?
    /// The colour of whatever is tied into the hair.
    let ribbon: Int
    /// The painter's order of the first thing that's in front of all clothes.
    let front: Float

    static let skull = Profile([V2(0, 28), V2(20, 23), V2(29.5, 4), V2(27, -14), V2(14, -25), V2(0, -27.5)], rows: 13, depth: 0.93)

    public init(_ look: PersonLook, wearing: [Garment]? = nil) {
        self.look = look
        stature = .of(look.build)
        self.wearing = Garment.hoodsDown((wearing ?? Garment.outfit(look)).sorted { $0.slot.rawValue < $1.slot.rawValue })
        hairdo = Hairdo.of(look).under(self.wearing.compactMap(\.shell))
        var list: [Cutout] = [], papers = Papers(), plains: [Tone: Int] = [:]
        func add(_ c: Cutout) -> Int { list.append(c); return list.count - 1 }
        func plain(_ t: Tone) -> Int { plains[t] ?? { let i = add(.plain(t)); plains[t] = i; return i }() }

        let dark = look.isDark, pupil: Tone = dark ? 0x33201D : Hue.ink.deep, pen: Tone = dark ? 0x4A2E27 : Hue.ink, hairs = look.hairTone
        papers.skin = add(.plain(look.skinTone))
        papers.shade = add(.shade)
        papers.ink = add(.line(Hue.ink))
        papers.hair = add(.plain(hairs))
        papers.hairBack = add(.plain(hairs.shade))
        papers.hairLine = add(.line(hairs.deep.alpha(0.6)))
        papers.rim = add(.line(Hue.walnut))
        papers.eyes = list.count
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
        papers.mouths = list.count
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
        papers.brow = add(.drawing(10, 4, fine: 2) { $0.line([(-3.6, 0.5), (0, -0.3), (3.6, 0.5)], 0.7, dark ? pupil : hairs.deep) })
        let rosy = look.extras.contains(.rosy)
        papers.cheek = add(.drawing(12, 7) { $0.paint($0.oval(0, 0, 5.5, 3.2), rosy ? Hue.rose.mixed(Hue.brick, 0.25).alpha(0.8) : Hue.rose.alpha(0.55)) })
        func extra(_ e: PersonLook.Extra, _ w: CGFloat, _ h: CGFloat, _ draw: @escaping @Sendable (Pen) -> Void) -> Int? { look.extras.contains(e) ? add(.drawing(w, h, fine: 2, draw)) : nil }
        let skin = look.skinTone
        papers.beard = extra(.beard, 54, 26) { p in
            // It goes round the jaw from ear to ear.
            p.shape(p.blob([(-27, -8), (-20, -6.6), (-12, -4), (-6, -1.4), (0, -0.2), (6, -1.4), (12, -4), (20, -6.6), (27, -8), (27, 5), (18, 11), (0, 13), (-18, 11), (-27, 5)], tension: 0.5), hairs, shade: 0, line: 0.5)
            for x in [-15, -9, -3, 3, 9, 15] as [CGFloat] { p.line([(x, 3.4 - abs(x) * 0.3), (x * 0.95, 7 - abs(x) * 0.24)], 0.4, hairs.deep) }
        }
        papers.moustache = extra(.moustache, 24, 9) { p in
            p.shape(p.blob([(0, -2.6), (5, -3), (11, 1.6), (6.4, 2), (0, 0.6), (-6.4, 2), (-11, 1.6), (-5, -3)], tension: 0.55), hairs, shade: 0, line: 0.5)
        }
        papers.freckles = extra(.freckles, 14, 8) { p in
            for (x, y) in [(-4.4, -0.6), (-1.6, 1.5), (0.6, -1.4), (3.2, 0.9), (5.2, -1)] as [(CGFloat, CGFloat)] { p.dot(x, y, 0.62, skin.mixed(Hue.walnut, 0.5)) }
        }
        papers.spot = extra(.spot, 4, 4) { $0.dot(0, 0, 0.9, pen) }
        papers.lashes = extra(.lashes, 7, 7) { p in
            p.line([(-2.4, 1.5), (1.5, -0.9)], 0.75, pen)
            p.line([(-2.6, -0.4), (0.2, -2.7)], 0.7, pen)
        }
        papers.earring = look.extras.contains(.earrings) ? add(.plain(Hue.honey)) : nil

        let cap = Cap(hairdo.mass, depth: hairdo.depth, back: hairdo.back, fall: hairdo.fall, edge: hairdo.edge)
        hair = cap
        combed = hairdo.strands.map { line in
            let p = line.map { V2($0.x.radians, cap.mass.row($0.y)) }, last = p.count - 1
            return (0...(last * 3)).map { k in let i = min(last - 1, k / 3); return curve(p[max(0, i - 1)], p[i], p[i + 1], p[min(last, i + 2)], Float(k - i * 3) / 3) }
        }

        /// A point on the hair: degrees from the front, and the height.
        func lying(_ round: Float, _ up: Float) -> V3 {
            let r = cap.mass.rows.min { abs($0.y - up) < abs($1.y - up) }!, wide = cap.mass.wide(up), a = round.radians
            return V3(sin(a) * wide, up, cos(a) * wide * r.deep / max(0.1, r.wide) + r.ahead)
        }
        ribbon = plain(self.wearing.last { $0.body != nil }?.fabric?.base ?? look.cloth)
        let fit = Fitting(self.wearing, look.body)
        var order: Float = 0, clothes: [Dressed] = [], blooms: [Bloom] = [], soft: [Soft] = []
        for t in hairdo.tails { soft.append(Soft(strand: t, onHead: true, paper: Paper(plain: t.tone.map(plain) ?? papers.hairBack), tie: ribbon)) }
        if let g = hairdo.garland {
            let strand = add(.drawing(16, 16) { p in for y in [-3.4, 0.4, 4] as [CGFloat] { p.line([(-7.6, y + 1.6), (0, y), (7.6, y + 1)], 0.5, hairs.deep.alpha(0.6)) } })
            for k in 0..<g.turns {
                let a = Float(k) / Float(g.turns) * 360
                blooms.append(Bloom(at: lying(a, g.up - 5 * (1 - cos(a.radians))), round: a, size: g.size, petals: 0, kind: .braid, plain: papers.hair, drawing: strand))
            }
        }
        for (i, g) in self.wearing.enumerated() {
            let hue = g.fabric?.base ?? g.shoe ?? look.cloth, print = g.fabric.flatMap { $0.pattern == .plain ? nil : $0 }, second = print?.accent ?? hue.deep
            /// In the cloth, or in a colour of its own. Plain cloth needs no drawing.
            func sew(_ own: Tone?, _ shape: Profile, around: Float, long: Float? = nil, _ draw: Garment.Drawing?) -> Paper {
                let c = Unrolled(tone: hue, second: second, around: CGFloat(around), height: CGFloat(long ?? shape.rows[0].y - shape.rows.last!.y), profile: shape, fabric: print)
                guard draw != nil || own == nil && print != nil else { return Paper(plain: plain(own ?? hue)) }
                return Paper(plain: plain(own ?? hue), wrap: add(.wrapped(around: c.around, c.height, on: own ?? hue) { if own == nil { c.weave($0) }; draw?($0, c) }))
            }
            func round(_ b: Garment.Body, _ shape: Profile, _ own: Tone?) -> Wrap {
                let edge = b.edge.map { V3($0.x.radians, shape.row($0.y), 0) }
                return Wrap(cut: b, profile: shape, edge: edge.isEmpty ? [] : Cap.border(edge), paper: sew(own, shape, around: 2 * .pi * (shape.rows.map(\.wide).max() ?? 22), b.draw))
            }
            func tube(_ t: Garment.Tube) -> Paper {
                let long = max(9, 30 * t.reach)
                return sew(t.tone, Profile([V2(t.wide.x, long), V2(t.wide.y, 0)], rows: 6), around: 2 * .pi * max(t.wide.x, t.wide.y, t.middle ?? 0), t.draw)
            }
            func strand(_ s: Strand, onHead: Bool) -> Soft {
                let wide = s.wide.max() ?? 4, long = zip(s.path, s.path.dropFirst()).reduce(Float(0)) { $0 + simd_distance($1.0, $1.1) }
                return Soft(strand: s, onHead: onHead, isRibbon: onHead, paper: sew(s.dye?(hue, second) ?? s.tone, Profile([V2(wide, long), V2(wide, 0)], rows: 4), around: 2 * .pi * wide, s.draw), tie: plain(s.dye?(hue, second) ?? s.tone ?? hue))
            }
            if g.drapes != nil { order += 3.5 }
            var d = Dressed(g, order)
            order += 1
            if !fit.isHidden[i] {
                d.body = fit.bodies[i].map { round(g.body!, $0, g.body!.base) }
                d.trims = zip(g.trims, fit.trims[i]).map { round($0, $1, $0.base ?? hue.light) }
            }
            d.arm = fit.sleeveIsHidden[i] ? nil : fit.sleeves[i]
            if let arm = d.arm { d.sleeve = tube(arm) }
            // Nobody sees a plain hem inside a boot.
            if let leg = g.leg { d.leg = print == nil && leg.reach >= 1 && leg.wide.y < 8.5 && self.wearing.contains { ($0.shaft?.reach ?? 0) >= 0.5 } ? Paper(plain: plain(leg.tone ?? hue)) : tube(leg) }
            if let shaft = g.shaft { d.shaft = tube(shaft) }
            if g.shoe != nil { d.shoe = sew(nil, PersonDrawing.shoe, around: 51, long: 21, g.toe) }
            if let hand = g.hand { d.hand = sew(g.fabric == nil ? hand : nil, PersonDrawing.mitten, around: 34, long: 16) { pen, c in for y in [10.4, 12.4] as [CGFloat] { pen.paint(pen.box(-17, y, 34, 1, 0), c.second.alpha(0.85)) } } }
            d.lining = plain((g.shell?.tone ?? hue).shade)
            if let shell = g.shell {
                let cap = Cap(shell.mass, rows: 12, depth: shell.depth, back: shell.back, edge: shell.edge)
                d.cap = cap
                d.hat = sew(shell.tone, cap.mass, around: 220, long: 72, shell.draw)
                d.brim = shell.brim.map { b in
                    let p = Profile(b.widths, rows: 7, depth: b.depth)
                    return Wrap(cut: b, profile: p, edge: [], paper: sew(b.base, p, around: 170, long: 60, b.draw))
                }
            }
            for b in g.blooms?(hue, second) ?? [] {
                let drawing = b.heart.map { heart in add(.drawing(11, 11, fine: 1.6) { $0.bloom(b, heart) }) }
                blooms.append(Bloom(at: lying(b.round, b.up), round: b.round, size: b.size, petals: b.petals, kind: b.heart == nil ? .leaf : .flower, plain: plain(b.tone), drawing: drawing))
            }
            soft += g.ends.map { strand($0, onHead: false) } + g.ribbons.map { strand($0, onHead: true) }
            clothes.append(d)
        }
        (dressed, self.soft, self.blooms, shoulders, front) = (clothes, soft, blooms, fit.shoulders, max(4, order))
        props = PropPapers(add, ink: papers.ink, shade: papers.shade)
        self.papers = papers
        cutouts = list
    }

    /// The inside of the garment that's drawn as this solid, if one can look into it when nobody is in it.
    func lining(_ id: Int) -> Int? { PersonDrawing.isShaft(id) ? dressed.last { $0.garment.shaft != nil }?.lining : dressed.indices.contains(id) ? dressed[id].lining : nil }

    /// Where the parts of the skeleton are for a pose.
    struct Skeleton { var root: Frame, hips: Frame, chest: Frame, neck: Frame, head: Frame }

    func skeleton(_ p: PersonPose, _ root: Frame) -> Skeleton {
        let hips = root.moved(p.hips.v).turned(p.hipTurn, about: V3(0, 26, 0))
        let chest = hips.turned(p.twist, nod: p.bend + stature.stoop, tilt: p.lean, about: V3(0, 26, 0))
        // A bent back doesn't mean hanging the head.
        let neck = chest.moved(V3(0, 70.5, 1 + stature.stoop * 0.3)).turned(p.turn, nod: p.nod - stature.stoop, tilt: p.tilt)
        return Skeleton(root: root, hips: hips, chest: chest, neck: neck, head: neck.moved(V3(0, 20.5 * stature.head, 0)))
    }

    /// Bones of arms and legs, and how far a limb may stretch before the hand or the foot has to come along. Any further and it would look like rubber.
    static let arm: (upper: Float, lower: Float) = (12.5, 10.5), leg: Float = 10.5, stretch: (arm: Float, leg: Float) = (1.2, 1.25)

    /// Where an arm starts. 0 is on our left, 1 on our right.
    func shoulder(_ i: Int, _ p: PersonPose, _ bones: Skeleton) -> V3 { bones.chest(V3(i == 0 ? -16.5 : 16.5, 55 + p.shrug, 0)) }
    /// Where a leg starts, and where the ankle is above a foot.
    func hip(_ i: Int, _ bones: Skeleton) -> V3 { bones.hips(V3(i == 0 ? -9 : 9, 26, 0)) }
    static func ankle(_ foot: V3, _ root: Frame) -> V3 { foot + root.axes * V3(0, 6, -1) }

    /// Where everything soft would hang if nobody moved: straight down from where it's tied on.
    func hang(_ bones: Skeleton, lie: Float) -> [[V3]] {
        soft.map { s in
            let from = s.onHead ? bones.head : bones.chest, big = s.onHead ? stature.head : 1, start = from(s.strand.path[0] * big), down = lie > 0.5 || s.strand.stiff ? from.axes : Self.upright(from)
            return s.strand.path.map { start + down * (($0 - s.strand.path[0]) * big) }
        }
    }
    /// And where it can be after swinging, because it lies on the clothes and never in them.
    func lay(_ line: [V3], _ i: Int, on bones: Skeleton) -> [V3] {
        let s = soft[i].strand
        return line.enumerated().map { k, p in k == 0 ? p : bones.chest(outside(bones.chest.local(p), by: s.wide[k] * s.depth + 0.5)) }
    }

    /// Only the turn of a part, without its nod and tilt.
    static func upright(_ f: Frame) -> simd_float3x3 {
        let z = f.axes.columns.2, l = simd_length(V2(z.x, z.z))
        guard l > 0.05 else { return f.axes }
        return simd_float3x3(V3(z.z / l, 0, -z.x / l), V3(0, 1, 0), V3(z.x / l, 0, z.z / l))
    }

    /// The nearest place outside the clothes, seen from the chest, whatever is worn and however far it stands out.
    func outside(_ p: V3, by r: Float = 3) -> V3 {
        var q = p
        for d in dressed {
            guard let profile = d.body?.profile, p.y < profile.rows[0].y, let low = profile.rows.last, d.garment.drapes == nil || abs(p.x) < 21, p.y > low.y - 4 else { continue }
            let row = profile.row(p.y) * Float(profile.rows.count - 1), i = min(profile.rows.count - 2, Int(row)), a = profile.rows[i], b = profile.rows[i + 1], t = row - Float(i)
            let wide = a.wide + (b.wide - a.wide) * t + r, deep = a.deep + (b.deep - a.deep) * t + r, k = simd_length(V2(q.x / wide, q.z / deep))
            if k < 1 { q = k > 0.1 ? V3(q.x / k, q.y, q.z / k) : V3(q.x, q.y, deep) }
        }
        return q
    }

    func solids(_ pose: PersonPose, _ bones: Skeleton, _ moment: PersonMoment, view: simd_float3x3) -> [Solid] { PersonDrawing(self, pose, bones, moment, view: view).solids }
}
