import Foundation
import HearthFigure
import HearthPuppet
import simd

/// How a baby lives. It sits on its round bottom like a toy that always comes back up, and everything it does sets it rocking.
/// To get anywhere it goes on all fours, and now and then it finds out that it can stand.
public final class BabyLife: Somebody {
    /// What it finds to do when nobody wants anything from it.
    public enum Habit: String, CaseIterable, Sendable { case thumb, hands, clap, toes, stand }
    private enum Posture { case sit, crawl, stand, lie }
    /// One movement on the way from one posture to another. It may lead somewhere else, like into a cot, and end with a bump.
    private struct Move {
        var pose: BabyPose, seconds: Float, halfLife: Float, bump: Float, to: (at: V2, height: Float)?, facing: Float?
        init(_ pose: BabyPose, _ seconds: Float, _ halfLife: Float, bump: Float = 0, to: (at: V2, height: Float)? = nil, facing: Float? = nil) {
            (self.pose, self.seconds, self.halfLife, self.bump, self.to, self.facing) = (pose, seconds, halfLife, bump, to, facing)
        }
    }

    public let figure: BabyFigure
    public var cutouts: [Cutout] { figure.cutouts }
    public let size = BabyFigure.size
    public var place: V2 { walk.at }
    public var heading: Float { walk.heading }
    public private(set) var height: Float = 0
    public private(set) var act = PersonAct.idle
    public var hurries = false { didSet { walk.pace = 56 * (hurries ? 1.5 : 1) } }
    public private(set) var joints: [V3] = []
    public private(set) var slides: [Float] = []
    /// There's no room on it for anybody yet.
    public let lap: V3? = nil
    public var isUp: Bool { height > 0 || floor != nil }
    public var interest = Interest.nothing
    public private(set) var breathing: Float = 0, lying: Float = 0
    public var mood: Mood?

    private var walk = Walk(pace: 56, nimble: 0.12, spin: 480), steps = Steps(), carry = Carry<BabyPose>(), footprints = Footprints()
    private var base = BabyPose.sit, posture = Posture.sit, plan: [Move] = [], from: (at: V2, height: Float) = (.zero, 0)
    private var planTime: Float = 0, actTime: Float = 0, time: Float = 0, cut: Float?
    private var next: (act: PersonAct, seat: (at: V2, height: Float)?)?, floor: V2?
    /// Where it wants to go, until it's on all fours and can.
    private var wish: (path: [V2], heading: Float?)?
    private var habit: (what: Habit, t: Float, side: Int)?

    private var blink: Blink, glances: Glances, whim: Now, shift: Now, breath = Breath(2.8), aim = Spring(V3.zero)
    private var rock = Spring(V2.zero), lean: Float = 0, rest = Spring<Float>(0), restGoal: Float = 0, squash = Spring<Float>(0), kick = Spring<Float>(0)
    private var grips = [Handover<Bool>](repeating: Handover(), count: 6), hands = [Spring(V3.zero), Spring(V3.zero)], loose: Float = 1
    private var curl = Spring(V3.zero), settled = false, cover: Float = 0, headFirst = true, yawn: Float = 0
    private var face = Face(), faceGoal = Face(), swap: (eyes: Float, mouth: Float) = (1, 1), feeling: (mood: Mood, left: Float)?

    /// - Parameters:
    ///   - cloth: what its onesie is sewn from. Nothing means plain cloth in the colour of the look.
    ///   - blanket: what it sleeps under. Nothing means honey with dots.
    public init(_ look: PersonLook, seed: Int = 1, cloth: Cloth? = nil, blanket: Cloth? = nil) {
        figure = BabyFigure(look, cloth: cloth, blanket: blanket)
        blink = Blink(seed, gaps: 2.4...6.5)
        glances = Glances(seed + 1, gaps: 1...3.4, range: V3(36, 10, 12))
        whim = Now(seed + 2, gaps: 3...6.5)
        shift = Now(seed + 3, gaps: 2.2...5)
        face = Self.face(.calm)
        faceGoal = face
    }

    // MARK: What it can be asked to do

    public func settle(at p: V2, height: Float, heading: Float, _ act: PersonAct) {
        walk = Walk(at: p, heading: heading, pace: walk.pace, nimble: walk.nimble, spin: walk.spin)
        self.height = height
        self.act = Self.able(act)
        posture = Self.posture(self.act)
        (plan, next, wish, cut, habit, feeling) = ([], nil, nil, nil, nil, nil)
        floor = height > 0 ? p + V2(0, 60) : nil
        actTime = 0
        base = Self.pose(posture)
        carry = Carry()
        steps = Steps()
        grips = grips.map { _ in Handover() }
        (settled, headFirst) = (false, true)
        cover = posture == .lie ? 1 : 0
        face = Self.face(mood ?? Self.mood(self.act))
        faceGoal = face
    }

    public func begin(_ act: PersonAct) {
        let act = Self.able(act)
        guard act != self.act || next != nil else { return }
        walk.stop()
        (next, wish) = (nil, nil)
        change(to: act)
    }

    public func go(to p: V2, via: [V2], heading: Float?, carrying: Bool, then act: PersonAct) {
        // Nobody gets on all fours for a hand's breadth.
        if posture == .sit, height == 0, via.isEmpty, simd_distance(p, walk.at) < 4 {
            walk.facing = heading ?? walk.facing
            return begin(act)
        }
        leave(via + [p], heading, for: (Self.able(act), nil))
    }

    /// What lies on the floor it just crawls onto. Anything higher has to be climbed, with its back to us and a lot of kicking.
    public func sit(at seat: V2, height: Float, via: [V2], from front: V2, _ act: PersonAct) {
        guard height > 2 else { return go(to: seat, via: via, heading: 0, carrying: false, then: act) }
        leave(via + [front], 180, for: (Self.able(act), (seat, height)))
    }

    public func turn(to heading: Float) { walk.facing = heading }

    /// What it also does by itself now and then. To stand means to pull itself up, wobble for two seconds and sit down with a bump.
    public func play(_ what: Habit) {
        guard posture == .sit, plan.isEmpty, [.idle, .sit].contains(act) else { return }
        if what == .stand { return height == 0 ? take(.stand) : () }
        if habit != nil { cut = 0.11 }
        habit = (what, 0, whim.roll(0...1) < 0.5 ? 0 : 1)
    }

    /// On all fours first, and down from wherever it is.
    private func leave(_ path: [V2], _ heading: Float?, for goal: (act: PersonAct, seat: (at: V2, height: Float)?)) {
        if act != .walk || isUp && !comesDown { change(to: .walk) }
        next = goal
        wish = (path, heading)
    }

    // MARK: Postures

    /// Everything else has to wait a few years.
    private static func able(_ act: PersonAct) -> PersonAct { [.walk, .sleep, .cheer, .wave, .dance, .sit].contains(act) ? act : .idle }
    private static func posture(_ act: PersonAct) -> Posture { act == .walk ? .crawl : act == .sleep ? .lie : .sit }
    private static func pose(_ posture: Posture) -> BabyPose { switch posture { case .sit: .sit; case .crawl: .crawl; case .stand: .stand; case .lie: .lie } }
    private static func mood(_ act: PersonAct) -> Mood { switch act { case .wave: .happy; case .cheer, .dance: .love; case .sleep: .sleepy; default: .calm } }
    /// Its usual face is a pleased one.
    private static func face(_ mood: Mood) -> Face {
        var f = Face(mood)
        if mood == .calm { f.mouth = .laugh }
        return f
    }

    /// All ways lead through sitting, except the one from its feet back onto its hands.
    private static func way(_ from: Posture, _ to: Posture) -> [Move] {
        switch (from, to) {
        case (.sit, .crawl): [Move(.lean, 0.3, 0.09), Move(.frog, 0.2, 0.08)]
        case (.crawl, .sit): [Move(.frog, 0.24, 0.085), Move(.plump, 0.2, 0.07, bump: 1.4)]
        case (.sit, .stand): [Move(.lean, 0.34, 0.1), Move(.bear, 0.55, 0.12), Move(.squat, 0.42, 0.12)]
        case (.stand, .sit): [Move(.drop, 0.17, 0.05, bump: 3)]
        case (.stand, .crawl): [Move(.squat, 0.22, 0.09), Move(.bear, 0.3, 0.1)]
        case (.sit, .lie): [Move(.tired, 1.1, 0.13), Move(.topple, 0.42, 0.13)]
        case (.lie, .sit): [Move(.topple, 0.5, 0.14), Move(.stretch, 0.9, 0.12)]
        case (.crawl, .lie), (.lie, .crawl), (.stand, .lie): way(from, .sit) + [Move(.sit, 0.22, 0.09)] + way(.sit, to)
        default: []
        }
    }

    private func change(to act: PersonAct) {
        self.act = act
        take(Self.posture(act))
    }

    private func take(_ goal: Posture) {
        habit = nil
        actTime = 0
        if goal == .crawl, let floor {
            if !comesDown { plan = (climbs ? [] : Self.way(posture, goal)) + (height > 0 ? climb(to: floor, 0) : []) }
        } else {
            // Nobody lets go half way up.
            plan = climbs ? plan.filter { $0.to != nil } + [Move(.crawl, 0.5, 0.1, facing: 0)] + Self.way(.crawl, goal) : Self.way(posture, goal)
        }
        posture = goal
        start()
    }

    private var climbs: Bool { plan.contains { $0.to != nil } }
    private var comesDown: Bool { plan.contains { $0.to?.height == 0 } }

    /// With its back to us, hands first or feet first. It doesn't look like much, but it works.
    private func climb(to at: V2, _ high: Float) -> [Move] {
        let goesUp = high > height, middle = (height + high) / 2, half = mix(walk.at, at, goesUp ? 0.2 : 0.75)
        return goesUp ? [Move(.reach, 0.6, 0.13, facing: 180), Move(.hang, 0.55, 0.1, to: (half, middle)), Move(.hang, 0.6, 0.1, to: (at, high)), Move(.crawl, 0.5, 0.1, facing: 0)]
            : [Move(.crawl, 0.4, 0.1, facing: 180), Move(.hang, 0.7, 0.12, to: (half, middle)), Move(.hang, 0.55, 0.1, to: (at, high)), Move(.reach, 0.25, 0.1)]
    }

    /// The next movement, or the posture itself.
    private func start() {
        planTime = 0
        from = (walk.at, height)
        if let m = plan.first {
            (base, cut) = (m.pose, m.halfLife)
            if let turn = m.facing { walk.facing = turn }
        } else {
            (base, cut) = (Self.pose(posture), posture == .lie ? 0.16 : posture == .stand ? 0.13 : 0.1)
            actTime = 0
            if height == 0 { floor = nil }
        }
    }

    private func advance(_ dt: Float) {
        guard let m = plan.first else { return }
        planTime += dt
        if let to = m.to {
            let u = eased(planTime / m.seconds)
            walk.at = mix(from.at, to.at, u)
            height = from.height + (to.height - from.height) * u
        }
        guard planTime >= m.seconds else { return }
        if m.bump > 0 {
            squash.speed -= m.bump
            rock.speed.y -= 26 * m.bump
            kick.speed += 45 * m.bump
            if m.bump > 2 { feeling = (.surprised, 0.75) }
        }
        plan.removeFirst()
        start()
    }

    /// Has come where it wanted to go, and looks the right way.
    private func arrive() {
        guard let goal = next, wish == nil, !walk.isWalking, abs(wrapped((walk.facing ?? heading) - heading)) < 20 else { return }
        guard let seat = goal.seat else {
            next = nil
            return change(to: goal.act)
        }
        // Until it's up there, it's still on its way.
        next = (goal.act, nil)
        floor = walk.at
        plan = climb(to: seat.at, seat.height)
        start()
    }

    // MARK: One moment

    private static let gait = Gait(stride: 33, stance: 0.62, lift: 4.5, beats: [0, 0.5, 0.54, 0.04], shuffle: 0.15)
    /// How much steeper than its inhabitants the floor is drawn.
    private static let steep = -Ground.spot(V2(0, 1)).y

    public func live(_ dt: Float) -> [Solid] {
        time += dt
        advance(dt)
        let ready = plan.isEmpty
        if ready { actTime += dt }
        if ready, posture == .crawl, let way = wish {
            walk.go(way.path, facing: way.heading)
            wish = nil
        }
        walk.move(dt)
        if ready, posture == .crawl { arrive() }
        if posture == .stand, ready, actTime > 2.2 { take(.sit) }
        idle(dt)

        var p = base
        let k = min(1, walk.speed / 40)
        if plan.isEmpty { perform(&p) } else if plan[0].to != nil { wriggle(&p) }
        if k > 0 { crawl(&p, k) }
        if let halfLife = cut { carry.change(to: p, halfLife: halfLife); cut = nil }
        p = carry.smooth(p, dt)
        always(&p, dt, busy: k)
        express(dt)

        var root = Frame().turned(walk.heading * (1 - p.lie))
        // We look down a little, which makes people shorter than they were drawn.
        root.axes.columns.1 *= 1.022
        let bones = figure.bones(p, root), here = V3(walk.at.x, height, walk.at.y)
        let (tips, feet) = limbs(p, bones, dt), hands = fists(p, tips, bones, here, dt)
        let top = bones.head(0, 30, 0) + here
        if !settled { curl = Spring(top) }
        curl.swing(top, rate: 3.1, damping: 0.32, dt)
        let behind = curl.value - top, far = simd_length(behind), covers = act == .sleep && plan.isEmpty && p.lie > 0.6
        cover = min(1, max(0, cover + (covers ? dt / 0.8 : -dt / 0.35)))
        // Which of them covers the other changes only when there's no doubt, or it would flicker.
        let view = Frame.rotation(0, nod: 12)
        headFirst = (view * (bones.head.at - bones.seat(p.belly.x, p.belly.y, p.belly.z))).z > (headFirst ? -16 : -11)
        let toes = (0..<2).map { i -> V3 in mix(root.axes * p.toes[i].v, bones.seat.axes * p.toes[i].v, ramp(p.feet[i].y, 7, 15)) }
        settled = true
        joints = [bones.seat(p.rump.x, p.rump.y, p.rump.z), bones.seat(p.chest.x, p.chest.y, p.chest.z), bones.head.at] + hands + [tips[2], tips[3]] + feet
        let moment = BabyMoment(hands: hands, knees: [tips[2], tips[3]], feet: feet, toes: toes, curl: far > 7 ? behind * (7 / far) : behind, cover: eased(cover), air: breathing, face: face, headFirst: headFirst)
        return figure.solids(p, bones, moment, view: view).squashed(p.squash)
    }

    /// Where hands and knees are, and the feet that trail behind them.
    private func limbs(_ p: BabyPose, _ bones: BabyFigure.Bones, _ dt: Float) -> (tips: [V3], feet: [V3]) {
        let crawls = posture == .crawl && plan.isEmpty, flat = Frame().turned(walk.heading), tips = [p.hands.left, p.hands.right, p.knees.left, p.knees.right]
        /// What touches the floor stays there while the body rocks.
        func free(_ s: Point3) -> V3 {
            let down = 1 - ramp(s.y, 7, 15)
            var q = mix(bones.seat(s.v), bones.root(s.v), down)
            q.y -= q.z * Self.steep * down
            return q
        }
        steps.move(tips.map { s in let v = flat.axes * V3(s.x, 0, s.z); return walk.at + V2(v.x, v.z) }, way: walk.way, left: walk.left, gait: Self.gait, held: Array(repeating: !crawls, count: 4), dt)
        let on = tips.enumerated().map { i, s -> V3 in
            let foot = steps.feet[i]
            return grips[i].follow(crawls ? Ground.spot(foot.at - walk.at, lift: foot.lift + s.y) : free(s), on: crawls, dt)
        }
        let feet = (0..<2).map { i -> V3 in
            let knee = steps.feet[i + 2], s = p.feet[i], v = flat.axes * (s.v - p.knees[i].v)
            return grips[i + 4].follow(crawls ? Ground.spot(knee.at - walk.at + V2(v.x, v.z), lift: s.y + knee.lift * 0.6) : free(s), on: crawls, dt)
        }
        slides = footprints.slides(zip(on, steps.feet).map { at, foot in foot.swing == nil && crawls ? walk.at + V2(at.x, at.z) : nil })
        return (on, feet)
    }

    /// Hands that are in the air come a little after the body, and a thumb finds the mouth wherever the head is.
    private func fists(_ p: BabyPose, _ tips: [V3], _ bones: BabyFigure.Bones, _ here: V3, _ dt: Float) -> [V3] {
        loose = glide(loose, to: posture == .crawl && plan.isEmpty ? 0 : 1, halfLife: 0.05, dt)
        // It sucks for a while, and then forgets to.
        let suck = 0.7 * sin(time * 2 * .pi * 1.6) * window(time.truncatingRemainder(dividingBy: 5.2), 0.3, 3.4, rise: 0.4, fall: 0.6)
        return (0..<2).map { i in
            let mouth = bones.head(i == 0 ? -3 : 3, -21 + suck, 28), goal = mix(tips[i], mouth, p.suck[i]) + here
            if !settled { hands[i] = Spring(goal) }
            hands[i].follow(goal, halfLife: 0.04 * loose, dt)
            return hands[i].value - here
        }
    }

    // MARK: By itself

    /// Now and then it finds something to do, but not while somebody talks to it.
    private func idle(_ dt: Float) {
        if let f = feeling {
            feeling = f.left > dt ? (f.mood, f.left - dt) : nil
            // Nobody has ever sat down so well.
            if feeling == nil { play(.clap) }
        }
        if let h = habit { habit = h.t + dt > Self.length(h.what) ? nil : (h.what, h.t + dt, h.side) }
        guard whim.comes(dt), habit == nil, mood == nil, case .nothing = interest else { return }
        let roll = whim.roll(0...1)
        play(roll < 0.2 && actTime > 8 ? .stand : roll < 0.45 ? .thumb : roll < 0.7 ? .hands : roll < 0.86 ? .toes : .clap)
    }
    private static func length(_ h: Habit) -> Float { switch h { case .thumb: 5.5; case .hands: 5; case .toes: 4; default: 2.4 } }

    private func toy(_ p: inout BabyPose) {
        guard let h = habit else { return }
        let t = h.t, w = window(t, 0, Self.length(h.what), rise: 0.5, fall: 0.45), s: Float = h.side == 0 ? -1 : 1
        switch h.what {
        case .thumb:
            p.suck[h.side] = w
            p.hands[1 - h.side] = mix(p.hands[1 - h.side], Point3(-s * 15, 22, 20), w)
            p.tilt += 5 * s * w; p.nod += 4 * w
        case .hands:
            // Both are there every time.
            let a = t * 2 * .pi / 1.5
            p.hands = mix(p.hands, Both(11.5, 24, 20), w)
            p.hands.left.y += 3 * sin(a) * w; p.hands.right.y -= 3 * sin(a) * w
            p.hands.left.z += 2 * cos(a) * w; p.hands.right.z -= 2 * cos(a) * w
            p.open.left = w * (0.5 + 0.5 * sin(a * 1.3)); p.open.right = w * (0.5 - 0.5 * sin(a * 1.3))
            p.nod += 17 * w; p.tilt += 6 * sin(t * 1.3) * w; p.turn += 9 * sin(t * 1.9) * w; p.look.y -= 0.8 * w
        case .clap:
            let c = abs(sin(t * .pi / 0.4))
            // Hands come late and never get as close as this.
            p.hands = mix(p.hands, Both(17 * c - 0.3, 27 + 3 * c, 19 - 3 * c), w)
            p.open = mix(p.open, Each(0.8), w)
            p.nod += 5 * w; p.roll += 2 * sin(t * .pi / 0.4) * w
        case .toes:
            let a = t * 2 * .pi / 1.1
            p.neck.z += 7 * w; p.neck.y -= 4 * w; p.chest.z += 4 * w; p.chest.y -= 2 * w; p.head.z += 12 * w; p.head.y -= 7 * w; p.nod += 13 * w
            p.tip -= 4 * w
            for i in 0..<2 {
                let side: Float = i == 0 ? -1 : 1, up = 6 + 2.5 * sin(a + Float(i) * 2.4)
                p.feet[i] = mix(p.feet[i], Point3(side * 19, 9 + up, 21), w)
                p.knees[i] = mix(p.knees[i], Point3(side * 23, 11 + up * 0.4, 8), w)
                p.hands[i] = mix(p.hands[i], Point3(side * 20, 15 + up, 23), w)
            }
        case .stand: break
        }
    }

    // MARK: Doing things

    private func perform(_ p: inout BabyPose) {
        let t = actTime
        func wave(_ seconds: Float, _ late: Float = 0) -> Float { sin((t / seconds - late) * 2 * .pi) }
        switch (posture, act) {
        case (.stand, _):
            // It's a long way down.
            let a = 0.45 + 0.55 * ramp(t, 0, 1.7), sway = (5 * wave(1.25) + 2.2 * wave(0.6, 0.2)) * a, bow = (3.4 * wave(1.6, 0.3) + 1.5 * wave(0.5)) * a
            p.roll += sway; p.tip += bow
            p.tilt -= sway * 0.9; p.nod -= bow * 0.8
            p.rump.x -= sway * 0.35; p.rump.z -= bow * 0.4; p.belly.x -= sway * 0.2
            p.rump.y -= 1.2 * abs(wave(0.6)) * a; p.belly.y -= 0.7 * abs(wave(0.6)) * a
            p.hands.left.y += sway * 1.5 + 2 * wave(0.45) * a; p.hands.right.y -= sway * 1.5 + 2 * wave(0.45, 0.4) * a
            p.hands.left.z += bow; p.hands.right.z += bow
            p.open = Each(0.7)
        case (.crawl, _):
            // Nowhere to go yet, so it only gets ready.
            guard !walk.isWalking, next == nil else { break }
            let go = wave(1.05) * ramp(t, 0.2, 0.8)
            for b in p.beads { p[keyPath: b].z += 3.4 * go }
            p.head.z += 4 * go; p.head.y += abs(go); p.nod -= 3 * go
        case (.lie, _):
            // A dream goes through it now and then, down to the bare foot.
            let dream = window(t.truncatingRemainder(dividingBy: 7.3), 4.6, 5.5, rise: 0.15, fall: 0.4) * wave(0.3)
            p.feet.right.y += 1.6 * dream; p.toes.right.x += 0.4 * dream; p.hands.right.y += 0.9 * dream
        case (_, .wave):
            let up = ramp(t, 0, 0.3), beat = max(0, t - 0.2) * 2 * .pi / 0.62, grasp = 0.5 - 0.5 * cos(beat)
            p.hands.right = mix(p.hands.right, Point3(37 + 2 * sin(beat), 46 + 1.5 * grasp, 10), up)
            p.open.right = up * grasp
            p.hands.left = mix(p.hands.left, Point3(-19, 20.5, 18), up)
            p.roll += 2.5 * up; p.tilt += (-5 + 1.5 * (grasp - 0.5)) * up
        case (_, .cheer):
            let up = ramp(t, 0, 0.28), a = t * 2 * .pi / 1.5, ha = wave(0.23) * up
            p.hands = mix(p.hands, Both(35, 50 + 1.3 * ha, 7), up)
            p.open = mix(p.open, Each(0.75), up)
            p.roll += 10 * sin(a) * up; p.tip -= (9 + 5 * cos(2 * a)) * up
            p.feet.left.y += (8 + 5 * sin(a)) * up; p.feet.right.y += (8 - 5 * sin(a)) * up
            p.knees.left.y += (4 + 2 * sin(a)) * up; p.knees.right.y += (4 - 2 * sin(a)) * up
            p.chest.y += 0.5 * ha; p.head.y += 0.9 * ha; p.nod += (2 * ha - 3) * up; p.tilt -= 7 * sin(a - 0.5) * up
        case (_, .dance):
            let on = ramp(t, 0, 0.3), a = t * .pi / 0.48, side = sin(a), up = abs(side), low = pow(1 - up, 3)
            p.hop += 5 * up * on
            p.squash += (0.04 * up - 0.06 * low) * on
            p.roll += 5 * side * on; p.tilt -= 6 * sin(a - 0.4) * on; p.nod += 4 * low * on
            p.hands = mix(p.hands, Both(34, 41 + 9 * cos(2 * a), 8), on)
            p.open = mix(p.open, Each(0.6), on)
            p.feet.left.y += 5 * max(0, sin(a - 0.5)) * on; p.feet.right.y += 5 * max(0, -sin(a - 0.5)) * on
            p.knees.left.y += 3 * max(0, sin(a - 0.4)) * on; p.knees.right.y += 3 * max(0, -sin(a - 0.4)) * on
        default:
            // Hands that have nothing to do lie on the knees, or hang in the air in case something comes.
            let r = rest.value
            p.hands = mix(p.hands, Both(19, 20.5, 18), r)
            p.hands.left.y += 1.3 * wave(2.3) * (1 - r); p.hands.right.y += 1.3 * wave(2.7, 0.3) * (1 - r)
            toy(&p)
        }
    }

    /// Over the edge of a cot.
    private func wriggle(_ p: inout BabyPose) {
        let a = time * 2 * .pi / 0.42
        p.waggle += 11 * sin(a); p.rump.x += 2 * sin(a)
        for (i, s) in [(0, 1), (1, -1)] as [(Int, Float)] {
            let up = max(0, sin(a) * s)
            p.feet[i].y += 8 * up; p.feet[i].z -= 5 * up; p.knees[i].y += 5 * up
        }
    }

    /// On its way: the bottom goes from side to side, the shoulders the other way, and the head counts along.
    private func crawl(_ p: inout BabyPose, _ k: Float) {
        let c = steps.phase * 2 * .pi, side = sin(c) * k, two = sin(2 * c + 0.6) * k
        p.rump.x += 4.4 * side; p.belly.x += 1.6 * side; p.chest.x -= 1.3 * side; p.neck.x -= 1.5 * side
        p.rump.y += 1.5 * two; p.chest.y -= 0.7 * two; p.neck.y -= 0.8 * two
        p.waggle += 16 * side; p.twist -= 6 * side
        p.head.x -= 1.2 * side; p.head.y -= 1 * two; p.nod += 2.4 * two; p.tilt += 3.5 * side
        // Into the turn, the head first.
        let bend = min(1, max(-1, walk.turning / 260)) * k
        p.rump.x -= 4 * bend; p.neck.x += 3 * bend; p.head.x += 5 * bend; p.turn += 10 * bend
    }

    /// What belongs to every moment, whatever it's doing.
    private func always(_ p: inout BabyPose, _ dt: Float, busy: Float) {
        let asleep = act == .sleep && plan.isEmpty, sits = posture == .sit && plan.isEmpty, still: Float = sits && [.idle, .sit, .wave].contains(act) ? 1 : 0
        breath.seconds = asleep ? 3.4 : 2.7 - 0.9 * busy
        let air = breath.move(dt) - 0.4
        breathing = air + 0.4
        (lying, yawn) = (p.lie, p.yawn)
        if yawn > 0, act == .sleep { p.hands.right.y += 1.1 * yawn * sin(time * 11) }
        p.belly.deep += air * 1.3; p.belly.wide += air * 0.7; p.chest.deep += air * 0.9; p.chest.y += air * 0.4; p.head.y += air * 0.5

        // It sways, and whatever it does sets it rocking.
        if shift.comes(dt) {
            lean = shift.roll(-5.5...5.5)
            if shift.roll(0...1) < 0.45 { restGoal = 1 - restGoal }
        }
        rest.follow(restGoal, halfLife: 0.24, dt)
        let t = time * 2 * .pi
        // Whatever it looks at, it wants to have.
        var near = V2.zero
        if case .point = interest { near = V2(sin(aim.value.x.radians) * 5, cos(aim.value.x.radians) * 3) }
        rock.swing((V2(lean + 2.2 * sin(t / 3.5), 1.8 * sin(t / 4.7 + 1)) + near) * still, rate: 1.1, damping: 0.3, dt)
        p.roll += rock.value.x; p.tip += rock.value.y
        p.tilt -= rock.value.x * 0.6; p.nod -= rock.value.y * 0.5

        // Whoever turns on the bottom takes the feet off the floor.
        kick.swing(sits ? min(1, abs(walk.turning) / 140) * 9 : 0, rate: 2.6, damping: 0.5, dt)
        let up = max(0, kick.value)
        if posture == .sit { p.feet.left.y += up; p.feet.right.y += up; p.knees.left.y += up * 0.6; p.knees.right.y += up * 0.6 }

        // Head
        let busyHands = habit.map { $0.what == .hands || $0.what == .toes } ?? false
        let free: Float = asleep || posture == .lie ? 0 : busyHands || climbs ? 0.25 : act == .cheer || act == .dance ? 0.35 : posture == .stand ? 0.5 : 1
        let glance = glances.move(dt), heading = walk.heading
        var to = V3(min(52, max(-52, -wrapped(heading) * 0.55)), 0, 0) + glance * (1 - 0.5 * busy)
        switch interest {
        case .nothing: break
        case .us: to = V3(min(72, max(-72, -wrapped(heading))), -1, glance.z)
        case let .point(q):
            let g = gaze(from: V3(0, p.head.y + 14, 0), to: q)
            to = V3(min(72, max(-72, wrapped(g.turn - heading))), min(20, max(-26, g.nod)), glance.z)
        }
        to.x += min(40, max(-40, walk.lead * 0.7))
        to *= free
        let off = to - aim.value
        aim.swing(to, rate: 1.5, damping: 0.62, dt)
        p.turn += aim.value.x * 0.85; p.twist += aim.value.x * 0.25
        p.nod += aim.value.y; p.tilt += aim.value.z
        p.look += Point3(min(1.8, max(-1.8, off.x * 0.06)), min(1.2, max(-1.2, -off.y * 0.07)), 0)

        squash.swing(0, rate: 3.6, damping: 0.36, dt)
        p.squash += squash.value * (1 - p.lie)
    }

    /// Faces are drawn, so eyes change behind a blink, and a mouth closes before it opens as another one.
    private func express(_ dt: Float) {
        let asleep = act == .sleep && lying > 0.2
        var goal = Self.face(mood ?? feeling?.mood ?? ((act == .sleep ? asleep : plan.isEmpty) ? Self.mood(act) : .calm))
        if asleep, mood == nil { goal.mouth = .round }
        if yawn > 0.3 { (goal.eyes, goal.mouth) = (.shut, .round) }
        if let h = habit, mood == nil { if h.what == .clap { goal = Self.face(.love) } else if h.what != .toes { goal.mouth = .round } }
        if goal.eyes != faceGoal.eyes { faceGoal.eyes = goal.eyes; swap.eyes = 0 }
        if goal.mouth != faceGoal.mouth { faceGoal.mouth = goal.mouth; swap.mouth = 0 }
        swap.eyes = min(1, swap.eyes + dt / 0.17)
        swap.mouth = min(1, swap.mouth + dt / 0.14)
        if swap.eyes >= 0.45 { face.eyes = faceGoal.eyes }
        if swap.mouth >= 0.45 { face.mouth = faceGoal.mouth }
        func open(_ u: Float) -> Float { u >= 1 ? 1 : u < 0.45 ? 1 - u / 0.45 : (u - 0.45) / 0.55 }
        let dreams = habit.map { $0.what == .thumb ? 0.3 * window($0.t, 0.6, 5, rise: 0.6, fall: 0.4) : 0 } ?? 0
        face.lids = min(blink.move(dt), open(swap.eyes), 1 - dreams)
        let laughs = act == .cheer && plan.isEmpty ? 0.2 * sin(actTime * 2 * .pi / 0.23) : 0
        face.lips = (0.25 + 0.75 * open(swap.mouth)) * (1 + laughs + 0.7 * yawn)
    }
}

extension BabyLife {
    /// Where to look to see only head and shoulders, and where to see all of it, in units of a grown-up.
    public static let bust = CGRect(x: -38, y: 10, width: 76, height: 76), whole = CGRect(x: -46, y: -10, width: 92, height: 98)
}
