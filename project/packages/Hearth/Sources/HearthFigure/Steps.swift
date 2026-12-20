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
        var from = V2.zero
        var high: Float = 1
    }
    public private(set) var feet: [Foot] = []
    public private(set) var phase: Float = 0
    private var walking = false

    public init() {}

    public mutating func stand(_ rest: [V2]) { feet = rest.map { Foot(at: $0) } }

    /// - Parameters:
    ///   - rest: where each foot would stand under a body at rest.
    ///   - way: how the body moves over the floor, in units a second.
    ///   - held: feet that something else is using, like a paw being washed.
    public mutating func move(_ rest: [V2], way: V2, gait: Gait, held: [Bool] = [], _ dt: Float) {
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
            let p = (phase + gait.beats[i]).truncatingRemainder(dividingBy: 1), off = rest[i] - feet[i].at
            if feet[i].swing == nil {
                let others = feet.indices.contains { $0 != i && feet[$0].swing != nil && abs($0 - i) != 2 }
                let late = goes && simd_dot(off, along) > reach * 1.3
                if goes ? (p >= gait.stance || late) : (simd_length(off) > 1.6 && !others) {
                    feet[i].from = feet[i].at
                    feet[i].swing = 0
                    feet[i].high = goes ? 1 : min(1, 0.35 + simd_length(off) / 20)
                }
            }
            guard var t = feet[i].swing else { continue }
            if goes {
                let air = gait.stride * (1 - gait.stance) / max(speed, 1)
                t = max(t + dt / max(0.07, min(air, 0.3)), p >= gait.stance ? (p - gait.stance) / (1 - gait.stance) : 0)
            } else {
                t += dt / gait.shuffle
            }
            let land = goes ? rest[i] + along * (reach + (1 - min(1, t)) * gait.stride * (1 - gait.stance)) : rest[i]
            if t >= 1 {
                feet[i] = Foot(at: land)
            } else {
                feet[i].swing = t
                feet[i].at = mix(feet[i].from, land, eased(t))
                feet[i].lift = gait.lift * feet[i].high * sin(.pi * t)
            }
        }
    }

    /// Moves everything along, when the floor itself is left behind in a jump.
    public mutating func carry(_ by: V2) { for i in feet.indices { feet[i].at += by; feet[i].from += by } }
}

/// The way across the floor: starts quickly, leans into the turns, slows down and arrives.
public struct Walk: Sendable {
    public var at: V2
    /// Degrees. 0 looks towards us, 90 to the right.
    public var heading: Float
    public private(set) var speed: Float = 0
    /// How fast the heading changes, for leaning.
    public private(set) var turning: Float = 0
    public private(set) var path: [V2] = []
    /// Where to look once there.
    public var facing: Float?
    public var pace: Float = 80
    /// Half of a turn takes this long.
    public var nimble: Float = 0.09

    public init(at: V2 = .zero, heading: Float = 0) {
        self.at = at
        self.heading = heading
    }

    public var isWalking: Bool { !path.isEmpty }
    public var way: V2 { V2(sin(heading.radians), cos(heading.radians)) * speed }

    public mutating func go(_ path: [V2], facing: Float? = nil) {
        self.path = path
        self.facing = facing
    }
    public mutating func stop() { path = [] }

    /// True in the moment of arriving.
    @discardableResult
    public mutating func move(_ dt: Float) -> Bool {
        let before = heading
        defer { turning = dt > 0 ? wrapped(heading - before) / dt : 0 }
        guard let goal = path.first else {
            speed = glide(speed, to: 0, halfLife: 0.05, dt)
            if speed > 1 { at += way * dt } else { speed = 0 }
            if let facing { turn(to: facing, dt) }
            return false
        }
        let off = goal - at, left = simd_length(off)
        let rest = path.indices.dropFirst().reduce(left) { $0 + simd_distance(path[$1], path[$1 - 1]) }
        turn(to: atan2(off.x, off.y).degrees, dt)
        let ahead = simd_dot(off / max(0.001, left), V2(sin(heading.radians), cos(heading.radians)))
        // Slower in turns, and early enough before the end.
        let wish = min(pace * max(0.12, ahead * ahead * (ahead > 0 ? 1 : 0)), (2 * pace * 2.6 * rest).squareRoot() + 6)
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
        let off = wrapped(goal - heading)
        heading = wrapped(heading + off * (1 - exp2(-dt / nimble)))
    }
}
