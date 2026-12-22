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
    /// What it sleeps under.
    public let blanket: Cloth
    public init(_ look: PersonLook, cloth: Cloth? = nil, blanket: Cloth? = nil) {
        self.look = look
        self.cloth = cloth
        self.blanket = blanket ?? Cloth(.dots, "Honey")
    }

    /// Next to a grown-up. All lengths are in units of its own size.
    static let size: Float = 0.78

    enum Paper: Int, CaseIterable { case skin, shade, ink, curl, onesie, body, limb, foot, ear, cheek, lips, freckles, lashes, spot, blanket, eyes }
    enum Part: Int { case body, head, curl, blanket = 5, leg = 10, foot = 14, arm = 20, hand = 24, ear = 30, finger = 40 }

    /// A big round forehead, and full cheeks low down.
    static let skull = Profile([V2(0, 26), V2(11, 24.2), V2(20.4, 18.2), V2(26.4, 8), V2(28.3, -3.5), V2(25.6, -14.6), V2(16, -22.6), V2(0, -25.4)], rows: 13, depth: { 0.95 + 0.06 * ramp($0, -14, 6) }, ahead: { 1.5 * ramp($0, 4, -12) - 0.7 })
    private static let lobe = Profile([V2(0, 5.5), V2(4, 3.4), V2(5, 0), V2(4, -3.4), V2(0, -5.5)], rows: 6, depth: 0.9)
    private static let fist = Profile([V2(0, 5.1), V2(4, 3.2), V2(5, 0), V2(4, -3.4), V2(0, -4.8)], rows: 7, depth: 0.94)
    private static let foot = Profile([V2(0, 7), V2(4.4, 5), V2(5.3, 1), V2(4.6, -3.4), V2(0, -5.6)], rows: 8, depth: 0.82)
    private static let finger = Profile([V2(0, 3.4), V2(1.9, 1.9), V2(2.1, -0.6), V2(0, -3.4)], rows: 5)
    /// The one curl: up from the crown, over to our right and in. It's deep enough to be one from the side as well.
    private static let curl: [V3] = {
        let loop = (0...8).map { k -> V3 in
            let t = Float(k) / 8, a = (180 - 250 * t).radians, r = 6.6 - 3.9 * t
            return V3(1.8 + r * cos(a), 32 + r * sin(a), 5 * t - 2.5)
        }
        let p = [V3(-0.8, 25, 0), V3(-4.2, 28.4, -1.2)] + loop, last = p.count - 1
        return (0...(last * 2)).map { k in let i = min(last - 1, k / 2); return curve(p[max(0, i - 1)], p[i], p[i + 1], p[min(last, i + 2)], Float(k - i * 2) / 2) }
    }()

    public var cutouts: [Cutout] {
        let dark = look.skin % 6 > 3, pupil: Tone = dark ? 0x33201D : Hue.ink.deep, line: Tone = dark ? 0x4A2E27 : Hue.ink, skin = look.skinTone
        let tone = cloth?.fabric.base ?? look.cloth, fabric = cloth.flatMap { $0.pattern == .plain ? nil : $0.fabric }, trim = fabric?.accent ?? tone.mixed(tone.light, 0.6), quilt = blanket.fabric
        // Small people are drawn with the same pen as big ones, but in smaller steps, or their eyes would have corners.
        let step: CGFloat = 1.2, pen = 1.9 / CGFloat(Self.size) / step, rosy = look.extras.contains(.rosy)
        func drawing(_ w: CGFloat, _ h: CGFloat, _ draw: @escaping @Sendable (Pen) -> Void) -> Cutout {
            .drawing(w, h, fine: 2) { p in
                (p.weight, p.wander) = (step, 0)
                draw(p)
            }
        }
        @Sendable func weave(_ p: Pen, _ around: CGFloat, _ height: CGFloat) { if let fabric { p.weave(CGRect(x: -around / 2, y: 0, width: around, height: height), fabric, scale: 0.6) } }
        /// A collar or a cuff, down to `y` or from there on.
        @Sendable func band(_ p: Pen, _ around: CGFloat, _ y: CGFloat, _ height: CGFloat) {
            p.paint(p.box(-around / 2 - 1, height > 0 ? y : y + height, around + 2, abs(height), 0), trim)
            p.paint(p.box(-around / 2 - 1, y - 0.5, around + 2, 1, 0), tone.deep.alpha(0.8))
        }
        return Paper.allCases.flatMap { paper -> [Cutout] in
            switch paper {
            case .skin: [.plain(skin)]
            case .shade: [.shade]
            case .ink: [.line(Hue.ink)]
            case .curl: [.line(look.hairTone)]
            case .onesie: [.plain(tone)]
            case .body: [.wrapped(around: 132, 40, on: tone) { p in
                p.weight /= CGFloat(Self.size)
                p.paint(p.oval(0, 23, 8.8, 9.2), tone.light.alpha(0.7))
                weave(p, 132, 40)
                band(p, 132, 6.6, -8)
                // A flap on the bottom with two buttons, for obvious reasons. Its sides would meet where the bottom is round.
                p.moved(66, 0) {
                    p.line([(-17, 31.4), (-8, 30.3), (0, 30), (8, 30.3), (17, 31.4)], 0.5, tone.deep)
                    for x in [-8, 8] as [CGFloat] { p.shape(p.oval(x, 30.3, 1.8, 1.8), Hue.cream, shade: 0, line: 0.4) }
                }
            }]
            case .limb: [.wrapped(around: 40, 28, on: tone) { p in
                weave(p, 40, 28)
                band(p, 40, 20.4, 9)
            }]
            case .foot: [.wrapped(around: 31, 13, on: skin, fine: 1.5) { p in
                // The sole with its pads in front, and toes on top.
                let pink = Hue.rose.alpha(0.6)
                p.paint(p.oval(0, 8.5, 3.6, 2.6), pink)
                for (x, r) in [(-4.7, 1.6), (-2.1, 1.2), (0.1, 1.1), (2.1, 1), (3.9, 0.9)] as [(CGFloat, CGFloat)] { p.paint(p.oval(x, 3.6, r, r), pink) }
                for x in [-3.4, -1.1, 1.1, 3.4] as [CGFloat] { p.line([(15.5 + x, 0.8), (15.5 + x, 3.6)], 0.35, skin.deep) }
            }]
            case .ear: [drawing(8, 8) { $0.line([(-1.6, -2.6), (1.2, -2), (1.6, 0.5), (-0.3, 2.2)], 0.45 * pen, skin.deep) }]
            case .cheek: [drawing(13, 8) { $0.paint($0.oval(0, 0, 6, 3.6), rosy ? Hue.rose.mixed(Hue.brick, 0.25).alpha(0.8) : Hue.rose.alpha(0.6)) }]
            case .lips: [drawing(8, 4) { $0.line([(-3.2, 1.2), (0, -1.1), (3.2, 1.2)], 0.75 * pen, line) }]
            // Those of the little things that make a face which a baby can have too.
            case .freckles: [drawing(14, 8) { p in for (x, y) in [(-4.4, -0.6), (-1.6, 1.5), (0.6, -1.4), (3.2, 0.9), (5.2, -1)] as [(CGFloat, CGFloat)] { p.dot(x, y, 0.62, skin.mixed(Hue.walnut, 0.5)) } }]
            case .lashes: [drawing(7, 7) { p in
                p.line([(-2.4, 1.5), (1.5, -0.9)], 0.75 * pen, line)
                p.line([(-2.6, -0.4), (0.2, -2.7)], 0.7 * pen, line)
            }]
            case .spot: [drawing(4, 4) { $0.dot(0, 0, 0.9, line) }]
            case .blanket: [.wrapped(around: 96, 62, on: quilt.base) { p in
                p.weave(CGRect(x: -48, y: 0, width: 96, height: 62), quilt, scale: 0.7)
            }]
            case .eyes:
                Face.Eyes.allCases.map { eyes in drawing(11, 10) { p in
                    switch eyes {
                    case .open: p.paint(p.oval(0, 0, 2.8, 3.4), pupil); p.dot(0.9, -1.3, 0.9, Hue.white)
                    case .shut: p.line([(-4, -1.2), (0, 1.3), (4, -1.2)], 0.95 * pen, line)
                    case .happy: p.line([(-4, 1.8), (0, -2), (4, 1.8)], pen, line)
                    case .wide: p.shape(p.oval(0, 0, 3.6, 4.2), Hue.white, shade: 0, line: 0.6 * pen); p.paint(p.oval(0, 0, 2, 2.5), pupil)
                    case .aside: p.paint(p.oval(1.5, -1.3, 2.7, 3.2), pupil); p.dot(2.2, -2.4, 0.8, Hue.white)
                    case .oops: p.line([(-3.4, 2), (3.4, -2)], pen, line)
                    }
                } } + Face.Mouth.allCases.map { mouth in drawing(13, 9) { p in
                    switch mouth {
                    case .calm: p.line([(-2.5, -0.5), (0, 0.6), (2.5, -0.5)], 0.8 * pen, line)
                    case .laugh: p.shape(p.blob([(-5, -2.7), (5, -2.7), (2.6, 2.8), (-2.6, 2.8)], tension: 0.6), Hue.brick, shade: 0, line: 0.6 * pen)
                    case .round: p.shape(p.oval(0, 0, 2.5, 2.9), Hue.brick, shade: 0, line: 0.6 * pen)
                    case .wavy: p.line([(-4.5, 1), (-1.5, -1.3), (1.5, 1), (4.5, -0.8)], 0.8 * pen, line)
                    case .crooked: p.line([(-2.8, 0.5), (3.2, -0.6)], 0.8 * pen, line)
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

    /// A limb from its root through the joint to its end, as rings evenly along the way. The joint is rounded off as wide as the limb is there,
    /// or the outline would be lost at a sharp knee.
    static func bent(_ path: [V3], _ wide: [Float], rings n: Int = 9) -> (points: [V3], wide: [Float]) {
        let (a, k, b) = (path[0], path[1], path[2]), u = simd_normalize(a - k), v = simd_normalize(b - k), half = acos(min(1, max(-1, simd_dot(u, v)))) / 2
        let cut = min(wide[1] / max(0.01, tan(half)), 0.42 * min(simd_distance(a, k), simd_distance(b, k)))
        var way = [a, k, b], size = wide
        if cut > 0.25, half > 0.05 {
            let corner = k + simd_normalize(u + v) * (cut * (1 - sin(half)) / cos(half))
            (way, size) = ([a, k + u * cut, corner, k + v * cut, b], [wide[0], wide[1], wide[1], wide[1], wide[2]])
        }
        // Finely along the curve, and then evenly by length.
        let last = way.count - 1
        var fine: [(at: V3, wide: Float)] = []
        for i in 0..<last {
            for step in 0..<8 {
                let t = Float(step) / 8
                fine.append((curve(way[max(0, i - 1)], way[i], way[i + 1], way[min(last, i + 2)], t), size[i] + (size[i + 1] - size[i]) * t))
            }
        }
        fine.append((b, size[last]))
        var run: [Float] = [0]
        for i in fine.indices.dropFirst() { run.append(run[i - 1] + simd_distance(fine[i].at, fine[i - 1].at)) }
        let long = run[run.count - 1]
        var points: [V3] = [], widths: [Float] = [], j = 0
        for r in 0..<n {
            let s = long * Float(r) / Float(n - 1)
            while j < fine.count - 2, run[j + 1] < s { j += 1 }
            let t = min(1, max(0, (s - run[j]) / max(0.0001, run[j + 1] - run[j])))
            points.append(mix(fine[j].at, fine[j + 1].at, t))
            widths.append(fine[j].wide + (fine[j + 1].wide - fine[j].wide) * t)
        }
        return (points, widths)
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
        out.append(shaded(body, 5))
        let trunk = Volume(seen(spine), ends: body.ends), middle = (view * spine[4].at).z

        let skull = Self.skull.rings(head), face = Volume(seen(skull)), top: Float = m.headFirst ? 50 : -50
        /// Where something of this size at this point comes in the painter's order.
        func place(_ at: V3, _ size: Float) -> Float {
            let c = view * at, order = min(40, max(-40, c.z + size - (trunk.front(c.xy) ?? middle)))
            guard top > 0, let cheek = face.front(c.xy), c.z + size > cheek else { return order }
            return top + 5 + min(40, c.z + size - cheek)
        }
        /// One tube from end to end, so that cloth and line go round the joint.
        func limb(_ part: Part, _ i: Int, _ path: [V3], _ wide: [Float], side: V3, _ order: Float) -> Solid {
            let even = Self.bent(path, wide)
            var s = Solid(part.rawValue + i, .tube, .along(even.points, even.wide.map { V2($0, $0) }, cuts: 1, side: side), order: order, fill: Paper.onesie.rawValue)
            s.wrap = Paper.limb.rawValue
            s.ends = V2(1, 0.45)
            return shaded(s, 2.8, ink: 1.85)
        }

        for (i, s) in [(0, -1), (1, 1)] as [(Int, Float)] {
            // Legs
            let hips = spine[6], hip = hips.at + hips.side * (s * 0.48) + hips.front * 0.35, knee = m.knees[i], ankle = m.feet[i]
            let leg = limb(.leg, i, [hip, knee, ankle], [7.4, 6.8, 5.6], side: root.axes.columns.0, max(place((hip + knee * 2) / 3, 6.5) + 0.5, place((knee + ankle) / 2, 6)))
            out.append(leg)
            let toes = simd_normalize(m.toes[i]), sole = simd_normalize(simd_cross(root.axes.columns.0, toes)), foot = Frame(ankle + toes * 2.2 + sole * 0.6, along: toes, front: sole)
            // It's in front of the leg as long as the toes are nearer to us than the shin. The big one is always on the inside.
            let tip: V3 = ankle + toes * 5 - (knee + ankle) / 2, ahead = (view * tip).z > -1
            var bare = Solid(Part.foot.rawValue + i, .egg, Self.foot.rings(foot).map { Ring($0.at, side: $0.side * s, front: $0.front) }, order: leg.order + (ahead ? 1 : -1), fill: Paper.skin.rawValue)
            bare.wrap = Paper.foot.rawValue
            out.append(shaded(bare, 1.2, ink: 1.75))

            // Arms. Lying on its side it bends them in front of itself.
            let high = spine[1], shoulder = high.at + high.side * (s * 0.8), lies = ramp(p.lie, 0.5, 1), elbow = mix(V3(s, -0.9, -0.25), V3(1, -0.5, 0.2), lies)
            let arm = reach(from: shoulder, to: m.hands[i], 11.5 + 3 * lies, 10.5 + 6 * lies, hint: seat.axes * elbow, stretch: 1.6)
            let points = [arm.middle, mix(arm.middle, arm.end, 0.5), arm.end], nearest = points.map { place($0, 5) }.max()!, way = simd_normalize(arm.end - arm.middle)
            // A raised arm is in front of the head as soon as any part of it is.
            let order = nearest > 50 ? nearest : m.cover > 0.4 && i == 1 ? 46 : place(points[1], 4.8)
            out.append(limb(.arm, i, [shoulder, arm.middle, mix(arm.end, arm.middle, 0.22)], [5.6, 5.4, 4.9], side: seat.axes * V3(s * 0.5, 0, 1), order))
            // Flat on the floor the fingers point ahead, and held out in front they point up, or we'd see only their tips.
            let flat = 1 - ramp((root.local(arm.end)).y, 5, 12), up = ramp(simd_dot(way, seat.axes.columns.2), 0.45, 0.8)
            let fingers = simd_normalize(mix(mix(way, seat.axes.columns.1, up), root.axes.columns.2, flat * 0.9)), palm = Frame(arm.end, along: fingers, front: mix(seat.axes.columns.2, -root.axes.columns.1, flat))
            let fist = Solid(Part.hand.rawValue + i, .egg, Self.fist.rings(palm), order: (view * way).z > -0.3 ? max(order + 1, place(arm.end, 4)) : order - 1, fill: Paper.skin.rawValue)
            out.append(shaded(fist, 1.1, ink: 1.6))
            func grow(_ k: Int, _ way: V3, _ far: Float, thick: Float) {
                out.append(shaded(Solid(Part.finger.rawValue + i * 6 + k, .egg, Self.finger.rings(Frame(arm.end + way * far, along: way, front: palm.axes.columns.2), scale: thick), order: fist.order + 0.3, fill: Paper.skin.rawValue), 0, ink: 1, [(fist.id, 1)]))
            }
            if p.suck[i] > 0.3 { grow(5, simd_normalize(head(0, -14, 27) - arm.end), 3.8 * ramp(p.suck[i], 0.3, 0.8), thick: 1.35) }
            if p.open[i] > 0.05 {
                // Three fat fingers and a thumb can still be counted from across the room.
                for (k, (a, far)) in ([(-95 * s, 4.9), (-46, 5.6), (0, 6.1), (46, 5.6)] as [(Float, Float)]).enumerated() {
                    grow(k, palm.axes * V3(sin(a.radians), cos(a.radians), 0), 0.6 + (far - 0.6) * p.open[i], thick: 1.25)
                }
            }
        }
        out += self.head(m.face, p, head, skull, top, view) + self.curl(head, m.curl, top, view)
        if m.cover > 0.01 { out.append(blanket(m.cover, m.air, root)) }
        return out
    }

    private func head(_ mask: Face, _ p: BabyPose, _ head: Frame, _ rings: [Ring], _ top: Float, _ view: simd_float3x3) -> [Solid] {
        // Seen from the side, a true face would be squeezed against the edge. It slides a little towards us instead, but not once we see the back of the head.
        let looks = view * head.axes.columns.2, far = max(0.001, simd_length(V2(looks.x, looks.z))), away = looks.x / far, slide = -away * abs(away) * Float(14).radians * ramp(looks.z / far, -0.45, -0.05), look = p.look, extras = self.look.extras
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
            if extras.contains(.freckles) { s.patches.append(feature(Paper.freckles.rawValue, side * 15.5, -10.5, 7, 4)) }
            if extras.contains(.lashes) {
                var l = feature(Paper.lashes.rawValue, side * 15.6 + look.x, -3.4 + look.y - (shut ? 2.4 : 0), 3.5, 3.5)
                if side < 0 { l.wide *= -1 }
                s.patches.append(l)
            }
        }
        if extras.contains(.spot) { s.patches.append(feature(Paper.spot.rawValue, 8.8, -17.6, 2, 2)) }
        // Round a thumb only the upper lip can be seen.
        let sucks = max(p.suck.left, p.suck.right) > 0.5
        s.patches.append(sucks ? feature(Paper.lips.rawValue, 0, -12.9, 4, 2) : feature(Self.mouth(mask.mouth), look.x * 0.4, -14.8, 6.5, 4.5 * mask.lips))
        // Turning towards us, an ear comes out from behind the head. The line of the head gives way to it before that, so nothing pops.
        let sides: [Float] = [-1, 1], near = sides.map { (view * (head.axes * V3($0, 0, -0.1))).z }
        let ears = sides.enumerated().map { i, side -> Solid in
            var ear = Solid(Part.ear.rawValue + i, .egg, Self.lobe.rings(head.moved(V3(side * 27, -6, -2))), order: top + (near[i] > 0.3 ? 2 : -2), fill: Paper.skin.rawValue)
            ear.patches = [Patch(Paper.ear.rawValue, phi: side * .pi / 2, row: 0.5, wide: side * 0.95, tall: 0.32)]
            return shaded(ear, 0, ink: 1.6, [(s.id, ramp(near[i], 0.05, 0.3) * 0.55)])
        }
        return [shaded(s, 3.7, ears.indices.map { (ears[$0].id, ramp(near[$0], 0.05, 0.3)) })] + ears
    }

    /// The hair over a wider line of ink, so that it has an edge on any wall.
    private func curl(_ head: Frame, _ lag: V3, _ order: Float, _ view: simd_float3x3) -> [Solid] {
        // However the head turns, the curl nearly faces us, or it would be a spike from the side.
        let looks = view * head.axes.columns.2, round = atan2(looks.x, looks.z), top = head.turned((0.5 * sin(round) - round).degrees), last = Float(Self.curl.count - 1)
        let rings = Self.curl.enumerated().map { i, c in let t = Float(i) / last; return Ring(top(c) + lag * (t * (2 - t)), side: top.axes.columns.0, front: top.axes.columns.2) }
        return ([(.ink, 4.4), (.curl, 2.7)] as [(Paper, Float)]).enumerated().map { k, line in
            var s = Solid(Part.curl.rawValue + k, .line, rings, order: order + ((view * head.axes.columns.1).z > 0 ? 1 : -1.7) + Float(k) * 0.7, fill: Paper.skin.rawValue)
            s.ink = .init(line.0.rawValue, width: line.1, seed: 1)
            return s
        }
    }

    /// It's pulled up from the foot end on the right, and every breath lifts it.
    private func blanket(_ cover: Float, _ air: Float, _ root: Frame) -> Solid {
        let right: Float = 35, left = right - 6 - 48 * cover, swell = ramp(cover, 0, 0.3)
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
