import Foundation
import simd

/// How the feet take turns. One cycle is one step with every foot.
public struct Gait: Sendable {
    /// The way covered in one cycle.
    public var stride: Float
    /// The part of a cycle a foot stands.
    public var stance: Float
    public var lift: Float
    /// When in the cycle each foot lands.
    public var beats: [Float]
    /// Seconds for a small step to the side, when nobody is walking.
    public var shuffle: Float

    public init(stride: Float, stance: Float, lift: Float, beats: [Float], shuffle: Float = 0.2) {
        self.stride = stride
        self.stance = stance
        self.lift = lift
        self.beats = beats
        self.shuffle = shuffle
    }
}

/// Feet that stay where they stand. A foot only moves while it's in the air, so nothing can slide:
/// when walking it lands ahead of the body, and when the body turns or shifts, the feet step after it.
public struct Steps: Sendable {
    public struct Foot: Sendable {
        /// On the floor: x to the right, y towards us.
        public var at: V2
        public var lift: Float = 0
        /// How far it is through its step. Nothing while it stands.
        public var swing: Float?
        var high: Float = 1
    }
    public private(set) var feet: [Foot] = []
    public private(set) var phase: Float = 0
    /// How fast a foot may pass the body, in units a second.
    public var quick: Float = 340
    private var walking = false

    public init() {}

    private mutating func stand(_ rest: [V2]) { feet = rest.map { Foot(at: $0) } }

    /// - Parameters:
    ///   - rest: where each foot would stand under a body at rest.
    ///   - way: how the body moves over the floor, in units a second, and how far it still goes.
    ///   - held: feet that something else is using, like a paw being washed.
    ///   - strained: feet further from the body than their leg likes to reach. They step at once, whatever the others do.
    public mutating func move(_ rest: [V2], way: V2, left: Float = .infinity, gait: Gait, held: [Bool] = [], strained: [Bool] = [], _ dt: Float) {
        guard feet.count == rest.count else { return stand(rest) }
        let speed = simd_length(way), along = speed > 1 ? way / speed : .zero, goes = speed > 6
        if goes, !walking {
            // The foot that's furthest behind starts.
            let first = rest.indices.max { simd_dot(rest[$0] - feet[$0].at, along) < simd_dot(rest[$1] - feet[$1].at, along) } ?? 0
            phase = gait.stance - gait.beats[first] + 1
        }
        walking = goes
        phase = (phase + speed * dt / gait.stride).truncatingRemainder(dividingBy: 1)
        let reach = gait.stride * gait.stance / 2
        for i in feet.indices {
            if held.count > i, held[i] {
                feet[i] = Foot(at: rest[i])
                continue
            }
            let p = (phase + gait.beats[i]).truncatingRemainder(dividingBy: 1), off = rest[i] - feet[i].at, flies = p >= gait.stance
            if feet[i].swing == nil {
                // Four feet go in diagonal pairs. Two never leave the floor together, unless one of them can't reach any further.
                // However far the body has gone, a foot that's behind waits while a pair is in the air, so that two always carry the body.
                let others = feet.indices.contains { $0 != i && feet[$0].swing != nil && $0 + i != 3 }, up = feet.indices.filter { $0 != i && feet[$0].swing != nil }.count
                let late = goes && up < 2 && simd_dot(off, along) > reach * 1.3, strain = strained.count > i && strained[i]
                if goes ? (flies || late || strain) : (simd_length(off) > 1.6 && (!others || strain && feet.count > 2)) {
                    feet[i].swing = 0
                    feet[i].high = goes ? 1 : min(1, 0.35 + simd_length(off) / 20)
                }
            }
            guard let t = feet[i].swing else { continue }
            let air = goes ? max(0.05, flies ? (1 - p) * gait.stride / speed : 0) : gait.shuffle * (1 - t)
            let on = min(1, t + max((1 - t) * dt / max(air, dt), goes ? dt / 0.34 : 0))
            // It lands as far ahead as the body will be then, and half a step more, but never beyond the place where everybody stops.
            let land = goes ? rest[i] + along * min(left, reach + speed * air) : rest[i]
            // It goes on from where it is, so a change of plans can't make it jump.
            let go = (land - feet[i].at) * ((Self.course(on) - Self.course(t)) / max(0.0001, 1 - Self.course(t)))
            func high(_ t: Float) -> Float { gait.lift * feet[i].high * sin(.pi * t) }
            let far = simd_length(V3(go - way * dt, high(on) - feet[i].lift)), most = quick * dt, share = far > most ? most / far : 1
            feet[i].at += (go - way * dt) * share + way * dt
            let now = t + (on - t) * share
            if now >= 0.999 { feet[i] = Foot(at: feet[i].at) } else {
                feet[i].swing = now
                feet[i].lift = high(now)
            }
        }
    }

    /// How a foot gets from one place to the next: softer at both ends, but not so much that it has to rush between them.
    private static func course(_ t: Float) -> Float { t * 0.35 + eased(t) * 0.65 }

    /// Moves everything along, when the floor itself is left behind in a jump.
    public mutating func carry(_ by: V2) { for i in feet.indices { feet[i].at += by } }
}

/// Watches whether feet that stand really stay where they are, for tests and measurements.
public struct Footprints: Sendable {
    private var last: [V2?] = []
    public init() {}
    /// How far each of them has moved since the last frame. Pass nothing for a foot in the air.
    public mutating func slides(_ now: [V2?]) -> [Float] {
        defer { last = now }
        return zip(last, now).compactMap { a, b in a.flatMap { a in b.map { simd_distance(a, $0) } } }
    }
}

/// A hand or a paw that goes over from one thing to another: from the floor to the mouth, from the knee to a mug.
/// It takes the difference along and lets it fade, the longer the further it is.
public struct Handover<Thing: Equatable & Sendable>: Sendable {
    private var gap = Spring(V3.zero), halfLife: Float = 0.05
    private var at: V3?, thing: Thing?

    public init() {}

    public mutating func follow(_ goal: V3, on thing: Thing, _ dt: Float) -> V3 {
        if let at, self.thing != thing {
            gap = Spring(at - goal)
            halfLife = max(0.045, simd_length(at - goal) * 0.0019)
        }
        self.thing = thing
        gap.follow(.zero, halfLife: halfLife, dt)
        at = goal + gap.value
        return at!
    }
}

/// The way across the floor: starts quickly, leans into the turns, slows down and arrives.
public struct Walk: Sendable {
    public var at: V2
    public private(set) var speed: Float = 0
    public private(set) var path: [V2] = []
    /// Where to look once there.
    public var facing: Float?
    public var pace: Float
    /// Half of a small turn takes this long, and no turn is faster than so many degrees a second.
    public var nimble: Float, spin: Float
    private var compass: Spring<Float>, goal: Float

    public init(at: V2 = .zero, heading: Float = 0, pace: Float = 80, nimble: Float = 0.09, spin: Float = 700) {
        self.at = at
        self.pace = pace
        self.nimble = nimble
        self.spin = spin
        compass = Spring(heading)
        goal = heading
    }

    /// Degrees. 0 looks towards us, 90 to the right.
    public var heading: Float { wrapped(compass.value) }
    /// How fast the heading changes, for leaning.
    public var turning: Float { compass.speed }
    /// Where the eyes go in a turn: ahead of the body, and home before it, so that the head doesn't swing past.
    public var lead: Float { wrapped(goal - heading) - turning * 0.15 }

    public var isWalking: Bool { !path.isEmpty }
    /// How far it still is.
    public var left: Float { path.indices.reduce(0) { $0 + simd_distance(path[$1], $1 == 0 ? at : path[$1 - 1]) } }
    public var way: V2 { V2(sin(heading.radians), cos(heading.radians)) * speed }

    public mutating func go(_ path: [V2], facing: Float? = nil) {
        self.path = path
        self.facing = facing
    }
    public mutating func stop() { path = [] }

    /// True in the moment of arriving.
    @discardableResult
    public mutating func move(_ dt: Float) -> Bool {
        guard let goal = path.first else {
            speed = glide(speed, to: 0, halfLife: 0.05, dt)
            if speed > 1 { at += way * dt } else { speed = 0 }
            turn(to: facing ?? heading, dt)
            return false
        }
        let off = goal - at, left = simd_length(off), rest = self.left
        if speed < 4, left < 9 {
            // One step is no walk. It goes sideways, without turning round.
            speed = 0
            at = glide(at, to: goal, halfLife: 0.07, dt)
            turn(to: facing ?? heading, dt)
            guard left < 0.5 else { return false }
            path.removeFirst()
            return path.isEmpty
        }
        turn(to: atan2(off.x, off.y).degrees, dt)
        let ahead = simd_dot(off / max(0.001, left), V2(sin(heading.radians), cos(heading.radians)))
        // Slower in turns, and early enough before the end.
        let wish = min(pace * max(0.12, ahead * ahead * (ahead > 0 ? 1 : 0)), (2 * pace * 2.6 * max(0, rest - speed * 0.07)).squareRoot() + 5)
        speed = glide(speed, to: wish, halfLife: wish > speed ? 0.07 : 0.045, dt)
        let step = min(speed * dt, left)
        // Close to the goal the last bit is corrected sideways, which nobody sees.
        let pull = max(0, 1 - left / 16)
        let toward = V2(sin(heading.radians), cos(heading.radians)) * (1 - pull) + off / max(0.001, left) * pull
        at += simd_length(toward) > 0.01 ? simd_normalize(toward) * step : .zero
        guard left - step < (path.count > 1 ? pace * 0.12 : 0.4) else { return false }
        path.removeFirst()
        return path.isEmpty
    }

    private mutating func turn(to goal: Float, _ dt: Float) {
        self.goal = goal
        var off = wrapped(goal - compass.value)
        // Half way round there's no telling which side is shorter. It keeps the one it has begun with.
        if abs(off) > 120, off * compass.speed < -1 { off -= off > 0 ? 360 : -360 }
        let before = compass.value
        compass.follow(before + off, halfLife: nimble, dt)
        let most = spin * dt
        if abs(compass.value - before) > most {
            compass.speed = compass.value > before ? spin : -spin
            compass.value = before + compass.speed * dt
        }
    }
}
