import Foundation
import HearthFigure
import HearthPuppet
import simd

/// How a person lives. Standing still means shifting weight, breathing and looking round; sitting down and getting up are real movements;
/// and a new activity grows out of the one before.
public final class PersonLife: Somebody {
    private enum Posture { case stand, sit, lie }
    private struct Hop { var t: Float = 0, long: Float, from: V2, to: V2, low: Float, high: Float, arc: Float }

    public let figure: PersonFigure
    public var cutouts: [Cutout] { figure.cutouts }
    public var size: Float { figure.stature.size }
    public var place: V2 { walk.at }
    public var heading: Float { walk.heading }
    public private(set) var height: Float = 0
    public private(set) var act = PersonAct.idle
    public var hurries = false { didSet { walk.pace = figure.stature.pace * (hurries ? 1.7 : 1) } }
    /// Hips, chest, head, hands and feet. All but the feet as the body sees them, without its turn; the feet as the floor sees them.
    public private(set) var joints: [V3] = []
    /// How far each foot on the floor moved since the last frame, in figure units.
    public private(set) var slides: [Float] = []
    private var footprints = Footprints()
    /// The middle of the lap, seen from `place`, while there is one.
    public private(set) var lap: V3?
    /// Off the floor: on a seat, in a bed, or on the way there. Then they belong to that piece of furniture.
    public var isUp: Bool { hop != nil && hopIn <= 0 || height > (floor?.height ?? 0) + 1 && floor != nil }
    /// What they look at. A point is in figure units, seen from where they are.
    public var interest = Interest.nothing
    /// 0 to 1: how full the lungs are, and how far they've lain down. A blanket follows both.
    public private(set) var breathing: Float = 0, lying: Float = 0
    /// Overrides the mood that goes with the activity.
    public var mood: Mood?

    private var walk: Walk, steps = Steps(), carry = Carry<PersonPose>()
    private var base = PersonPose(), posture = Posture.stand, plan: [(pose: PersonPose, seconds: Float, halfLife: Float)] = []
    private var planTime: Float = 0, actTime: Float = 0, time: Float = 0, cut: Float?
    private var next: (act: PersonAct, seat: (at: V2, height: Float)?)?, hop: Hop?, floor: (at: V2, height: Float)?

    private var blink: Blink, glances: Glances, shift: Now, breath = Breath(3.8), aim = V3.zero, swerve: Float = 0
    private var weight = Spring<Float>(0), weightGoal: Float = 0, squash = Spring<Float>(0), bounce = Spring<Float>(0)
    private var hands = [Spring(V3.zero), Spring(V3.zero)], settled = false, hair = Spring(V3.zero), hem = Spring(V3.zero), chains: [Chain]
    private var face = Face(), faceGoal = Face(), swap: (eyes: Float, mouth: Float) = (1, 1), prop = Prop.none, propShown: Float = 0

    public init(_ look: PersonLook, seed: Int = 1, wearing: [Garment]? = nil) {
        figure = PersonFigure(look, wearing: wearing)
        blink = Blink(seed)
        glances = Glances(seed + 1, gaps: 1.1...3.8, range: V3(30, 7, 5))
        shift = Now(seed + 2, gaps: 2.6...6)
        chains = Array(repeating: Chain(rate: (3.2, 1.9), damping: 0.38), count: figure.soft.count)
        walk = Walk(pace: figure.stature.pace, nimble: 0.11, spin: 520)
    }

    // MARK: What they can be asked to do

    /// Is there at once, without getting up and walking.
    public func settle(at p: V2, height: Float = 0, heading: Float = 0, _ act: PersonAct = .idle) {
        walk = Walk(at: p, heading: heading, pace: walk.pace, nimble: walk.nimble, spin: walk.spin)
        self.height = height
        (plan, next, hop, cut, floor) = ([], nil, nil, nil, height > 0 ? (p + V2(0, 34), 0) : nil)
        self.act = act
        posture = Self.posture(act)
        actTime = 0
        base = Self.pose(posture)
        carry = Carry()
        steps = Steps()
        grips = [Handover(), Handover()]
        footprints = Footprints()
        settled = false
        chains = chains.map { _ in Chain(rate: (3.2, 1.9), damping: 0.38) }
        prop = Self.prop(act)
        propShown = 1
        face = Face(mood ?? Self.mood(act))
        faceGoal = face
        bounce = Spring(base.hips.y)
    }

    /// Does this here, after sitting down or getting up if that's needed.
    public func begin(_ act: PersonAct) {
        guard act != self.act || walk.isWalking else { return }
        walk.stop()
        next = nil
        change(to: act)
    }

    /// Walks there. `heading` is how they stand in the end.
    public func go(to p: V2, via: [V2] = [], heading: Float? = nil, carrying: Bool = false, then act: PersonAct = .idle) {
        leave(for: carrying ? .carry : .walk)
        walk.go(via + [p], facing: heading)
        next = (act, nil)
    }

    /// Walks to the front of a seat, turns round, gets on it and starts. Seats are high for short legs, so it takes a little hop.
    /// `height` is where the feet hang. In a bed they sit on its edge first, and lie down with the head to our left.
    public func sit(at seat: V2, height: Float, via: [V2] = [], from front: V2, _ act: PersonAct = .sit) {
        leave()
        walk.go(via + [front], facing: 0)
        next = (act, (seat, height))
    }

    public func turn(to heading: Float) { walk.facing = heading }

    /// How far the head turns towards us: more as the body turns away, then back to straight ahead as the back comes round,
    /// so looking over one shoulder never whips over to the other.
    public static func towardsUs(_ heading: Float, share: Float, most: Float) -> Float {
        let h = abs(wrapped(heading)), from = max(most / share, 110)
        let size = min(most, h * share, most * (180 - h) / (180 - from))
        return wrapped(heading) > 0 ? -size : size
    }

    /// Gets down from a seat before walking off.
    private func leave(for act: PersonAct = .walk) { if self.act != act { change(to: act) } }

    // MARK: Postures

    private static func posture(_ act: PersonAct) -> Posture {
        switch act { case .sit, .read, .tea, .knit: .sit; case .sleep: .lie; default: .stand }
    }
    private static func pose(_ posture: Posture) -> PersonPose {
        switch posture {
        case .stand: PersonPose()
        case .sit: PersonPose().with {
            $0.hips = Point3(0, -9, -1); $0.sit = 1
            $0.footLeft = Point3(-12, 1, 10); $0.footRight = Point3(12, 1, 10)
            $0.left = Point3(-14, 32, 19); $0.right = Point3(14, 32, 19); $0.tuckLeft = 0.3; $0.tuckRight = 0.3
        }
        case .lie: PersonPose().with {
            $0.lie = 1; $0.nod = -4; $0.tilt = 6
            $0.footLeft = Point3(-8, 1, 2); $0.footRight = Point3(8, 1, 2)
            $0.left = Point3(-13, 44, 13); $0.right = Point3(13, 41, 14); $0.tuckLeft = 1; $0.tuckRight = 1
        }
        }
    }
    private static func prop(_ act: PersonAct) -> Prop {
        switch act { case .read: .book; case .tea: .mug; case .stir: .spoon; case .knit: .needles; case .sweep: .broom; case .hammer: .hammer; case .water: .can; case .carry: .box; default: .none }
    }
    private static func mood(_ act: PersonAct) -> Mood {
        switch act { case .wave, .stir, .water, .tea: .happy; case .cheer, .dance: .love; case .sleep: .sleepy; case .carry, .hammer: .proud; default: .calm }
    }

    private func change(to act: PersonAct) {
        let before = posture, after = Self.posture(act)
        self.act = act
        actTime = 0
        posture = after
        var way: [(PersonPose, Float, Float)] = []
        let sit = Self.pose(.sit), stand = Self.pose(.stand)
        switch (before, after) {
        case (.stand, .sit) where hop == nil:
            // Looks back, sticks the hips out, and lets go at the end.
            way.append((stand.with { $0.hips = Point3(0, -4, -6); $0.bend = 20; $0.nod = 2; $0.left = Point3(-25, 37, 10); $0.right = Point3(25, 37, 10) }, 0.2, 0.09))
            way.append((sit.with { $0.bend = 10; $0.hips.y -= 1.5 }, 0.2, 0.08))
        case (.sit, .stand):
            way.append((sit.with { $0.bend = 22; $0.nod = 0; $0.left = Point3(-19, 32, 14); $0.right = Point3(19, 32, 14) }, 0.22, 0.09))
            if let floor { hop = Hop(long: 0.3, from: walk.at, to: floor.at, low: height, high: floor.height, arc: 5); hopIn = 0.2 } else { way.append((stand.with { $0.bend = 8; $0.hips = Point3(0, 1.5, 1) }, 0.16, 0.08)) }
        case (.sit, .lie):
            way += Self.lyingDown
        case (.lie, .sit), (.lie, .stand):
            way.append((sit.with { $0.lean = -8; $0.bend = 10 }, 0.5, 0.15))
            if after == .stand { posture = .sit; plan = []; show(way[0].0, 0.15); pending = act; pendingIn = 0.55; return }
        case (.stand, .lie):
            way.append((sit, 0.4, 0.1))
            way += Self.lyingDown
        default: break
        }
        plan = way
        planTime = 0
        show(plan.first?.0 ?? Self.pose(after), plan.first?.2 ?? 0.108)
    }
    private var hopIn: Float = 0, pending: PersonAct?, pendingIn: Float = 0

    /// The shoulders go first, towards the pillow, and the knees come up, so that the legs swing in close and not like a plank.
    private static let lyingDown: [(PersonPose, Float, Float)] = [
        (pose(.sit).with { $0.lean = -16; $0.tilt = -12; $0.left = Point3(-31, 30, 4); $0.footLeft = Point3(-11, 5, 15); $0.footRight = Point3(11, 5, 15) }, 0.18, 0.09),
        (pose(.lie).with { $0.lie = 0.55; $0.nod = -6; $0.footLeft = Point3(-9, 13, 15); $0.footRight = Point3(9, 13, 15); $0.left = Point3(-26, 38, 10) }, 0.24, 0.1),
    ]

    private func show(_ pose: PersonPose, _ halfLife: Float) {
        base = pose
        cut = halfLife
    }

    private func advance(_ dt: Float) {
        if pendingIn > 0 {
            pendingIn -= dt
            if pendingIn <= 0, let act = pending { pending = nil; change(to: act) }
        }
        guard !plan.isEmpty else { return }
        planTime += dt
        guard planTime >= plan[0].seconds else { return }
        planTime = 0
        plan.removeFirst()
        if let p = plan.first { show(p.pose, p.halfLife) } else { show(Self.pose(posture), posture == .lie ? 0.17 : 0.11); actTime = 0 }
    }

    // MARK: One moment

    public func live(_ dt: Float) -> [Solid] {
        time += dt
        advance(dt)
        let ready = plan.isEmpty && pending == nil, gettingUp = posture == .stand && (hop != nil || pending != nil || !plan.isEmpty)
        if ready { actTime += dt }
        if !gettingUp, walk.move(dt), posture == .stand, let goal = next { arrive(goal) }
        fly(dt)

        var p = base
        let k = min(1, walk.speed / 50)
        // At a corner of the way the turn starts at once. The body leans into it a moment later, or the turn would begin with a jerk.
        swerve = glide(swerve, to: min(1, max(-1, walk.turning / 300)), halfLife: 0.06, dt)
        if ready, hop == nil { perform(&p, k) }
        if k > 0 { stride(&p, k) }
        if let halfLife = cut { carry.change(to: p, halfLife: halfLife); cut = nil }
        p = carry.smooth(p, dt)
        rest(&p, dt, busy: k)
        express(dt)

        let root = stage(p), bones = figure.skeleton(p, root), feet = feet(p, root, bones, dt), hands = hands(p, bones, dt)
        let turn = Frame().turned(walk.heading)
        joints = ([bones.hips(0, 26, 0), bones.chest(0, 55, 0), bones.head.at] + hands).map { turn.local($0) } + feet
        lap = posture == .sit && hop == nil && plan.isEmpty ? bones.hips(0, 24, 20) : nil
        let (hem, hair, ends) = trail(p, bones, dt)
        let moment = PersonMoment(hands: hands, feet: feet, toes: toes.map(\.value), hem: hem, hair: hair, ends: ends, face: face, held: things(bones, hands, dt))
        settled = true
        return figure.solids(p, bones, moment, view: Frame.rotation(0, nod: 12)).squashed(p.squash)
    }

    private var here: V3 { V3(walk.at.x, height, walk.at.y) }

    /// A foot that stands further from its hip than a leg likes to reach takes the next step, and one that's out of reach is taken along.
    private func feet(_ p: PersonPose, _ root: Frame, _ bones: PersonFigure.Skeleton, _ dt: Float) -> [V3] {
        let held = posture != .stand || hop != nil, turn = Frame().turned(walk.heading), spots = [p.footLeft, p.footRight]
        let rest = spots.map { s -> V2 in let v = turn.axes * V3(s.x, 0, s.z); return walk.at + V2(v.x, v.z) }
        let hips = [figure.hip(0, bones), figure.hip(1, bones)], most = 2 * PersonFigure.leg * PersonFigure.stretch.leg
        let strained = steps.feet.indices.map { i in steps.feet[i].swing == nil && simd_distance(PersonFigure.ankle(Ground.spot(steps.feet[i].at - walk.at), root), hips[i]) > most * 0.96 }
        steps.move(rest, way: walk.way, left: walk.left, gait: Gait(stride: figure.stature.stride, stance: 0.58, lift: 5.5, beats: [0, 0.5], shuffle: 0.17), held: [held, held], strained: strained, dt)
        let feet = steps.feet.enumerated().map { i, foot -> V3 in
            toes[i].follow(foot.swing.map { 34 * (1 - $0) * (1 - $0) - 16 * ramp($0, 0.55, 0.9) } ?? 0, halfLife: 0.02, dt)
            let floor = Ground.spot(foot.at - walk.at, lift: foot.lift) + V3(0, spots[i].y, 0)
            let at = grips[i].follow(held ? root(spots[i].v) : floor, on: held, dt), off = PersonFigure.ankle(at, root) - hips[i], far = simd_length(off)
            return far > most ? at + off * (most / far - 1) : at
        }
        slides = footprints.slides(zip(feet, steps.feet).map { at, foot in foot.swing == nil && !held ? walk.at + V2(at.x, at.z) : nil })
        return feet
    }

    /// Hands come a little after the body, and never further than the arm reaches, so that what they hold stays in the fist.
    private func hands(_ p: PersonPose, _ bones: PersonFigure.Skeleton, _ dt: Float) -> [V3] {
        let lag = walk.way * 0.035, most = (PersonFigure.arm.upper + PersonFigure.arm.lower) * PersonFigure.stretch.arm
        return [p.left, p.right].enumerated().map { i, spot in
            let goal = bones.chest(figure.outside(spot.v)) + here
            if !settled { hands[i] = Spring(goal) }
            hands[i].follow(goal, halfLife: 0.045, dt)
            let shoulder = figure.shoulder(i, p, bones), off = hands[i].value - here + V3(lag.x, 0, lag.y) - shoulder, far = simd_length(off)
            return shoulder + (far > most ? off * (most / far) : off)
        }
    }

    /// Hem, hair and everything that hangs come last.
    private func trail(_ p: PersonPose, _ bones: PersonFigure.Skeleton, _ dt: Float) -> (hem: V2, hair: V3, ends: [[V3]]) {
        func behind(_ spring: inout Spring<V3>, _ at: V3, rate: Float, _ share: Float, most: Float) -> V3 {
            if !settled { spring = Spring(at + here) }
            spring.swing(at + here, rate: rate, damping: 0.42, dt)
            let off = (spring.value - here - at) * share, l = simd_length(off)
            return l > most ? off * (most / l) : off
        }
        let top = behind(&hair, bones.head.at, rate: 2.6, 0.8, most: 5), low = behind(&hem, bones.hips(0, 15, 0), rate: 2.3, 0.7, most: 6)
        let ends = figure.hang(bones, lie: p.lie).enumerated().map { i, line in
            figure.soft[i].strand.stiff ? line : figure.lay(chains[i].follow(line.map { $0 + here }, dt).map { $0 - here }, i, on: bones)
        }
        return (V2(low.x, low.z), top, ends)
    }

    /// What they hold. It fades in their hands and out again, as large as it is, because nobody has pockets that big.
    private func things(_ bones: PersonFigure.Skeleton, _ hands: [V3], _ dt: Float) -> [Solid] {
        let wanted = plan.isEmpty && act != .walk ? Self.prop(act) : prop == Self.prop(act) ? prop : .none
        if wanted != prop, prop == .none || propShown <= 0 { (prop, propShown) = (wanted, 0) }
        propShown = min(1, max(0, propShown + (wanted == prop ? dt : -dt) / 0.16))
        guard prop != .none, propShown > 0 else { return [] }
        let solids = figure.props.solids(prop, left: hands[0], right: hands[1], body: bones.root, tip: prop == .hammer ? swing : 24 * drink, t: time)
        return propShown < 1 ? solids.map { var s = $0; s.fade = eased(propShown); return s } : solids
    }

    private var grips = [Handover<Bool>(), Handover<Bool>()], toes = [Spring<Float>(0), Spring<Float>(0)]

    /// Where the whole person is: upright, or tipped over to lie with the head to our left.
    private func stage(_ p: PersonPose) -> Frame {
        var f = Frame().turned(walk.heading * (1 - p.lie))
        // We look down a little, which makes people shorter than they were drawn.
        f.axes.columns.1 *= 1.022
        guard p.lie > 0.001 else { return f }
        let l = min(1, max(0, p.lie)), tipped = Frame(V3(54, 17, 0) * l).turned(tilt: -76 * l)
        return Frame(tipped.at, axes: tipped.axes * f.axes)
    }

    private func arrive(_ goal: (act: PersonAct, seat: (at: V2, height: Float)?)) {
        guard let seat = goal.seat else { next = nil; return change(to: goal.act) }
        // Turns round first.
        guard abs(wrapped(walk.heading)) < 25 else { waiting = true; return }
        waiting = false
        next = nil
        floor = (walk.at, height)
        posture = .sit
        act = goal.act
        actTime = 0
        // Hands back on the seat and a little dip, then up and back with the knees first, and down with a bump.
        hop = Hop(long: 0.36, from: walk.at, to: seat.at, low: height, high: seat.height, arc: 2.5)
        hopIn = 0.2
        plan = [(PersonPose().with { $0.hips = Point3(0, -5, -3); $0.bend = 14; $0.nod = 0; $0.left = Point3(-24, 31, -9); $0.right = Point3(24, 31, -9); $0.tuckLeft = 0.4; $0.tuckRight = 0.4 }, 0.2, 0.08),
                (Self.pose(.sit).with { $0.bend = -3; $0.hips.y += 2; $0.left = Point3(-23, 29, -3); $0.right = Point3(23, 29, -3); $0.footLeft = Point3(-12, 8, 17); $0.footRight = Point3(12, 8, 17) }, 0.36, 0.07)]
        if goal.act == .sleep { after = .sleep; act = .sit }
        planTime = 0
        show(plan[0].pose, 0.08)
    }
    private var waiting = false, after: PersonAct?

    private func fly(_ dt: Float) {
        if waiting, let goal = next { arrive(goal) }
        if let act = after, hop == nil, plan.isEmpty, actTime > 0.35 { after = nil; change(to: act) }
        guard var h = hop else { return }
        hopIn -= dt
        guard hopIn <= 0 else { return }
        h.t += dt
        let u = min(1, h.t / h.long)
        walk.at = mix(h.from, h.to, eased(u))
        height = h.low + (h.high - h.low) * u + h.arc * 4 * u * (1 - u)
        hop = h
        guard u >= 1 else { return }
        height = h.high
        hop = nil
        squash.speed -= 1.1
        bounce.speed -= 45
        steps = Steps()
        if posture == .stand { floor = nil }
    }

    private func stride(_ p: inout PersonPose, _ k: Float) {
        let c = steps.phase * 2 * .pi, pass = c - 0.58 * .pi
        p.hips.y += (1.2 * cos(2 * pass) - 0.6) * k * figure.stature.bounce
        p.hips.x -= 1.5 * cos(pass) * k
        p.hipTurn += 7 * cos(c) * k
        p.twist -= 13 * cos(c) * k
        p.lean += 1.6 * cos(pass) * k
        p.bend += 4 * k
        p.turn += 5 * cos(c) * k
        p.nod += (1.2 * sin(2 * c) - 2) * k
        if act != .carry {
            let s = cos(c) * k
            p.left = mix(p.left, Point3(-24.5, 37.5 + abs(s) * 1.5, 4 - 12 * s), k)
            p.right = mix(p.right, Point3(24.5, 37.5 + abs(s) * 1.5, 4 + 12 * s), k)
        }
        // Into the turn, the head first.
        let t = swerve * k
        p.lean += 5 * t
        p.twist += 12 * t
    }

    /// What belongs to every moment, whatever they are doing.
    private func rest(_ p: inout PersonPose, _ dt: Float, busy: Float) {
        let asleep = act == .sleep && plan.isEmpty, calm = (1 - busy) * (hop == nil ? 1 : 0)
        breath.seconds = asleep ? 4.6 : 3.8 - 1.2 * busy
        let air = breath.move(dt) - 0.4
        breathing = air + 0.4
        lying = p.lie
        p.shrug += air * 1.3
        p.hips.y += air * 0.35 * calm
        p.left.y += air * 0.9; p.right.y += air * 0.9
        if asleep { p.bend -= air * 2.5 }

        // From one leg to the other
        let idles = posture == .stand && [.idle, .wave, .carry, .stir, .water].contains(act)
        if shift.comes(dt) { weightGoal = weightGoal > 0 ? shift.roll(-1 ... -0.4) : shift.roll(0.4...1) }
        weight.follow(idles && busy < 0.1 && hop == nil ? weightGoal : 0, halfLife: 0.32, dt)
        let w = weight.value
        p.hips.x += 2.5 * w; p.hips.y -= abs(w) * 0.5
        p.lean -= 3.4 * w; p.hipTurn += 5 * w; p.twist -= 3 * w; p.tilt += 1.8 * w

        // Head
        let free: Float = asleep || posture == .lie ? 0 : [.read, .knit, .hammer, .sweep].contains(act) ? 0.2 : act == .dance || act == .cheer ? 0.35 : 1
        let heading = walk.heading, glance = glances.move(dt)
        var wish = V3(Self.towardsUs(heading, share: 0.5, most: 50) * (1 - 0.5 * busy), 0, 0) + glance * (1 - 0.5 * busy)
        switch interest {
        case .nothing: break
        case .us: wish = V3(Self.towardsUs(heading, share: 1, most: 70), -1, 0)
        case let .point(q):
            let g = gaze(from: V3(0, 90 + p.hips.y, 0), to: q)
            wish = V3(min(70, max(-70, wrapped(g.turn - heading))), min(17, max(-20, g.nod)), 0)
        }
        // Looks where they're about to go, before the body turns there.
        wish.x += min(48, max(-48, walk.lead * 0.8))
        wish *= free
        let off = wish - aim
        aim = glide(aim, to: wish, halfLife: 0.1, dt)
        p.turn += aim.x * 0.78; p.twist += aim.x * 0.22
        p.nod += aim.y; p.tilt += aim.z
        p.look += Point3(min(1.9, max(-1.9, off.x * 0.06)), min(1.2, max(-1.2, -off.y * 0.07)), 0)

        // The body swings a little past where it wants to be.
        bounce.swing(p.hips.y, rate: 3.2, damping: 0.5, dt)
        p.hips.y += min(4, max(-4, bounce.value - p.hips.y)) * 0.5 * (p.lie > 0.5 ? 0 : 1)
        squash.swing(0, rate: 4, damping: 0.42, dt)
        p.squash += squash.value * (p.lie > 0.5 ? 0 : 1)
    }

    /// Faces are drawn, so eyes change behind a blink, and a mouth closes before it opens as another one.
    private func express(_ dt: Float) {
        var goal = Face(mood ?? (plan.isEmpty || act == .sleep ? Self.mood(act) : .calm))
        if act == .tea, sip > 0.35, mood == nil { goal.eyes = .shut; goal.mouth = .calm }
        if goal.eyes != faceGoal.eyes { faceGoal.eyes = goal.eyes; swap.eyes = 0 }
        if goal.mouth != faceGoal.mouth { faceGoal.mouth = goal.mouth; swap.mouth = 0 }
        swap.eyes = min(1, swap.eyes + dt / 0.17)
        swap.mouth = min(1, swap.mouth + dt / 0.14)
        if swap.eyes >= 0.45 { face.eyes = faceGoal.eyes }
        if swap.mouth >= 0.45 { face.mouth = faceGoal.mouth }
        func open(_ u: Float) -> Float { u >= 1 ? 1 : u < 0.45 ? 1 - u / 0.45 : (u - 0.45) / 0.55 }
        let asleep = act == .sleep && plan.isEmpty
        face.lids = min(blink.move(dt), open(swap.eyes), act == .read ? 0.62 : 1) * (asleep ? 0 : 1)
        face.lips = 0.25 + 0.75 * open(swap.mouth)
    }
    private var sip: Float = 0, drink: Float = 0, swing: Float = 20

    // MARK: Doing things

    private func perform(_ p: inout PersonPose, _ busy: Float) {
        let t = actTime
        func wave(_ seconds: Float, _ late: Float = 0) -> Float { sin((t / seconds - late) * 2 * .pi) }
        switch act {
        case .idle, .walk: break
        case .sleep: break
        case .wave:
            let up = ramp(t, 0, 0.22), swing = wave(0.62) * ramp(t, 0.15, 0.4) * (0.65 + 0.35 * wave(3.1))
            p.right = mix(p.right, Point3(42 + 6 * swing, 80 - abs(swing) * 2.5, 17), up)
            p.tuckRight = 0.2
            p.lean -= 2.5 * up; p.tilt += 4 + 1.5 * swing; p.hips.x -= 1 * up
            p.left = Point3(-25, 37, 7)
        case .cheer:
            let long: Float = 0.74, u = (t / long).truncatingRemainder(dividingBy: 1), air = u > 0.3 ? 4 * (u - 0.3) / 0.7 * (1 - (u - 0.3) / 0.7) : 0, dip = u < 0.3 ? sin(u / 0.3 * .pi) : 0
            p.hips.y += air * 11 - dip * 4.5
            p.footLeft.y += air * 10; p.footRight.y += air * 10
            p.squash += air * 0.05 - dip * 0.06
            p.left = Point3(-39 - 2 * air, 82 + 13 * air - 6 * dip, 16); p.right = Point3(39 + 2 * air, 82 + 13 * air - 6 * dip, 16)
            p.tilt += 5 * wave(long * 2); p.bend += dip * 6 - 3
        case .sit:
            p.footLeft.z += 2.2 * wave(1.9) * ramp(t, 0.5, 1.5); p.footRight.z += 2.2 * wave(1.9, 0.45) * ramp(t, 0.5, 1.5)
            p.footLeft.y += 0.8 * wave(1.9, 0.2); p.footRight.y += 0.8 * wave(1.9, 0.65)
        case .read:
            let long: Float = 6, u = t.truncatingRemainder(dividingBy: long), line = (u / 1.5).truncatingRemainder(dividingBy: 1), flip = window(u, 5.2, 5.9, rise: 0.25, fall: 0.3)
            p.left = Point3(-16, 42, 20); p.right = Point3(16 - 12 * flip, 42 + 8 * flip, 20 + 4 * flip); p.tuckLeft = 0.4; p.tuckRight = 0.4
            p.nod += 13; p.bend += 4
            p.look += Point3((line < 0.85 ? line / 0.85 : (1 - line) / 0.15) * 2.4 - 1.2, -1, 0)
            p.turn += 4 * (line - 0.5)
        case .tea:
            let long: Float = 4.8, u = t.truncatingRemainder(dividingBy: long)
            sip = window(u, 0.5, 2.5, rise: 0.55, fall: 0.5)
            drink = window(u, 1.05, 2.1, rise: 0.25, fall: 0.25)
            p.right = mix(Point3(15, 41, 20), Point3(9, 68, 28), sip)
            p.left = mix(Point3(-13, 34, 19), Point3(-9, 66, 28), sip * 0.96)
            p.nod += 5 * sip - 7 * drink; p.bend += 3 * sip - 3 * drink; p.shrug += 1.2 * sip
            p.tilt += 2.5 * window(u, 2.7, 4.2)
        case .knit:
            p.left = Point3(-11.5 + 2 * wave(0.5), 43 + 1.6 * wave(1), 16); p.right = Point3(11.5 - 2 * wave(0.5), 43 - 1.6 * wave(1), 16)
            p.tuckLeft = 0.5; p.tuckRight = 0.5; p.nod += 12; p.tilt += 3 + wave(4); p.bend += 4; p.twist += 1.5 * wave(1)
        case .stir:
            let a = t * 2 * .pi / 1.5, r = ramp(t, 0.1, 0.6)
            p.right = Point3(13 + 9 * sin(a) * r, 47 + 1.5 * cos(a), 17 + 5 * cos(a) * r); p.tuckRight = 0.4
            p.left = Point3(-25, 40, 4); p.lean += 1.8 * sin(a - 0.3); p.twist += 5 * sin(a - 0.2); p.nod += 8; p.tilt += 2.5 * sin(a - 0.8)
        case .sweep:
            // A push to the side, a lift, and back for the next one.
            let long: Float = 1.5, u = (t / long).truncatingRemainder(dividingBy: 1), push = u < 0.55 ? eased(u / 0.55) : 1 - eased((u - 0.55) / 0.45), lift = u < 0.55 ? 0 : sin((u - 0.55) / 0.45 * .pi), x = push * 2 - 1
            p.left = Point3(-4 + 7 * x, 57 + 2 * lift, 14); p.right = Point3(11 + 10 * x, 40 + 4 * lift, 16); p.tuckLeft = 0.5; p.tuckRight = 0.3
            p.lean += 4.5 * x; p.twist += 13 * x; p.hipTurn += 5 * x; p.hips.x += 2 * x; p.bend += 8 - 3 * lift; p.nod += 9; p.turn -= 8 * x
        case .hammer:
            // Up and cocked back over the shoulder, a breath at the top, down onto the nail at full speed, two frames still, and the jolt.
            let long: Float = 0.9, u = (t / long).truncatingRemainder(dividingBy: 1), strike = min(1, max(0, (u - 0.48) / 0.1))
            let up = ramp(u, 0.02, 0.4) * (1 - strike), hit = strike * strike * (1 - ramp(u, 0.7, 0.98))
            let jolt = u > 0.62 ? exp(-(u - 0.62) * 22) * cos((u - 0.62) * 50) : 0
            swing = 20 + 90 * up - 100 * hit
            p.right = Point3(29, 42, 17) + Point3(2, 38, -17) * up + Point3(-6, 2, 6) * hit + Point3(0, 3 * jolt, 0); p.tuckRight = 0.1
            p.left = Point3(-19, 42, 13); p.lean += 4 - 9 * up; p.twist += 5 - 8 * up + 4 * hit; p.bend += 8 - 8 * up + 3 * hit + 3 * jolt; p.nod += 5 - 7 * up + 4 * hit
            p.squash -= 0.02 * max(0, jolt)
        case .water:
            p.left = Point3(-20, 41, 8); p.right = Point3(28, 47 + 1.5 * wave(2.2), 12); p.tuckRight = 0.1
            p.lean += 3.5 + 1.2 * wave(2.2, 0.1); p.tilt += 4; p.twist += 8 + 5 * wave(4.4); p.turn += 10
        case .dance:
            let beat: Float = 0.96, w = wave(beat), two = abs(sin(t * 2 * .pi / beat))
            p.hips.x += 4.5 * w; p.hips.y += 2.2 * two - 2; p.hipTurn += 12 * w; p.lean += 6 * wave(beat, 0.06); p.twist -= 10 * w; p.tilt += 7 * wave(beat, 0.12)
            p.left = Point3(-37, 59 - 20 * wave(beat, 0.04), 8); p.right = Point3(37, 59 + 20 * wave(beat, 0.04), 8)
            p.footLeft.y += 7 * max(0, w); p.footRight.y += 7 * max(0, -w)
        case .carry:
            p.left = Point3(-18, 42, 16); p.right = Point3(18, 42, 16); p.tuckLeft = 0.35; p.tuckRight = 0.35; p.bend -= 5; p.nod -= 1
        }
    }
}
