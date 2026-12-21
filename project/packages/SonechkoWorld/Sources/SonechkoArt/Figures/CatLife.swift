import Foundation
import HearthFigure
import HearthPuppet
import simd

/// Something between 0 and 1 that comes, stays and goes softly.
func window(_ t: Float, _ from: Float, _ to: Float, rise: Float = 0.25, fall: Float = 0.25) -> Float { ramp(t, from, from + rise) * (1 - ramp(t, to - fall, to)) }

/// How the cat lives: one clock each for breath, eyes, ears, head and tail, paws that stay where they stand, and no pose that ever jumps.
public final class CatLife: Puppet {
    public enum Interest: Sendable { case nothing, us, point(V3) }
    private enum Jump { case gather(Float), fly(Float, from: V2, low: Float), land(Float) }

    public let figure: CatFigure
    public var cutouts: [Cutout] { figure.cutouts }
    public let size: Float = 1
    public var place: V2 { walk.at }
    public var heading: Float { walk.heading }
    public private(set) var height: Float = 0
    public private(set) var act = CatAct.sit
    /// Spine, head, paws and tail. Spine, head and the root of the tail as the body sees them, without its turn; paws and the rest of the tail as the floor sees them.
    public private(set) var joints: [V3] = []
    /// How far each paw on the floor moved since the last frame, in figure units.
    public private(set) var slides: [Float] = []
    /// In the air or on furniture.
    public var isUp: Bool { if case .fly = jump { true } else { height > 1 } }
    /// What the cat looks at. A point is in figure units, seen from where the cat is.
    public var interest = Interest.nothing
    /// A finger that strokes the cat, as a point in figure units seen from where the cat is.
    public var finger: V3?

    private var walk = Walk(pace: 104, nimble: 0.08, spin: 640), steps = Steps(), carry = Carry<CatPose>()
    private var base = CatPose.sit, plan: [(pose: CatPose, seconds: Float, halfLife: Float)] = []
    private var planTime: Float = 0, actTime: Float = 0, time: Float = 0
    private var cut: Float?
    private var next: CatAct?, leap: (to: V2, height: Float)?, jump: Jump?
    private var hold = [Spring<Float>](repeating: Spring(0), count: 4), grips = [Handover<Bool>](repeating: Handover(), count: 4)

    private var blink: Blink, glances: Glances, flick: Now, mood: Now, fond: Now, dice: Dice
    private var breath = Breath(3.4), aim = V3.zero, ears = (Spring<Float>(0), Spring<Float>(0)), tail = Chain(), tailTurn: Float = 0, tailMood: Float = 1, tailBack = false
    private var bounce = Spring<Float>(33), squash = Spring<Float>(0), petted: Float = 0, stroke = V3.zero, thanks: Float?
    /// Whether the head was behind the body in the last picture, as it is when the cat turns its back to us.
    public private(set) var headBehind = false

    public init(_ look: CatLook, seed: Int = 1) {
        figure = CatFigure(look)
        // A slow blink means something, so it's rare by itself. It comes when the cat looks at us, or has just been stroked.
        blink = Blink(seed, gaps: 2.2...6, slow: 0.05)
        glances = Glances(seed + 1, gaps: 0.9...3.4, range: V3(38, 9, 7))
        flick = Now(seed + 2, gaps: 2.2...7)
        mood = Now(seed + 3, gaps: 4...9)
        dice = Dice(seed + 4)
        fond = Now(seed + 5, gaps: 3.5...9)
    }

    // MARK: What it can be asked to do

    /// Is there at once, without getting up and walking.
    public func settle(at p: V2, height: Float = 0, heading: Float = 0, _ act: CatAct = .sit) {
        walk = Walk(at: p, heading: heading, pace: walk.pace, nimble: walk.nimble, spin: walk.spin)
        self.height = height
        (plan, next, leap, jump, cut) = ([], nil, nil, nil, nil)
        self.act = act
        actTime = 0
        base = posture(act)
        carry = Carry()
        steps = Steps()
        grips = grips.map { _ in Handover() }
        footprints = Footprints()
        bend = 0
        tail = Chain()
        bounce = Spring(base.back.y)
        headBehind = false
        tailBack = wrapped(heading) > -132
        tailTurn = tailGoal(wrapped(heading))
    }

    /// Does this here, after getting up or lying down as it needs to.
    public func begin(_ act: CatAct) {
        guard act != self.act || walk.isWalking else { return }
        walk.stop()
        next = nil
        change(to: act)
    }

    /// Walks there, or runs. `heading` is how it stands in the end.
    public func go(to p: V2, via: [V2] = [], run: Bool = false, heading: Float? = nil, then act: CatAct = .sit) {
        if self.act != .walk { change(to: .walk) }
        walk.pace = run ? 430 : 104
        walk.go(via + [p], facing: heading)
        next = act
    }

    public func turn(to heading: Float) { walk.facing = heading }

    /// Crouches, jumps and lands there, at this height above the floor.
    public func jump(to p: V2, height: Float, heading: Float? = nil, then act: CatAct = .sit) {
        leap = (p, height)
        walk.stop()
        walk.facing = atan2(p.x - walk.at.x, p.y - walk.at.y).degrees
        jump = .gather(0)
        next = act
        landing = heading
        if act != .walk { self.act = .walk }
        plan = []
        base = .crouch
        cut = 0.1
    }
    private var landing: Float?

    /// Goes along with whatever it lies on, like a lap. Call it every frame, and the jump on it goes there too.
    public func ride(at p: V2, height: Float) {
        guard jump == nil else {
            if leap != nil { leap = (p, height) }
            return
        }
        steps.carry(p - walk.at)
        walk.at = p
        self.height = height
    }

    /// A slow blink says the cat likes you.
    public func blinkSlowly() { blink.blink(slowly: true) }

    // MARK: Postures

    private func posture(_ act: CatAct) -> CatPose {
        switch act {
        case .sit, .wash, .bat: .sit
        case .walk, .stretch: .stand
        // Rolled up towards us, so the face can be seen.
        case .sleep: (walk.facing ?? walk.heading) > 0 ? .curl.mirrored : .curl
        case .knead: .sphinx
        case .loaf: .loaf
        }
    }

    /// The way from one posture to another goes through others, the hind end and the front one after the other.
    private func change(to act: CatAct) {
        // It lies down with its side to us.
        if act == .sleep { walk.facing = wrapped(walk.facing ?? walk.heading) > 0 ? 80 : -80 }
        let from = self.act, goal = posture(act)
        self.act = act
        actTime = 0
        var way: [(CatPose, Float, Float)] = []
        let wasLow = [.sleep, .loaf, .knead].contains(from), isLow = [.sleep, .loaf, .knead].contains(act)
        if from == .sleep {
            way.append((.sphinx.with { $0.lids = 0.4; $0.head.y -= 4 }, 0.55, 0.17))
            if act != .loaf, act != .knead {
                way.append((.joined(front: .sphinx.with { $0.head.y += 3 }, hind: .bow), 0.22, 0.12))
                way.append((.bow.with { $0.yawn = 1 }, 1.15, 0.16))
                if act == .stretch { actTime = 1.6 }
            }
        }
        if isLow, !wasLow {
            way.append((.joined(front: .sphinx, hind: posture(from)), 0.16, 0.12))
            way.append((.sphinx, act == .sleep ? 0.34 : 0.2, 0.14))
        } else if wasLow, from != .sleep {
            way.append((.joined(front: goal == .sit ? .sit : .stand, hind: base), 0.14, 0.12))
        } else if goal == .sit, from == .walk || from == .stretch || from == .sleep {
            way.append((.joined(front: .stand.with { $0.chest.y += 3; $0.head.y += 5; $0.head.z -= 6 }, hind: .sit), 0.14, 0.12))
        } else if goal == .stand, from != .sleep {
            way.append((.joined(front: .sit.with { $0.chest.z += 6; $0.head.z += 10; $0.head.y -= 6 }, hind: .stand), 0.12, 0.1))
        }
        plan = way
        planTime = 0
        show(plan.first?.0 ?? goal, plan.first?.2 ?? 0.13)
    }

    private func show(_ pose: CatPose, _ halfLife: Float) {
        base = pose
        cut = halfLife
    }

    private func advance(_ dt: Float) {
        guard !plan.isEmpty else { return }
        planTime += dt
        guard planTime >= plan[0].seconds else { return }
        planTime = 0
        plan.removeFirst()
        if let p = plan.first { show(p.pose, p.halfLife) } else { show(posture(act), act == .sleep ? 0.2 : 0.13); actTime = act == .stretch ? actTime : 0 }
    }

    private var footprints = Footprints(), bend: Float = 0, there = V3.zero

    // MARK: One moment

    public func live(_ dt: Float) -> [Solid] {
        time += dt
        advance(dt)
        if plan.isEmpty { actTime += dt }
        var held = [false, false, false, false]
        fly(dt, &held)
        // On the way it turns back on the spot. Sitting, it shuffles round more calmly.
        walk.spin = walk.isWalking ? 950 : 640
        if jump == nil, walk.move(dt), let act = next {
            next = nil
            change(to: act)
        }

        var p = base
        if plan.isEmpty, jump == nil { perform(&p, &held) }
        let speed = walk.speed, gait = Self.gait(speed), running = ramp(speed, 190, 300), k = min(1, speed / 60)
        bend = glide(bend, to: min(1, max(-1, walk.turning / 420)) * k, halfLife: 0.05, dt)
        if speed > 1 { stride(&p, k, running) }
        if let halfLife = cut { carry.change(to: p, halfLife: halfLife); cut = nil }
        p = carry.smooth(p, dt)

        rest(&p, dt, busy: k)
        let root = Frame().turned(walk.heading).turned(nod: -p.pitch, tilt: -7 * bend, about: V3(0, 22, 0))

        // A sitting cat shows a hind paw at its side.
        let side = ramp(p.chest.y - p.rump.y, 12, 26) * pow(sin(walk.heading.radians), 2)
        p.backLeft.z += 8 * side; p.backRight.z += 8 * side

        // Paws. A paw that stands further from its shoulder or hip than the pose wants steps at once, and a leg that can't reach any further takes its paw along.
        // When the body has gone far from where the paws stand, all four catch up at once.
        let turn = Frame().turned(walk.heading), spots = p.paws, at = spots.map { s -> V2 in let v = turn.axes * V3(s.x, 0, s.z); return walk.at + V2(v.x, v.z) }
        let hips = (0..<4).map { CatFigure.hip($0, p, root) }, long = 2 * CatFigure.bone, most = long * CatFigure.stretch, still = jump != nil || walk.speed <= 6
        let strained = steps.feet.count < 4 ? [] : (0..<4).map { i -> Bool in
            let foot = Ground.spot(steps.feet[i].at - walk.at) + V3(0, 4.8, 0), rest = Ground.spot(at[i] - walk.at) + V3(0, 4.8, 0)
            let far = still && simd_distance(steps.feet[i].at, at[i]) > gait.stride * 0.5
            return steps.feet[i].swing == nil && (far || simd_distance(foot, hips[i]) > (walk.speed > 6 ? most : 1.05 * max(long, simd_distance(rest, hips[i]))))
        }
        steps.move(at, way: jump == nil ? walk.way : .zero, left: walk.left, gait: gait, held: held, strained: strained, dt)
        let paws = (0..<4).map { i -> V3 in
            hold[i].follow(held[i] ? 1 : 0, halfLife: 0.035, dt)
            let foot = steps.feet[i], floor = Ground.spot(foot.at - walk.at, lift: foot.lift) + V3(0, 3.8, 0)
            let paw = grips[i].follow(held[i] ? root(spots[i].v) : floor, on: held[i], dt), off = paw + V3(0, 1, 0) - hips[i], far = simd_length(off)
            return far > most ? hips[i] + off * (most / far) - V3(0, 1, 0) : paw
        }

        // Tail
        let here = V3(walk.at.x, height, walk.at.y)
        let line = tail.follow(wag(p, dt).map { root($0.v) + here }, along: here - there, dt).map { $0 - here }
        there = here

        // The body and the root of the tail are seen from the body, so that turning round doesn't count. Paws are seen from the floor they stand on,
        // and the rest of the tail from where it trails behind.
        joints = (p.beads.map { root(p[keyPath: $0].x, p[keyPath: $0].y, p[keyPath: $0].z) } + [root(p.head.v)]).map { turn.local($0) } + paws + [turn.local(line[0])] + line.dropFirst()
        slides = footprints.slides(zip(paws, steps.feet).enumerated().map { i, paw in paw.1.swing == nil && hold[i].value < 0.01 ? walk.at + V2(paw.0.x, paw.0.z) : nil })
        return figure.solids(p, root, paws: paws, free: hold.map(\.value), tail: line, behind: &headBehind, view: Frame.rotation(0, nod: 12)).squashed(p.squash)
    }

    /// Forward, then back one leg after the other.
    private static let stretching = Keys<CatPose>([(0, .stand), (0.6, .bow.with { $0.yawn = 0.2 }), (0.95, .bow.with { $0.chest.y -= 1.5; $0.yawn = 1 }), (1.55, .bow.with { $0.rump.y += 1.5; $0.yawn = 0.9 }), (2.15, .stand), (2.75, .lunge), (3.25, .lunge.with { $0.chest.z += 2 }), (3.8, .stand), (6.5, .stand)])

    static func gait(_ speed: Float) -> Gait {
        speed > 230 ? Gait(stride: 150, stance: 0.36, lift: 9, beats: [0.52, 0.44, 0.08, 0], shuffle: 0.14)
            : speed > 140 ? Gait(stride: 76, stance: 0.48, lift: 6.5, beats: [0, 0.5, 0.5, 0], shuffle: 0.14)
            : Gait(stride: 56, stance: 0.62, lift: 5.5, beats: [0.75, 0.25, 0, 0.5], shuffle: 0.15)
    }

    /// The body on its way: shoulders and hips take turns, the head stays calm, the spine bends into the turn.
    private func stride(_ p: inout CatPose, _ k: Float, _ running: Float) {
        let c = steps.phase * 2 * .pi, slow = 1 - running
        p.rump.y += sin(2 * c) * 0.9 * k * slow
        p.chest.y += sin(2 * c + 1.9) * 0.9 * k * slow
        p.rump.x += sin(c) * 1.3 * k * slow
        p.chest.x -= sin(c + 0.6) * 0.9 * k * slow
        p.head.y += sin(2 * c + 2.6) * 0.5 * k
        p.head.z += sin(2 * c + 1.2) * 0.9 * k * slow
        if running > 0 {
            // Gathers and stretches out like a spring.
            let f = sin(c + 0.5) * running
            p.rump.z += 7 * f
            p.rump.y -= 2 * f
            p.loin.y += 1.5 * f
            p.back.y += 2.5 * f
            p.chest.z -= 3 * f
            p.head.y -= 3 * running
            p.head.z += 2 * running
            p.pitch += cos(c + 0.2) * 5 * running
            p.earLeft.fold += 0.4 * running
            p.earRight.fold += 0.4 * running
            // The tail streams behind, but its root goes with the hips.
            let root = p.tail[0], leap = CatPose.leap.tail
            for i in 0..<4 { p.tail[i] = mix(p.tail[i], leap[i] - leap[0] + root, 0.75 * running) + Point3(0, -2, 7) * (f * (1 - Float(i) / 4)) }
        }
        p.rump.x -= 5 * bend
        p.chest.x += 2.5 * bend
        p.neck.x += 5 * bend
        p.head.x += 8 * bend
        p.turn += 12 * bend
    }

    /// What belongs to every moment, whatever the cat is doing.
    private func rest(_ p: inout CatPose, _ dt: Float, busy: Float) {
        let asleep = act == .sleep && plan.isEmpty
        breath.seconds = asleep ? 4.2 : 3.1 - busy
        let air = breath.move(dt) - 0.4, deep: Float = asleep ? 1.35 : 0.8
        p.back.deep += air * deep; p.back.wide += air * deep * 0.7
        p.loin.deep += air * deep * 1.1; p.loin.wide += air * deep * 0.8
        p.chest.deep += air * deep * 0.6
        p.back.y += air * deep * 0.5
        p.head.y += air * deep * 0.45

        // Head: looks round, at us or at something, quickly at first and then softly.
        let free: Float = asleep ? 0 : act == .stretch || jump != nil ? 0.15 : act == .wash ? 0.25 : act == .knead ? 0.3 : 1
        let glance = glances.move(dt), heading = walk.heading
        // It likes to keep an eye on us.
        var wish = V3(min(62, max(-62, -wrapped(heading) * 0.85)) * (1 - 0.68 * busy), 0, 0) + glance * (1 - 0.6 * busy)
        switch interest {
        case .nothing: break
        case .us: wish = V3(min(85, max(-85, -wrapped(heading))), -2, 0)
        case let .point(q):
            let g = gaze(from: Frame().turned(heading)(p.head.v), to: q)
            wish = V3(min(85, max(-85, wrapped(g.turn - heading))), min(35, max(-35, g.nod)), 0)
        }
        wish.x += min(50, max(-50, walk.lead * 0.8))
        wish *= free
        let to = finger, close: Float = to == nil ? 0 : 1
        petted = glide(petted, to: close, halfLife: to == nil ? 0.16 : 0.07, dt)
        if let to { stroke = glide(stroke, to: Frame().turned(heading).axes.transpose * to - p.head.v, halfLife: 0.06, dt) }
        wish += (V3(min(26, max(-26, stroke.x * 1.1)), -6, min(11, max(-11, stroke.x * 0.5))) - wish) * petted
        let off = wish - aim
        aim = glide(aim, to: wish, halfLife: 0.1, dt)
        p.turn += aim.x
        p.nod += aim.y
        p.tilt += aim.z
        p.head.x += sin(aim.x.radians) * 3.5
        p.head.z += (cos(aim.x.radians) - 1) * 2.5
        if p.lids > 0.4 { p.look += Point3(min(1.4, max(-1.4, off.x * 0.05)), min(1, max(-1, -off.y * 0.06)), 0) }

        // Leans into the finger and purrs.
        if petted > 0.01 {
            let purr = sin(time * 2 * .pi * 23) * 0.22 * petted, side = min(1, max(-1, stroke.x / 14))
            p.head.x += side * 3 * petted + purr
            p.head.y += 2.2 * petted
            p.chest.x += side * 1.6 * petted + purr
            p.neck.x += side * 2.4 * petted + purr
            p.earLeft.fold += 0.55 * petted; p.earRight.fold += 0.55 * petted
            p.earLeft.turn += 12 * petted; p.earRight.turn += 12 * petted
        }

        // Eyes: a slow blink at us now and then while it looks our way, and one more when the stroking stops and the eyes are open again.
        if case .us = interest, fond.comes(dt) { blink.blink(slowly: true) }
        if finger != nil { thanks = 0.75 } else if let t = thanks {
            thanks = t > dt ? t - dt : nil
            if thanks == nil { blink.blink(slowly: true) }
        }
        var lids = blink.move(dt)
        lids = min(lids, 1 - ramp(petted, 0.35, 0.8))
        p.lids = min(p.lids, lids)

        // Ears: one flicks by itself.
        if flick.comes(dt) { if flick.roll(0...1) < 0.5 { ears.0.speed += 900 } else { ears.1.speed += 900 } }
        ears.0.swing(0, rate: 4.5, damping: 0.45, dt)
        ears.1.swing(0, rate: 4.5, damping: 0.45, dt)
        p.earLeft.turn += ears.0.value; p.earRight.turn += ears.1.value
        p.earLeft.fold += abs(ears.0.value) * 0.008; p.earRight.fold += abs(ears.1.value) * 0.008

        // Weight: the body swings a little past where it wants to be.
        bounce.swing(p.back.y, rate: 3, damping: 0.5, dt)
        let drop = min(4, max(-4, bounce.value - p.back.y)) * 0.55
        for b in p.beads { p[keyPath: b].y += drop }
        p.head.y += drop
        squash.swing(0, rate: 4, damping: 0.42, dt)
        p.squash += squash.value
    }

    /// How far a sitting tail is swung round from beside the cat towards its back. Turned a little towards us, it comes forward and can be seen.
    private func tailGoal(_ h: Float) -> Float {
        h >= 0 ? (h <= 90 ? mix(-0.5 * h, 180 - h, ramp(h, 52, 80)) : 180 - h) : (h > -90 ? -h : tailBack ? 90 : 0)
    }

    /// The tail has a mood of its own.
    private func wag(_ p: CatPose, _ dt: Float) -> [Point3] {
        var line = p.tail
        let sitting = ramp(p.chest.y - p.rump.y, 12, 26), up = ramp(p.tail3.y, 40, 62) * (1 - sitting)
        // A sitting cat lays its tail out to our right or our left, never towards us: beside it while it faces us, behind it in profile.
        // With its back half turned to us there is no good side, so the tail swishes across once, quickly, and stays there.
        let h = wrapped(walk.heading)
        if h > -125 { tailBack = true } else if h < -140 { tailBack = false }
        tailTurn = glide(tailTurn, to: tailGoal(h), halfLife: 0.18, dt)
        if sitting > 0 {
            let f = Frame(V3(0, 0, -9)).turned(tailTurn * sitting)
            for i in line.indices { line[i] = Point3(f(line[i].v - V3(0, 0, -9))) }
        }
        if mood.comes(dt) { tailMood = mood.roll(0.4...1.8) }
        // Asleep it hardly moves, and a loaf only twitches the tip of the tail that lies beside it.
        let asleep: Float = act == .sleep ? 0.12 : act == .loaf ? 0.35 : 1, beat = time * 2 * .pi / 2.5 + 1.6
        let side = V3(1, 0.1, 0) * (1 - sitting) + simd_normalize(V3(0.8, 0.35, 0.3)) * sitting
        for i in 1..<4 {
            let k = Float(i) / 3, wave = sin(beat - k * 1.5) + 0.35 * sin(beat * 2.3 - k * 2)
            line[i] = line[i] + Point3(side * (wave * k * k * (4.2 + 2.5 * up) * tailMood * asleep))
        }
        return line
    }

    // MARK: Jumping

    private func fly(_ dt: Float, _ held: inout [Bool]) {
        guard let jump, let leap else { return }
        switch jump {
        case let .gather(t):
            walk.move(dt)
            base = .crouch.with {
                // A wiggle before it goes.
                $0.rump.x = sin(t * 2 * .pi * 5) * 2.4 * window(t, 0.14, 0.4, rise: 0.08, fall: 0.06)
                $0.rump.y -= 3 * ramp(t, 0.1, 0.34)
                $0.nod -= 16 * ramp(t, 0, 0.15) * (leap.height > height ? 1 : -0.6)
            }
            if t + dt < 0.42 { self.jump = .gather(t + dt) } else {
                // It leaves the floor in this very frame, so the blend begins with the pose it really has in the air.
                self.jump = .fly(0, from: walk.at, low: height)
                cut = 0.07
                fly(dt, &held)
            }
        case let .fly(t, from, low):
            let far = simd_distance(from, leap.to), long = 0.34 + far * 0.0011, u = min(1, (t + dt) / long)
            let arc = 9 + abs(leap.height - low) * 0.32, before = height
            walk.at = mix(from, leap.to, u)
            height = low + (leap.height - low) * u + arc * 4 * u * (1 - u)
            let rise = (height - before) / max(0.001, dt) / max(60, far / long)
            base = .leap.with {
                $0.pitch = min(38, max(-34, atan(rise).degrees * 0.75))
                // Tucks the paws on the way and reaches for the ground at the end.
                let tuck = window(u, 0.12, 0.72, rise: 0.25, fall: 0.3), reach = ramp(u, 0.55, 1)
                $0.paws = $0.paws.enumerated().map { i, s in
                    let front = i < 2
                    var q = mix(s, Point3(s.x, front ? 15 : 14, front ? 26 : -14), tuck)
                    if front { q.y -= 10 * reach; q.z -= 8 * reach } else { q = mix(q, Point3(s.x * 1.4, 9, -10), reach) }
                    return q
                }
            }
            held = [true, true, true, true]
            if u < 1 { self.jump = .fly(t + dt, from: from, low: low) } else {
                height = leap.height
                self.jump = .land(0)
                squash.speed -= 1.7
                bounce.speed -= 60
                base = .crouch
                cut = 0.07
            }
        case let .land(t):
            if t + dt < 0.26 { self.jump = .land(t + dt) } else {
                self.jump = nil
                self.leap = nil
                walk.facing = landing ?? walk.heading
                let act = next ?? .sit
                next = nil
                self.act = .walk
                change(to: act)
            }
        }
    }

    // MARK: Doing things

    private func perform(_ p: inout CatPose, _ held: inout [Bool]) {
        let t = actTime
        switch act {
        case .sit, .walk, .sleep: break
        case .loaf:
            // Dozes off now and then.
            p.lids = min(p.lids, 1 - window(t.truncatingRemainder(dividingBy: 9), 4.5, 8, rise: 0.7, fall: 0.5))
        case .wash:
            let long: Float = 5.4, u = t.truncatingRemainder(dividingBy: long), left = Int(t / long) % 2 == 1, s: Float = left ? 1 : -1
            let up = window(u, 0.05, long - 0.5, rise: 0.35, fall: 0.35), lick = window(u, 0.3, 2.3), rub = window(u, 2.3, 4.7, rise: 0.3, fall: 0.3)
            let tongue = sin(u * 2 * .pi / 0.42), stroke = (u - 2.3) / 0.78, round = stroke * 2 * .pi
            p.lids = min(p.lids, 1 - 0.9 * window(u, 0.5, long - 0.7))
            p.nod += lick * (15 + 4 * tongue) + rub * (9 - 5 * cos(round))
            p.head.y -= lick * (4.5 - 0.8 * tongue) + rub * 3
            p.turn += s * (lick * 8 + rub * (2 + 10 * sin(round)))
            p.tilt += s * (lick * 4 + rub * (13 - 6 * cos(round)))
            p.chest.x += s * 1.2 * up
            let mouth = Point3(s * 5, 45 + 1.6 * tongue, 30), ear = Point3(s * (17 - 5 * cos(round)), 58 - 11 * cos(round), 25 - 5 * sin(round))
            let paw = mouth * (lick + (1 - lick) * (1 - rub)) + ear * rub * (1 - lick)
            let rest = p.paws[left ? 0 : 1]
            p.paws[left ? 0 : 1] = mix(rest, paw * (1 / max(0.001, lick + (1 - lick))), up)
            if left { p.earLeft.fold += rub * 0.6 * max(0, sin(round)) } else { p.earRight.fold += rub * 0.6 * max(0, sin(round)) }
            held[left ? 0 : 1] = up > 0.02
        case .knead:
            p.lids = 0
            p.head.y += 4; p.chest.y += 2.5; p.neck.y += 3
            for i in 0..<2 {
                let a = t * 2 * .pi / 1.25 + Float(i) * .pi, press = sin(a), lift = max(0, press)
                p.paws[i].y += lift * 5
                p.paws[i].z += cos(a) * 2.6 - 4
                held[i] = true
            }
            let push = sin(t * 2 * .pi / 1.25)
            p.chest.x -= push * 1.3; p.neck.x -= push * 1.5; p.head.x -= push * 1.2
            p.head.y += abs(push) * 0.9
            p.tilt += push * 2.4
            p.earLeft.turn += 6; p.earRight.turn += 6
        case .bat:
            let long: Float = 3.1, u = t.truncatingRemainder(dividingBy: long), flip: Float = Int(t / long) % 2 == 1 ? 1 : -1
            p.chest.z += 2; p.head.z += 3; p.head.y -= 2; p.nod += 5
            p.tilt += flip * (6 * window(u, 1.9, 2.9, rise: 0.15) - 4 * window(u, 0, 0.5))
            p.turn -= 10
            for (k, start) in [0.4, 0.86, 1.5].enumerated() as EnumeratedSequence<[Float]> {
                let left = (k == 2) != (flip > 0), i = left ? 0 : 1, s: Float = left ? 1 : -1, v = u - start
                guard v > -0.02, v < 0.62 else { continue }
                let raise = window(v, 0, 0.62, rise: 0.18, fall: 0.3), hit = window(v, 0.17, 0.42, rise: 0.09, fall: 0.17)
                p.paws[i] = mix(p.paws[i], Point3(s * 19, 47, 15) + Point3(s * 17, -9, 12) * hit, raise)
                p.chest.x -= s * 1.6 * raise; p.rump.x += s * 1 * raise; p.head.x += s * 2 * hit; p.turn += s * 12 * raise; p.tilt += s * 5 * hit
                p.chest.z += 3 * hit; p.head.z += 2 * hit; p.nod += 5 * hit
                held[i] = raise > 0.02
            }
        case .stretch:
            let u = t < 6.5 ? t : (t - 6.5).truncatingRemainder(dividingBy: 6.5)
            let pose = Self.stretching.pose(at: u)
            p = pose
            p.rump.x += sin(u * 2 * .pi * 11) * 0.25 * window(u, 0.9, 1.6)
        }
    }
}

extension FigureNode {
    /// Keeps a cat on the lap of somebody who sits. Call it every frame, after both have lived. False when there's no lap any more.
    @discardableResult
    public func ride(on person: FigureNode) -> Bool {
        guard let cat = puppet as? CatLife, let life = person.puppet as? any Somebody, let lap = life.lap else { return false }
        let k = Float(person.unit / unit)
        cat.ride(at: (life.place + V2(lap.x, 0)) * k, height: (life.height + lap.y) * k)
        zPosition = person.zPosition + 0.05
        return true
    }
}
