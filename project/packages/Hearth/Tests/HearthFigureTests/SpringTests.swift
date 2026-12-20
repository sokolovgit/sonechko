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
