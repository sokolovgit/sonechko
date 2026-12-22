import Foundation
import HearthFigure
import Testing
import simd

@Suite struct SpringTests {
    /// Runs something for `seconds` in steps of one frame.
    private func run(_ seconds: Float, fps: Float, _ step: (Float) -> Void) { for _ in 0..<Int((seconds * fps).rounded()) { step(1 / fps) } }

    @Test(arguments: [0.05, 0.09, 0.4] as [Float]) func halfTheWayAfterHalfLife(halfLife: Float) {
        var s = Spring<Float>(0)
        s.follow(10, halfLife: halfLife, halfLife)
        #expect(abs(s.value - 5) < 0.01)
    }

    @Test(arguments: [24, 30, 60, 120, 240] as [Float]) func sameAtEveryFrameRate(fps: Float) {
        var once = Spring(V3.zero), often = once, swung = once, rocked = once
        let goal = V3(10, -4, 3)
        once.follow(goal, halfLife: 0.2, 0.5)
        swung.swing(goal, rate: 2.5, damping: 0.4, 0.5)
        run(0.5, fps: fps) {
            often.follow(goal, halfLife: 0.2, $0)
            rocked.swing(goal, rate: 2.5, damping: 0.4, $0)
        }
        #expect(simd_distance(once.value, often.value) < 0.01)
        #expect(simd_distance(once.speed, often.speed) < 0.05)
        #expect(simd_distance(swung.value, rocked.value) < 0.02)
    }

    @Test func followNeverOvershootsAndSwingDoes() {
        var calm = Spring<Float>(0), loose = calm, high: Float = 0
        run(2, fps: 60) {
            calm.follow(1, halfLife: 0.1, $0)
            loose.swing(1, rate: 2.5, damping: 0.4, $0)
            high = max(high, loose.value)
            #expect(calm.value <= 1.0001)
        }
        #expect(high > 1.15 && high < 1.4)
        #expect(abs(loose.value - 1) < 0.01)
    }

    @Test func survivesAVeryLongFrame() {
        var s = Spring<Float>(0)
        s.swing(5, rate: 3, damping: 0.4, 3)
        s.follow(7, halfLife: 0.05, 10)
        #expect(s.value.isFinite && abs(s.value - 7) < 0.001)
    }
}

private struct Pair: Numbers { var a: Float = 1, b = Point3(2, 3, 4) }

@Suite struct PoseTests {
    @Test func posesMixAsNumbers() {
        #expect(Pair.count == 4)
        let p = mix(Pair(), Pair(a: 3, b: Point3(4, 5, 6)), 0.5)
        #expect(p == Pair(a: 2, b: Point3(3, 4, 5)))
        #expect(Pair.zero == Pair(a: 0, b: Point3(0, 0, 0)))
    }

    @Test func aChangeNeverJumps() {
        var carry = Carry<Pair>(), last = carry.smooth(Pair(a: 0), 1 / 60), most: Float = 0
        for i in 0..<120 {
            let goal = Pair(a: i < 40 ? 0 : 100)
            if i == 40 { carry.change(to: goal) }
            let now = carry.smooth(goal, 1 / 60)
            most = max(most, abs(now.a - last.a))
            last = now
        }
        #expect(most < 14)
        #expect(abs(last.a - 100) < 0.1)
    }

    @Test func theNewMovementKeepsItsOwnSpeed() {
        // Moving at 60 a second, then changed to a pose at the same place that moves at 120 a second.
        // The speed goes over to the new one, and the two never add up.
        var carry = Carry<Pair>(), out: [Float] = []
        for i in 0..<16 {
            let t = Float(i) / 60, pose = i < 6 ? Pair(a: 60 * t) : Pair(a: 6 + 120 * (t - 0.1))
            if i == 6 { carry.change(to: pose) }
            out.append(carry.smooth(pose, 1 / 60).a)
        }
        // Without that, the frame after the change would go at 60 and 120 together. Later it may go a little faster than 120, to catch up.
        let speeds = (6..<16).map { (out[$0] - out[$0 - 1]) * 60 }
        #expect(speeds.prefix(3).allSatisfy { $0 < 100 } && speeds.allSatisfy { $0 < 140 }, "\(speeds)")
        #expect(speeds.last! > 110)
    }

    @Test func keysPassThroughEveryPose() {
        let keys = Keys<Float>([(0, 0), (0.3, -2), (0.5, 8), (1, 5)])
        for k in keys.list { #expect(abs(keys.pose(at: k.at) - k.pose) < 0.0001) }
        #expect(keys.pose(at: 9) == 5)
    }
}

@Suite struct ReachTests {
    @Test(arguments: [V3(8, -6, 3), V3(1, 0, 0), V3(0, -19, 0), V3(-7, 7, -7)]) func bonesKeepTheirLength(goal: V3) {
        let arm = reach(from: .zero, to: goal, 10, 10, hint: V3(0, 0, -1))
        #expect(abs(simd_length(arm.middle) - 10) < 0.01)
        #expect(abs(simd_distance(arm.middle, arm.end) - 10) < 0.01)
        #expect(simd_distance(arm.end, goal) < 0.01)
    }

    @Test func theJointBendsToTheHint() {
        let knee = reach(from: V3(0, 20, 0), to: .zero, 12, 12, hint: V3(0, 0, 1)).middle
        #expect(knee.z > 3 && abs(knee.x) < 0.01)
    }

    @Test func tooFarStretchesALittleThenLetsGo() {
        #expect(simd_distance(reach(from: .zero, to: V3(22, 0, 0), 10, 10, hint: V3(0, 1, 0)).end, V3(22, 0, 0)) < 0.02)
        #expect(abs(simd_length(reach(from: .zero, to: V3(90, 0, 0), 10, 10, hint: V3(0, 1, 0)).end) - 25) < 0.02)
    }
}

@Suite struct ClockTests {
    @Test func aSlowBlinkIsNeverCutShort() {
        // Started from outside at any moment, the eyes close and open softly, and never snap open in one frame.
        for seed in 0..<40 {
            var blink = Blink(seed, gaps: 2.2...6), last: Float = 1, most: Float = 0
            for frame in 0..<1200 {
                if frame % 97 == seed % 97 { blink.blink(slowly: true) }
                let lids = blink.move(1 / 60)
                if lids > last { most = max(most, lids - last) }
                last = lids
            }
            // A blink by itself opens by at most a third in one frame.
            #expect(most < 0.45, "seed \(seed)")
        }
    }

    @Test func aChainKeepsItsLengthAtEveryFrameRate() {
        func stretched(_ fps: Float) -> Float {
            var chain = Chain(), longest: Float = 0
            for i in 0..<Int(fps * 2) {
                let x = sin(Float(i) / fps * 9) * 40
                let line = chain.follow((0..<5).map { V3(x, Float(-$0) * 10, 0) }, Float(1) / fps)
                longest = max(longest, zip(line, line.dropFirst()).map { simd_distance($0, $1) }.max()!)
            }
            return longest
        }
        #expect(abs(stretched(30) - stretched(120)) < 1.5)
    }
}
