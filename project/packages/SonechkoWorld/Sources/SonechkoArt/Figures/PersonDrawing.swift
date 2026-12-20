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
    private enum Part {
        static let body = 0, trim = 10, leg = 20, shoe = 24, sleeve = 30, fist = 40, head = 50, ear = 51, earring = 53, hairBack = 55, hair = 56, knot = 60, strand = 80, hat = 100
    }
    private static let top: Float = 50
    static func isCloth(_ id: Int) -> Bool { id < Part.fist || id >= Part.strand }
    static func isLeg(_ id: Int) -> Bool { id == Part.leg || id == Part.leg + 1 }
    private static let fist = Profile([V2(0, 5.2), V2(4.4, 3), V2(5.3, -0.4), V2(4, -3.8), V2(0, -5.1)], rows: 7, depth: 0.95)
    private static let shoe = Profile([V2(0, 5.2), V2(5.6, 3.6), V2(8.1, -0.6), V2(6, -4.1), V2(0, -5.2)], rows: 7, depth: 1.28)
    private static let lobe = Profile([V2(0, 6), V2(4, 3.6), V2(5, 0), V2(4, -3.6), V2(0, -6)], rows: 6, depth: 0.9)
    private static let ball = Profile([V2(0, 0.92), V2(0.72, 0.64), V2(1, 0), V2(0.72, -0.64), V2(0, -0.92)], rows: 9)

    private let figure: PersonFigure, paper: PersonFigure.Papers, pose: PersonPose, bones: PersonFigure.Skeleton, moment: PersonMoment, view: simd_float3x3
    private let big: Float, mass: [Ring], skull: [Ring], face: Volume, mane: Volume
    private var trunk: [Volume] = []
    private(set) var solids: [Solid] = []

    init(_ figure: PersonFigure, _ pose: PersonPose, _ bones: PersonFigure.Skeleton, _ moment: PersonMoment, view: simd_float3x3) {
        func seen(_ rings: [Ring]) -> Volume { Volume(rings.map { Ring(view * $0.at, side: view * $0.side, front: view * $0.front) }) }
        (self.figure, paper, self.pose, self.bones, self.moment, self.view) = (figure, figure.papers, pose, bones, moment, view)
        big = figure.stature.head
        mass = Self.crown(figure.hair, figure, pose, bones, lag: moment.hair, loose: 1)
        skull = PersonFigure.skull.rings(bones.head, scale: big)
        face = seen(skull)
        mane = seen(mass)
        clothes(seen)
        legs()
        arms()
        head()
        hair()
        hats()
        strands()
        for var s in moment.held {
            s.order += place(s.rings[s.rings.count / 2].at, 3)
            solids.append(s)
        }
    }

    private mutating func add(_ solid: Solid, shade: Float, pen: Float = 1.9) {
        var s = solid
        s.shade = .init(paper.shade, depth: shade)
        // Small people are drawn with the same pen as big ones.
        s.ink = .init(paper.ink, width: pen / figure.stature.size, seed: s.id)
        solids.append(s)
    }

    /// Where something of this size at this point comes in the painter's order.
    private func place(_ at: V3, _ size: Float) -> Float {
        let c = view * at, body = trunk.compactMap { $0.front(c.xy) }.max() ?? (view * bones.chest(0, 45, 0)).z, d = c.z + size - body
        guard let front = face.front(c.xy) ?? mane.front(c.xy), c.z + size > front + 2 else { return min(40, max(-40, d + (d > 0 ? 4 : 0))) }
        return Self.top + 12 + min(20, c.z + size - front)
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
        func round(_ id: Int, _ rings: [Ring], _ order: Float, _ plain: Int, _ cloth: Int) -> Solid {
            var s = Solid(id, .tube, rings, order: order, fill: plain)
            s.ends = .zero
            s.wrap = cloth
            return s
        }
        for (layer, d) in figure.dressed.enumerated() {
            if let body = d.garment.body, let profile = d.profile {
                let rings = barrel(profile, sway: body.sway)
                add(round(Part.body + layer, rings, Float(layer), d.plain, d.cloth), shade: body.shade, pen: body.pen)
                trunk.append(seen(rings))
            }
            for (i, (trim, part)) in zip(d.trims, d.garment.trims).enumerated() {
                add(round(Part.trim + layer * 3 + i, barrel(trim.profile, sway: part.sway), Float(layer) + 0.7, trim.cloth, trim.cloth), shade: part.shade, pen: part.pen)
            }
        }
    }

    /// Legs and shoes, always under the hem.
    private mutating func legs() {
        let legs = figure.dressed.last { $0.garment.leg != nil }, shoes = figure.dressed.last { $0.garment.shoe != nil }, root = bones.root, wide = legs?.garment.leg?.wide ?? V2(6.2, 5.6)
        for (i, s) in [(0, -1), (1, 1)] as [(Int, Float)] {
            let hip = bones.hips(V3(s * 9, 26, 0)), ankle = moment.feet[i] + root.axes * V3(0, 6, -1)
            let knee = reach(from: hip, to: ankle, 10.5, 10.5, hint: root.axes * V3(s * 0.25, 0, 1), stretch: 1.5)
            let order = -20 + (view * ((hip + ankle) / 2 - root(0, 10, 0))).z * 0.5, sizes = [wide.x, (wide.x + wide.y) / 2, wide.y].map { V2($0, $0) }
            var leg = Solid(Part.leg + i, .tube, .along([hip, knee.middle, knee.end], sizes, cuts: 3, side: root.axes.columns.0), order: order, fill: legs?.leg ?? paper.skin)
            leg.wrap = legs?.legWrap
            add(leg, shade: 3.4, pen: 1.75)
            guard let shoes else { continue }
            let sole = Frame(moment.feet[i] + root.axes * V3(s, 3.2, 2.4), axes: root.axes).turned(s * 14, nod: moment.toes[i])
            add(Solid(Part.shoe + i, .egg, Self.shoe.rings(sole), order: order + 1, fill: shoes.shoe), shade: 1.4, pen: 1.75)
        }
    }

    /// The hand, and then the sleeve over the wrist.
    private mutating func arms() {
        let chest = bones.chest
        for (i, s) in [(0, -1), (1, 1)] as [(Int, Float)] {
            let shoulder = chest(V3(s * 16.5, 55 + pose.shrug, 0)), tuck = i == 0 ? pose.tuckLeft : pose.tuckRight
            // Elbows point back, and to the side when the hands are busy in front.
            let busy = ramp(chest.local(moment.hands[i]).z, 8, 18) * (1 - tuck * 0.5), elbow = mix(V3(s * 0.6, -0.2, -0.75), V3(s, -0.5, 0), busy) + V3(-s * 0.3, -0.6, 0) * tuck
            let arm = reach(from: shoulder, to: moment.hands[i], 12.5, 10.5, hint: chest.axes * simd_normalize(elbow), stretch: 1.75)
            // A raised arm is in front of the head as soon as any part of it is, or hair would be caught in it.
            let size = 4 + 4 * ramp(arm.end.y - shoulder.y, -8, 8)
            let points = [mix(shoulder, arm.middle, 0.6), arm.middle, mix(arm.middle, arm.end, 0.35), mix(arm.middle, arm.end, 0.7), arm.end]
            let nearest = points.map { max(place($0, size), place($0 + V3(0, 5, 0), size)) }.max()!, order = nearest > Self.top ? nearest : place((arm.middle + arm.end) / 2, 4)
            for (layer, d) in figure.dressed.filter({ $0.garment.sleeve != nil }).enumerated() {
                let sleeve = d.garment.sleeve!, wrist = mix(arm.end, arm.middle, 1.2 - 0.82 * sleeve.reach), sizes = [sleeve.wide.x, (sleeve.wide.x + sleeve.wide.y) / 2, sleeve.wide.y].map { V2($0, $0) }
                var tube = Solid(Part.sleeve + i * 4 + layer, .tube, .along([shoulder, arm.middle, wrist], sizes, cuts: 3, side: chest.axes.columns.2), order: order + Float(layer) * 0.8, fill: d.sleeve)
                tube.wrap = d.sleeveWrap
                tube.ends = V2(1, 0.45)
                add(tube, shade: 3.2, pen: 1.75)
            }
            // Pointing at us, the hand comes before the sleeve.
            let towardsUs = (view * simd_normalize(arm.end - arm.middle)).z > 0.55
            add(Solid(Part.fist + i, .egg, Self.fist.rings(Frame(arm.end, axes: chest.axes)), order: towardsUs ? max(order, place(arm.end, 5) - 1) + 2 : order - 0.8, fill: paper.skin), shade: 1.2, pen: 1.65)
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
            let lens = (0...14).map { k -> V2 in let a = Float(k) / 14 * 2 * .pi; return at(s * 11.5 + 8.6 * sin(a), -5 + 7.8 * cos(a)) }
            let temple = [at(s * 20, -3.6), V2(s * Float(70).radians, shape.row(-3)), V2(s * Float(96).radians, shape.row(-3.5))]
            return [Stroke(paper.rim, width: 1.6, lens, lift: 0.8), Stroke(paper.rim, width: 1.5, temple, lift: 1)]
        }
        return sides + [Stroke(paper.rim, width: 1.5, [at(-3, -4), at(0, -3.4), at(3, -4)], lift: 1.2)]
    }

    /// Hair swings after the head, its tips most. What's below the chin hangs straight down, however the head is held.
    private static func crown(_ cap: PersonFigure.Cap, _ figure: PersonFigure, _ pose: PersonPose, _ bones: PersonFigure.Skeleton, lag: V3, loose: Float) -> [Ring] {
        let big = figure.stature.head, f = Frame(bones.head.at + lag * 0.25 * loose, axes: bones.head.axes), chin = f(0, -14 * big, 0)
        let plumb = PersonFigure.upright(bones.head), long = figure.hairdo.fall != nil && pose.lie < 0.5 && loose == 1
        return cap.mass.rows.enumerated().map { i, r in
            let low = Float(i) / Float(cap.mass.rows.count - 1), hang = long ? ramp(r.y, -14, -34) : 0
            var at = f(0, r.y * big, r.ahead * big), x = f.axes.columns.0, z = f.axes.columns.2
            if hang > 0 {
                at = mix(at, chin + V3(0, (r.y + 14) * big, 0) + plumb.columns.2 * (r.ahead * big), hang)
                x = simd_normalize(mix(x, plumb.columns.0, hang))
                z = simd_normalize(mix(z, plumb.columns.2, hang))
            }
            return Ring(at + lag * (low * low * loose), side: x * (r.wide * big), front: z * (r.deep * big))
        }
    }

    private var covered: Bool { figure.dressed.contains { $0.cap != nil } }

    /// The far half behind everything, the near half over the head.
    private mutating func hair() {
        let head = bones.head, hairdo = figure.hairdo
        let locks = covered ? [] : hairdo.locks.map { l -> Tuft in
            let a = l.round.radians, b = l.up.radians
            return Tuft(head.axes * V3(sin(a) * cos(b), sin(b), cos(a) * cos(b)), height: l.height * big, spread: l.spread, along: head.axes * V3(cos(a), 0, -sin(a)), stretch: l.long)
        }
        var far = Solid(Part.hairBack, .egg, mass, order: -45, fill: paper.hairBack), near = Solid(Part.hair, .egg, mass, order: Self.top + 5, fill: paper.hair)
        far.cut = Cut(figure.hair.border, half: .far, hug: 0.9)
        near.cut = Cut(figure.hair.border, half: .near, hug: 0.9)
        (far.tufts, near.tufts) = (locks, locks)
        near.strokes = figure.combed.map { Stroke(paper.hairLine, width: 1, $0, lift: 0.1) }
        add(far, shade: 0)
        add(near, shade: 4.4)
        for (i, knot) in (covered ? [] : hairdo.knots).enumerated() {
            let at = head(knot.at * big) + moment.hair * 0.5, size = knot.size * big
            add(Solid(Part.knot + i, .egg, Self.ball.rings(Frame(at, axes: head.axes), scale: size), order: Self.top + ((view * (at - head.at)).z > 8 ? 6 : -3), fill: paper.hair), shade: size * 0.3)
        }
    }

    /// Hats and hoods, over the hair.
    private mutating func hats() {
        for (layer, d) in figure.dressed.enumerated() {
            guard let cap = d.cap, let shell = d.garment.shell else { continue }
            let rings = Self.crown(cap, figure, pose, bones, lag: moment.hair, loose: 0.4), id = Part.hat + layer * 3
            var far = Solid(id, .egg, rings, order: -46, fill: d.lining), near = Solid(id + 1, .egg, rings, order: Self.top + 9, fill: d.plain)
            far.cut = Cut(cap.border, half: .far, hug: 0.92)
            near.cut = Cut(cap.border, half: .near, hug: 0.92)
            near.wrap = d.cover
            add(far, shade: 0)
            add(near, shade: 4.4)
            guard let bobble = shell.bobble else { continue }
            let at = Frame(bones.head(V3(0, bobble.x, -shell.back) * big) + moment.hair * 0.5, axes: bones.head.axes)
            add(Solid(id + 2, .egg, Self.ball.rings(at, scale: bobble.y * big), order: Self.top + 10, fill: d.plain), shade: bobble.y * 0.3)
        }
    }

    // MARK: Whatever hangs and swings

    private mutating func strands() {
        for (i, line) in moment.ends.enumerated() {
            let soft = figure.soft[i], strand = soft.strand, scale = soft.onHead ? big : 1, side = (soft.onHead ? bones.head : bones.chest).axes.columns.0
            var rings = [Ring].along(line, strand.wide.map { V2($0, $0 * strand.depth) * scale }, cuts: strand.waves > 0 ? 5 : 2, side: side)
            for k in rings.indices where strand.waves > 0 {
                let swell = 0.8 + 0.24 * abs(sin(Float(k) / Float(rings.count - 1) * .pi * Float(strand.waves)))
                rings[k].side *= swell
                rings[k].front *= swell
            }
            var s = Solid(Part.strand + i * 2, .tube, rings, order: place(line[line.count / 2], strand.wide[line.count / 2]), fill: soft.paper)
            s.ends = V2(0.6, strand.depth < 0.6 ? 0 : 0.8)
            s.strokes = (0..<strand.waves).map { k in
                let t = (Float(k) + 0.9) / Float(strand.waves)
                return Stroke(paper.hairLine, width: 1, [V2(-1.3, t - 0.06), V2(0, min(1, t + 0.06)), V2(1.3, t - 0.06)], lift: 0.1)
            }
            add(s, shade: 2.6, pen: 1.7)
            guard let tie = strand.tie else { continue }
            let knot = Frame(tie == .start ? line[0] : line[line.count - 1], axes: bones.head.axes)
            add(Solid(Part.strand + i * 2 + 1, .egg, Self.ball.rings(knot, scale: (tie == .start ? 5 : 3.8) * scale), order: s.order + 1, fill: soft.tie), shade: 1, pen: 1.5)
        }
    }
}
