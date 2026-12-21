import HearthFigure
import simd

/// What moves by itself around a pose: where hands and feet really are, and what lags behind.
struct PersonMoment {
    var hands: [V3], feet: [V3]
    /// How far the soles are tipped, in degrees.
    var toes: [Float]
    /// How far loose cloth and hair are behind the body.
    var hem: V2, hair: V3
    /// The lines of everything that hangs.
    var ends: [[V3]]
    var face: Face
    var held: [Solid]
}

/// Puts one moment of a person together from solids.
/// The body is 0 in the painter's order and the head 50. Everything else finds its place between them.
struct PersonDrawing {
    /// Every kind of part that comes once for each garment, flower or strand has a hundred ids of its own, so no number of them can make two parts meet.
    /// What's worn comes first, then the person, then what they hold.
    private enum Part {
        static let body = 0, inside = 100, trim = 200, trimInside = 300, sleeve = 400, upperArm = 450
        static let leg = 500, shaft = 502, shoe = 504, slipperEar = 506, mitten = 510, string = 512, hat = 600, bloom = 700, strand = 800
        static let torso = 900, fist = 902, bareArm = 904, bareLeg = 908, bareFoot = 910, head = 920, ear = 921, earring = 923, hairBack = 925, hair = 926, cloud = 927, knot = 930
        static let prop = 1000
    }
    private static let top: Float = 50
    static func isCloth(_ id: Int) -> Bool { id < Part.torso }
    static func isTrim(_ id: Int) -> Bool { id >= Part.trim && id < Part.sleeve }
    static func isShaft(_ id: Int) -> Bool { id == Part.shaft || id == Part.shaft + 1 }
    static func isLeg(_ id: Int) -> Bool { id == Part.leg || id == Part.leg + 1 }
    /// The back of a garment that's shown without anybody in it. It comes after everything a person can have.
    static func back(_ id: Int) -> Int { id + 2 * Part.prop }
    private static let fist = Profile([V2(0, 5.2), V2(4.4, 3), V2(5.3, -0.4), V2(4, -3.8), V2(0, -5.1)], rows: 7, depth: 0.95)
    static let mitten = Profile([V2(0, 6.2), V2(5, 3.6), V2(6.3, -0.8), V2(4.7, -4.8), V2(0, -6)], rows: 7, depth: 0.95)
    static let shoe = Profile([V2(0, 5.2), V2(5.6, 3.6), V2(8.1, -0.6), V2(6, -4.1), V2(0, -5.2)], rows: 7, depth: 1.28)
    private static let lobe = Profile([V2(0, 6), V2(4, 3.6), V2(5, 0), V2(4, -3.6), V2(0, -6)], rows: 6, depth: 0.9)
    private static let ball = Profile([V2(0, 0.92), V2(0.72, 0.64), V2(1, 0), V2(0.72, -0.64), V2(0, -0.92)], rows: 9)
    private static let petals = Profile([V2(0, 0.92), V2(0.72, 0.64), V2(1, 0), V2(0.72, -0.64), V2(0, -0.92)], rows: 5)

    private let figure: PersonFigure, paper: PersonFigure.Papers, pose: PersonPose, bones: PersonFigure.Skeleton, moment: PersonMoment, view: simd_float3x3
    private let big: Float, mass: [Ring], skull: [Ring], face: Volume, mane: Volume
    private var trunk: [Volume] = []
    private(set) var solids: [Solid] = []

    init(_ figure: PersonFigure, _ pose: PersonPose, _ bones: PersonFigure.Skeleton, _ moment: PersonMoment, view: simd_float3x3) {
        func seen(_ rings: [Ring]) -> Volume { Volume(rings.map { Ring(view * $0.at, side: view * $0.side, front: view * $0.front) }) }
        (self.figure, paper, self.pose, self.bones, self.moment, self.view) = (figure, figure.papers, pose, bones, moment, view)
        big = figure.stature.head
        mass = Self.crown(figure.hair.mass, figure, pose, bones, lag: moment.hair, loose: 1)
        skull = PersonFigure.skull.rings(bones.head, scale: big)
        face = seen(skull)
        mane = seen(mass)
        clothes(seen)
        legs()
        arms()
        head()
        hair()
        cloud()
        hats()
        flowers()
        strands()
        for var s in moment.held {
            let at = s.rings[s.rings.count / 2].at
            s.id += Part.prop
            s.order += isNear(at) ? max(place(at, 3), figure.front + 7) : place(at, 3)
            solids.append(s)
        }
    }

    private mutating func add(_ solid: Solid, shade: Float, pen: Float = 1.9) {
        var s = solid
        if shade > 0 { s.shade = .init(paper.shade, depth: shade) }
        // Small people are drawn with the same pen as big ones.
        if pen > 0 { s.ink = .init(paper.ink, width: pen / figure.stature.size, seed: s.id) }
        solids.append(s)
    }

    /// Where something of this size at this point comes in the painter's order.
    private func place(_ at: V3, _ size: Float) -> Float {
        let c = view * at, body = trunk.compactMap { $0.front(c.xy) }.max() ?? (view * bones.chest(0, 45, 0)).z, d = c.z + size - body
        guard let front = face.front(c.xy) ?? mane.front(c.xy), c.z + size > front + 2 else { return min(40, max(-40, d + (d > 0 ? figure.front : 0))) }
        return Self.top + 12 + min(20, c.z + size - front)
    }

    /// On our side of the body. Hands and what they hold are always outside the clothes, so there they're in front, however far a skirt spreads on a lap.
    private func isNear(_ at: V3) -> Bool {
        let p = bones.chest.local(at)
        return (view * (bones.chest.axes * simd_normalize(V3(p.x, 0, p.z)))).z > 0.3
    }

    // MARK: Body

    /// One barrel for every garment, from the shoulders down to the hem. It bends between hips and chest, and what's below the hips swings.
    private func barrel(_ profile: Profile, sway: Float) -> [Ring] {
        let hips = bones.hips, chest = bones.chest
        return profile.rows.map { r in
            let up = ramp(r.y, 24, 52), low = max(0, 26 - r.y) / 16, lap = low * pose.sit, at = V3(0, r.y, 0)
            let drop = V3(moment.hem.x * low * sway, lap * 4, moment.hem.y * low * sway + lap * 9)
            let x = simd_normalize(mix(hips.axes.columns.0, chest.axes.columns.0, up)), z = simd_normalize(mix(hips.axes.columns.2, chest.axes.columns.2, up))
            return Ring(mix(hips(at + drop), chest(at), up), side: x * (r.wide + lap * 2), front: z * (r.deep + lap * 7 * sway))
        }
    }

    private mutating func clothes(_ seen: ([Ring]) -> Volume) {
        if let shoulders = figure.shoulders {
            let rings = barrel(shoulders, sway: 0)
            var s = Solid(Part.torso, .tube, rings, order: -1, fill: paper.skin)
            s.ends = .zero
            add(s, shade: 5)
            trunk.append(seen(rings))
        }
        for (layer, d) in figure.dressed.enumerated() {
            if let body = d.body { trunk.append(seen(round(Part.body + layer, body, d.order, open: body.cut.hugs || !body.cut.hem || body.cut.base == .sheer || body.cut.widths[0].y < 62, lining: d.lining))) }
            for (i, trim) in d.trims.enumerated() { _ = round(Part.trim + layer * 10 + i, trim, d.order + (trim.cut.under ? -0.4 : 0.2 + Float(i) * 0.1), open: true, lining: d.lining) }
        }
    }

    private mutating func round(_ id: Int, _ part: PersonFigure.Wrap, _ order: Float, open: Bool, lining: Int) -> [Ring] {
        let rings = barrel(part.profile, sway: part.cut.sway)
        var s = Solid(id, .tube, rings, order: order, fill: part.paper.plain)
        (s.ends, s.wrap, s.open) = (.zero, part.paper.wrap, open || !part.edge.isEmpty)
        if !part.cut.hem { s.grows = .last }
        if !part.edge.isEmpty {
            s.cut = Cut(part.edge, half: .near)
            if part.cut.base != .sheer {
                var far = Solid(id < Part.trim ? Part.inside + id - Part.body : Part.trimInside + id - Part.trim, .tube, rings, order: -42, fill: lining)
                (far.ends, far.cut) = (.zero, Cut(part.edge, half: .far))
                add(far, shade: 0, pen: part.cut.pen)
            }
        }
        add(s, shade: part.cut.shade, pen: part.cut.pen)
        return rings
    }

    /// The part of a limb that's covered, from its root down to `reach`.
    private static func covered(_ a: V3, _ b: V3, _ c: V3, _ reach: Float) -> [V3] {
        let upper = simd_distance(a, b), all = upper + simd_distance(b, c), long = reach * all
        if reach >= 1 { return [a, b, c] }
        return long > upper * 1.2 ? [a, b, mix(b, c, (long - upper) / (all - upper))] : [a, mix(a, b, min(1, long / upper) / 2), mix(a, b, min(1, long / upper))]
    }

    private static func tube(_ id: Int, _ line: [V3], _ t: Garment.Tube, _ paper: PersonFigure.Paper, side: V3, order: Float) -> Solid {
        let sizes = [t.wide.x, t.middle ?? (t.wide.x + t.wide.y) / 2, t.wide.y].map { V2($0, $0) }
        var rings = [Ring].along(line, sizes, cuts: t.waves > 0 ? t.waves * 2 : 3, side: side)
        for k in rings.indices where t.waves > 0 {
            let swell = 0.9 + 0.16 * abs(sin(Float(k) / Float(rings.count - 1) * .pi * Float(t.waves)))
            rings[k].side *= swell
            rings[k].front *= swell
        }
        var s = Solid(id, .tube, rings, order: order, fill: paper.plain)
        s.wrap = paper.wrap
        return s
    }

    /// Legs and shoes, always under the hem.
    private mutating func legs() {
        let legs = figure.dressed.last { $0.garment.leg != nil }, feet = figure.dressed.last { $0.garment.shoe != nil }, root = bones.root, cloth = legs?.garment.leg
        // Wide legs fall over the shoes.
        let wide = (cloth?.wide.y ?? 0) > 8.5 && (cloth?.reach ?? 0) > 0.9
        for (i, s) in [(0, -1), (1, 1)] as [(Int, Float)] {
            let hip = figure.hip(i, bones), ankle = PersonFigure.ankle(moment.feet[i], root), bone = PersonFigure.leg
            let knee = reach(from: hip, to: ankle, bone, bone, hint: root.axes * V3(s * 0.25, 0, 1), stretch: PersonFigure.stretch.leg)
            let order = -20 + (view * ((hip + ankle) / 2 - root(0, 10, 0))).z * 0.5, aside = -root.axes.columns.0
            if (cloth?.reach ?? 0) < 1 {
                add(Solid(Part.bareLeg + i, .tube, .along([hip, knee.middle, knee.end], [6.2, 5.9, 5.6].map { V2($0, $0) }, cuts: 3, side: aside), order: order - 0.7, fill: paper.skin), shade: 3.4, pen: 1.75)
            }
            if let legs, let cloth {
                var line = Self.covered(hip, knee.middle, knee.end, cloth.reach)
                let swing = V3(moment.hem.x, 0, moment.hem.y) * cloth.sway
                line[1] += swing * 0.4
                line[2] += swing
                var leg = Self.tube(Part.leg + i, line, cloth, legs.leg, side: aside, order: order)
                if cloth.reach < 1 || wide { leg.ends = V2(1, 0) }
                add(leg, shade: 3.4, pen: 1.75)
            }
            let sole = Frame(moment.feet[i] + root.axes * V3(s, 3.2, 2.4), axes: root.axes).turned(s * 14, nod: moment.toes[i])
            guard let feet else {
                add(Solid(Part.bareFoot + i, .egg, Self.shoe.rings(sole, scale: 0.84), order: order - 1.4, fill: paper.skin), shade: 1.4, pen: 1.75)
                continue
            }
            var shoe = Solid(Part.shoe + i, .egg, Self.shoe.rings(sole), order: order + (wide ? -1.4 : 1), fill: feet.shoe.plain)
            shoe.wrap = feet.shoe.wrap
            add(shoe, shade: 1.4, pen: 1.75)
            for (k, side) in [(0, -1), (1, 1)] as [(Int, Float)] where feet.garment.ears > 0 {
                let ear = sole.moved(V3(side * 3.6, 4.2, 2)).turned(nod: -16, tilt: side * 16), tall = feet.garment.ears
                let rings = [(0, 1), (1.5, 0.75), (2, 0.4), (1.5, 0)].map { (wide: Float, up: Float) in Ring(ear(0, up * tall, 0), side: ear.axes.columns.0 * max(0.1, wide), front: ear.axes.columns.2 * max(0.1, wide * 0.7)) }
                add(Solid(Part.slipperEar + i * 2 + k, .egg, rings, order: shoe.order + 0.8, fill: feet.shoe.plain), shade: 0.6, pen: 1.4)
            }
            guard let shaft = feet.garment.shaft else { continue }
            // From the ankle up, drawn from the top down.
            var boot = Self.tube(Part.shaft + i, Array(Self.covered(knee.end - root.axes * V3(0, 1.5, 0), knee.middle, hip, shaft.reach * 0.5).reversed()), shaft, feet.shaft, side: aside, order: order + (wide ? -0.7 : 1.7))
            (boot.ends, boot.grows, boot.open) = (V2(0, 0.6), .last, feet.shaft.wrap != nil)
            add(boot, shade: 2.6, pen: 1.75)
        }
    }

    /// The hand, and then the sleeve over the wrist.
    private mutating func arms() {
        let chest = bones.chest, sleeves = figure.dressed.filter { $0.arm != nil }, mitten = figure.dressed.last { $0.garment.hand != nil }, cape = figure.dressed.last { $0.garment.drapes != nil }
        for (i, s) in [(0, -1), (1, 1)] as [(Int, Float)] {
            let shoulder = figure.shoulder(i, pose, bones), tuck = i == 0 ? pose.tuckLeft : pose.tuckRight, hand = chest.local(moment.hands[i]), bone = PersonFigure.arm
            // Elbows point back, and to the side when the hands are busy in front.
            let busy = ramp(hand.z, 8, 18) * (1 - tuck * 0.5), elbow = mix(V3(s * 0.6, -0.2, -0.75), V3(s, -0.5, 0), busy) + V3(-s * 0.3, -0.6, 0) * tuck
            let arm = reach(from: shoulder, to: moment.hands[i], bone.upper, bone.lower, hint: chest.axes * simd_normalize(elbow), stretch: PersonFigure.stretch.arm)
            // A raised arm is in front of the head as soon as any part of it is, or hair would be caught in it.
            let size = 4 + 4 * ramp(arm.end.y - shoulder.y, -8, 8)
            let points = [mix(shoulder, arm.middle, 0.6), arm.middle, mix(arm.middle, arm.end, 0.35), mix(arm.middle, arm.end, 0.7), arm.end]
            let nearest = points.map { max(place($0, size), place($0 + V3(0, 5, 0), size)) }.max()!, side = chest.axes.columns.2 * s
            var order = nearest > Self.top ? nearest : max(place((arm.middle + arm.end) / 2, 4), place(arm.end, 4)), hidden = false
            if pose.sit > 0.3 || !moment.held.isEmpty, isNear(moment.hands[i]) { order = max(order, figure.front + 2) }
            let wrist = mix(arm.end, arm.middle, 0.38)

            func draw(_ sleeve: Int, _ bare: Int, _ order: Float, end: V3, _ line: (Float) -> [V3]) {
                if !sleeves.contains(where: { $0.arm!.reach > 0.95 }) {
                    var skin = Solid(bare + i, .tube, .along(line(1), [4.7, 4.5, 4].map { V2($0, $0) }, cuts: 3, side: side), order: order - 0.8, fill: paper.skin)
                    skin.rings.append(Ring(end, side: skin.rings.last!.side, front: skin.rings.last!.front))
                    (skin.ends, skin.grows) = (V2(1, 0.3), .last)
                    add(skin, shade: 2.8, pen: 1.75)
                }
                for (layer, d) in sleeves.enumerated() where line(d.arm!.reach).count > 1 {
                    var tube = Self.tube(sleeve + i * 20 + layer, line(d.arm!.reach), d.arm!, d.sleeve, side: side, order: order + Float(layer) * 0.8)
                    tube.ends = V2(1, d.arm!.reach < 1 ? 0 : 0.45)
                    add(tube, shade: 3.2, pen: 1.75)
                }
            }
            if let cape, let low = cape.garment.drapes {
                // Under a cape an arm that only hangs isn't seen. A hand that does something comes out of the slit.
                let under = cape.order - 2.2
                hidden = hand.y < low + 5 && abs(hand.x) > 21
                if hidden { order = under } else {
                    draw(Part.upperArm, Part.bareArm + 2, under, end: arm.middle) { Self.covered(shoulder, arm.middle, arm.end, min($0, 0.52)) }
                    draw(Part.sleeve, Part.bareArm, order, end: mix(arm.end, arm.middle, 0.1)) { $0 < 0.6 ? [] : [arm.middle, mix(arm.middle, wrist, 0.5), wrist] }
                }
            }
            if cape == nil || hidden { draw(Part.sleeve, Part.bareArm, order, end: mix(arm.end, arm.middle, 0.1)) { Self.covered(shoulder, arm.middle, wrist, $0) } }
            // Pointing at us, the hand comes before the sleeve.
            let towardsUs = !hidden && (view * simd_normalize(arm.end - arm.middle)).z > 0.55, palm = Frame(arm.end, axes: chest.axes), above = towardsUs ? max(order, place(arm.end, 5) - 1) + 2 : order - 1.6
            guard let mitten else {
                add(Solid(Part.fist + i, .egg, Self.fist.rings(palm), order: above, fill: paper.skin), shade: 1.2, pen: 1.65)
                continue
            }
            var fist = Solid(Part.mitten + i, .egg, Self.mitten.rings(palm), order: above, fill: mitten.hand.plain)
            fist.wrap = mitten.hand.wrap
            fist.tufts = [Tuft(chest.axes * simd_normalize(V3(-s * 0.8, 0.35, 0.3)), height: 3.4, spread: 24, along: chest.axes.columns.2, stretch: 2)]
            add(fist, shade: 1.4, pen: 1.65)
            // They hang on the string that goes round the neck. It runs in front of the arm, so under the sleeve it was never seen from the front.
            let neck = chest(figure.outside(V3(s * 10.5, 63, 9), by: 1)), low = mix(neck, wrist, 0.5) - V3(0, 5, 0)
            thread(Part.string + i, [neck, chest(figure.outside(chest.local(low), by: 1)), wrist], order + Float(sleeves.count) * 0.8 - 0.4)
        }
    }

    // MARK: Head

    private mutating func head() {
        let shape = PersonFigure.skull, mask = moment.face, look = pose.look, head = bones.head
        // Seen from the side, a true face would be squeezed against the edge. It slides a little towards us instead.
        let looks = view * head.axes.columns.2, away = looks.x / max(0.001, simd_length(V2(looks.x, looks.z))), slide = V2(-away * abs(away) * Float(13).radians, 0)
        func feature(_ cutout: Int, _ x: Float, _ y: Float, _ w: Float, _ h: Float) -> Patch {
            var p = shape.patch(cutout, x, y, w, h)
            p.phi += slide.x
            return p
        }
        var s = Solid(Part.head, .egg, skull, order: Self.top, fill: paper.skin)
        let round = [.open, .wide, .aside].contains(mask.eyes), shut = mask.lids < 0.3
        for side in [-1, 1] as [Float] {
            var eye = feature(paper.eyes + (round && shut ? Face.Eyes.shut : mask.eyes).rawValue, side * 11.5 + look.x, -5 + look.y - (shut ? 1 : 0), 5.5, round && !shut ? 5 * mask.lids : 5)
            // The slanted eyes of an oops look at each other.
            if mask.eyes == .oops, side < 0 { eye.wide *= -1 }
            let brow: Float = (mask.eyes == .wide ? 5 : mask.eyes == .aside && side > 0 ? 4.5 : 2) - (shut ? 0.6 : 0)
            s.patches += [feature(paper.cheek, side * 18, -13, 6, 3.5), eye, feature(paper.brow, side * 11.5, brow, 5, 2)]
            if let freckles = paper.freckles { s.patches.append(feature(freckles, side * 15.5, -11, 7, 4)) }
            if let lashes = paper.lashes {
                var l = feature(lashes, side * 16.4 + look.x, -2.8 + look.y - (shut ? 2.6 : 0), 3.5, 3.5)
                if side < 0 { l.wide *= -1 }
                s.patches.append(l)
            }
        }
        if let beard = paper.beard {
            var b = feature(beard, 0, -15, 24, 15)
            b.wide = Float(100).radians
            s.patches.append(b)
        }
        if let spot = paper.spot { s.patches.append(feature(spot, 9.4, -18.4, 2, 2)) }
        if let moustache = paper.moustache { s.patches.append(feature(moustache, 0, -12, 12, 4.5)) }
        s.patches.append(feature(paper.mouths + mask.mouth.rawValue, 0, mask.mouth == .calm ? -15.3 : -15.8, 7, 4.5 * mask.lips))
        if figure.look.glasses { s.strokes = glasses(slide) }
        add(s, shade: 3.7)

        for side in figure.hairdo.ears ? [-1, 1] as [Float] : [] {
            let near = (view * (head.axes * V3(side, 0, -0.1))).z
            var ear = Solid(side < 0 ? Part.ear : Part.ear + 1, .egg, Self.lobe.rings(head.moved(V3(side * 29, -6, -2.5) * big), scale: big), order: Self.top + (near > 0 ? 2 : -2), fill: paper.skin)
            ear.melts = [(Part.head, ramp(near, 0.02, 0.2) * 0.6)]
            add(ear, shade: 0.1, pen: 1.6)
            guard let gold = paper.earring else { continue }
            let drop = Frame(head(V3(side * 30.5, -12.4, -1.5) * big), axes: head.axes)
            add(Solid(side < 0 ? Part.earring : Part.earring + 1, .egg, Self.ball.rings(drop, scale: 2.3 * big), order: ear.order + 0.5, fill: gold), shade: 0.5, pen: 1.2)
        }
    }

    private func glasses(_ slide: V2) -> [Stroke] {
        let shape = PersonFigure.skull
        func at(_ x: Float, _ y: Float) -> V2 { shape.spot(x, y) + slide }
        let sides = [-1, 1].flatMap { (s: Float) -> [Stroke] in
            let lens = (0...28).map { k -> V2 in let a = Float(k) / 28 * 2 * .pi; return at(s * 11.5 + 8.6 * sin(a), -5 + 7.8 * cos(a)) }
            let temple = [at(s * 20, -3.6), V2(s * Float(70).radians, shape.row(-3)), V2(s * Float(96).radians, shape.row(-3.5))]
            return [Stroke(paper.rim, width: 1.6, lens, lift: 0.8), Stroke(paper.rim, width: 1.5, temple, lift: 1)]
        }
        return sides + [Stroke(paper.rim, width: 1.5, [at(-3, -4), at(0, -3.4), at(3, -4)], lift: 1.2)]
    }

    /// Hair swings after the head, its tips most. What's below the chin hangs straight down, however the head is held.
    private static func crown(_ shape: Profile, _ figure: PersonFigure, _ pose: PersonPose, _ bones: PersonFigure.Skeleton, lag: V3, loose: Float, tilt: V2 = .zero) -> [Ring] {
        let big = figure.stature.head, f = Frame(bones.head.at + lag * 0.25 * loose, axes: bones.head.axes).turned(nod: tilt.x, tilt: tilt.y), chin = f(0, -14 * big, 0)
        let plumb = PersonFigure.upright(bones.head), long = figure.hairdo.fall != nil && pose.lie < 0.5 && loose == 1
        return shape.rows.enumerated().map { i, r in
            let low = Float(i) / Float(shape.rows.count - 1), hang = long ? ramp(r.y, -14, -34) : 0
            var at = f(0, r.y * big, r.ahead * big), x = f.axes.columns.0, z = f.axes.columns.2
            if hang > 0 {
                at = mix(at, chin + V3(0, (r.y + 14) * big, 0) + plumb.columns.2 * (r.ahead * big), hang)
                x = simd_normalize(mix(x, plumb.columns.0, hang))
                z = simd_normalize(mix(z, plumb.columns.2, hang))
            }
            return Ring(at + lag * (low * low * loose), side: x * (r.wide * big), front: z * (r.deep * big))
        }
    }

    /// The far half behind everything, the near half over the head.
    private mutating func hair() {
        let head = bones.head, hairdo = figure.hairdo
        let locks = hairdo.locks.map { l -> Tuft in
            let a = l.round.radians, b = l.up.radians
            return Tuft(head.axes * V3(sin(a) * cos(b), sin(b), cos(a) * cos(b)), height: l.height * big, spread: l.spread, along: head.axes * V3(cos(a), 0, -sin(a)), stretch: l.long, isRound: l.isRolled)
        }
        var far = Solid(Part.hairBack, .egg, mass, order: -45, fill: paper.hairBack), near = Solid(Part.hair, .egg, mass, order: Self.top + 5, fill: paper.hair)
        far.cut = Cut(figure.hair.border, half: .far, hug: 0.9)
        near.cut = Cut(figure.hair.border, half: .near, hug: 0.9)
        (far.tufts, near.tufts) = (locks, locks)
        near.strokes = figure.combed.map { Stroke(paper.hairLine, width: 1, $0, lift: 0.1) }
        add(far, shade: 0)
        add(near, shade: 4.4)
        for (i, knot) in hairdo.knots.enumerated() {
            let at = head(knot.at * big) + moment.hair * 0.5, size = knot.size * big
            add(Solid(Part.knot + i, .egg, Self.ball.rings(Frame(at, axes: head.axes), scale: size), order: Self.top + ((view * (at - head.at)).z > 8 ? 6 : -3), fill: paper.hair), shade: size * 0.3)
        }
    }

    /// A big ball of curls, held by a band.
    private mutating func cloud() {
        guard let (at, wide) = figure.hairdo.cloud else { return }
        let head = bones.head, middle = head(at * big) + moment.hair * 0.8, size = wide * big, near = (view * (middle - head.at)).z > 8, order = Self.top + (near ? 7 : -3)
        var puff = Solid(Part.cloud, .egg, Self.ball.rings(Frame(middle, axes: head.axes), scale: size), order: order, fill: paper.hair)
        puff.tufts = [-62, -18, 18, 62].flatMap { (up: Float) in
            stride(from: up.magnitude < 40 ? Float(0) : 30, to: 360, by: up.magnitude < 40 ? 45 : 60).map { round in
                let a = (round + up * 0.6).radians, b = up.radians
                return Tuft(head.axes * V3(sin(a) * cos(b), sin(b), cos(a) * cos(b)), height: size * 0.13, spread: 24, isRound: true)
            }
        }
        puff.strokes = stride(from: Float(-180), to: 180, by: 40).flatMap { a in
            [0.3, 0.55].map { (row: Float) in
                let m = V2((a + row * 60).radians, row)
                return Stroke(paper.hairLine, width: 1.1, [m + V2(-0.2, 0.03), m + V2(-0.05, -0.05), m + V2(0.14, 0.01), m + V2(0.02, 0.06)])
            }
        }
        // The band round its foot. A ball of its own showed its whole top, like a plate.
        let foot = stride(from: Float(-180), through: 180, by: 15).map { V2($0.radians, 0.72) }
        puff.strokes += [Stroke(paper.ink, width: 4.6, foot, lift: 0.6), Stroke(figure.ribbon, width: 3.2, foot, lift: 0.7)]
        add(puff, shade: size * 0.26)
    }

    /// Hats and hoods, over the hair.
    private mutating func hats() {
        for (layer, d) in figure.dressed.enumerated() {
            guard let cap = d.cap, let shell = d.garment.shell else { continue }
            let rings = Self.crown(cap.mass, figure, pose, bones, lag: moment.hair, loose: 0.4, tilt: shell.tilt), id = Part.hat + layer * 4, order = Self.top + 9
            var far = Solid(id, .egg, rings, order: -46, fill: d.lining), near = Solid(id + 1, .egg, rings, order: order, fill: d.hat.plain)
            far.cut = Cut(cap.border, half: .far, hug: 0.92)
            near.cut = Cut(cap.border, half: .near, hug: 0.92)
            near.wrap = d.hat.wrap
            add(far, shade: 0)
            add(near, shade: 4.4)
            if let brim = d.brim {
                var flat = Solid(id + 2, .egg, Self.crown(brim.profile, figure, pose, bones, lag: moment.hair, loose: 0.4, tilt: shell.tilt), order: order - 0.7, fill: brim.paper.plain)
                flat.wrap = brim.paper.wrap
                add(flat, shade: 3)
            }
            guard let bobble = shell.bobble else { continue }
            let at = Frame(bones.head.turned(nod: shell.tilt.x, tilt: shell.tilt.y)(V3(0, bobble.x, -shell.back) * big) + moment.hair * 0.5, axes: bones.head.axes)
            add(Solid(id + 3, .egg, Self.ball.rings(at, scale: bobble.y * big), order: order + 1, fill: d.hat.plain), shade: bobble.y * 0.3)
        }
    }

    /// Flowers on the hair, and a braid round it.
    private mutating func flowers() {
        let head = bones.head
        for (i, b) in figure.blooms.enumerated() {
            let f = Frame(head(b.at * big) + moment.hair * 0.25, axes: head.axes).turned(b.round, tilt: b.kind == .braid ? 28 : 0), out = (view * f.axes.columns.2).z, size = b.size * big
            // Behind the head.
            guard out > -0.6 else { continue }
            let tall: Float = b.kind == .braid ? 0.74 : 1, deep: Float = b.kind == .braid ? 0.66 : 0.5
            let flat = Self.petals.rings(f).map { Ring(f.at + ($0.at - f.at) * (size * tall), side: $0.side * size, front: $0.front * (size * deep)) }
            let order: Float = switch b.kind { case .flower: 7.6 + out * 2; case .leaf: 6.7 + out * 2; case .braid: 5.7 }
            var s = Solid(Part.bloom + i, .egg, flat, order: out > -0.2 ? Self.top + order : -47, fill: b.plain)
            s.tufts = (0..<b.petals).map { k in
                let a = Float(k) / Float(b.petals) * 2 * .pi, isLeaf = b.kind == .leaf
                return Tuft(f.axes * V3(sin(a), cos(a), 0), height: size * (isLeaf ? 0.9 : 0.3), spread: (isLeaf ? 110 : 175) / Float(b.petals), along: f.axes.columns.2, stretch: 1.6, isRound: !isLeaf)
            }
            if let drawing = b.drawing { s.patches = [b.kind == .braid ? Patch(drawing, phi: 0, row: 0.5, wide: .pi / 2, tall: 0.5, under: true) : Patch(drawing, phi: 0, row: 0.5, wide: 0.76, tall: 0.27, under: true)] }
            add(s, shade: b.kind == .leaf ? 0 : size * 0.25, pen: 1.5)
        }
    }

    // MARK: Whatever hangs and swings

    /// Ribbons on the back of a hat are further away than its inside, and on our side of the head they lie over what they're tied to.
    /// Scarves hang under the arms and what they hold.
    private func layer(_ soft: PersonFigure.Soft, _ order: Float, root: V3) -> Float {
        if soft.isRibbon { return order < 0 ? -48 : (view * (root - bones.head.at)).z > 0 ? max(order, Self.top + 9.5) : order }
        return soft.onHead ? order : min(order, figure.front + 0.5)
    }

    private mutating func thread(_ id: Int, _ path: [V3], _ order: Float) {
        var s = Solid(id, .line, .along(path, path.map { _ in V2(1, 1) }, cuts: 6, side: bones.chest.axes.columns.0), order: order, fill: paper.skin)
        s.ink = .init(paper.rim, width: 1.2 / figure.stature.size, seed: id)
        solids.append(s)
    }

    private mutating func strands() {
        for (i, line) in moment.ends.enumerated() {
            let soft = figure.soft[i], strand = soft.strand, scale = soft.onHead ? big : 1, axes = (soft.onHead ? bones.head : bones.chest).axes, mid = line.count / 2, id = Part.strand + i * 2
            let order = layer(soft, place(line[mid], strand.wide[mid] * strand.depth), root: line[0])
            if strand.wide[mid] < 1 {
                thread(id, line, order)
                continue
            }
            let turn = (strand.turn ?? (strand.path[0].z < 0 ? 180 : 0)).radians, out = axes * V3(sin(turn), 0, cos(turn)), way = simd_normalize(line[line.count - 1] - line[0])
            let across = simd_cross(out, -way)
            var rings = [Ring].along(line, strand.wide.map { V2($0, $0 * strand.depth) * scale }, cuts: strand.waves > 0 ? 4 : 2, side: simd_length(across) > 0.1 ? simd_normalize(across) : axes.columns.0)
            for k in rings.indices where strand.waves > 0 {
                let swell = 0.8 + 0.24 * abs(sin(Float(k) / Float(rings.count - 1) * .pi * Float(strand.waves)))
                rings[k].side *= swell
                rings[k].front *= swell
            }
            var s = Solid(id, .tube, rings, order: order, fill: soft.paper.plain)
            s.wrap = soft.paper.wrap
            s.ends = V2(0.6, strand.depth < 0.6 ? 0 : 0.8)
            s.strokes = (0..<strand.waves).map { k in
                let t = (Float(k) + 0.9) / Float(strand.waves)
                return Stroke(paper.hairLine, width: 1, [V2(-1.3, t - 0.06), V2(0, min(1, t + 0.06)), V2(1.3, t - 0.06)], lift: 0.1)
            }
            add(s, shade: 2.6, pen: 1.7)
            guard let tie = strand.tie else { continue }
            let knot = Frame(tie == .start ? line[0] : line[line.count - 1], axes: axes)
            add(Solid(id + 1, .egg, Self.ball.rings(knot, scale: (strand.knot ?? (tie == .start ? 5 : 3.8)) * scale), order: s.order + 1, fill: soft.tie), shade: 1, pen: 1.5)
        }
    }
}
