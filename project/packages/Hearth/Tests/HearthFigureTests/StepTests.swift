import Foundation
import HearthFigure
import Testing
import simd

@Suite struct StepTests {
    private static let gait = Gait(stride: 47, stance: 0.58, lift: 5, beats: [0, 0.5], shuffle: 0.17)

    /// A body with two feet, one frame at a time.
    private struct Walker {
        var walk = Walk(pace: 84), steps = Steps()
        mutating func move(_ dt: Float) -> Bool {
            let there = walk.move(dt), a = walk.heading.radians, side = V2(cos(a), -sin(a)) * 10
            steps.move([walk.at - side, walk.at + side], way: walk.way, left: walk.left, gait: StepTests.gait, dt)
            return there
        }
    }

    @Test(arguments: [30, 60, 120] as [Float]) func plantedFeetStayWhereTheyAre(fps: Float) {
        var w = Walker(), last: [Steps.Foot] = [], steps = 0
        w.walk.go([V2(150, 0), V2(150, 120), V2(-40, 60)])
        for _ in 0..<Int(9 * fps) {
            _ = w.move(1 / fps)
            for (a, b) in zip(last, w.steps.feet) {
                if a.swing == nil, b.swing == nil { #expect(a.at == b.at) }
                if a.swing == nil, b.swing != nil { steps += 1 }
                // Even a foot in the air never goes much faster than the body.
                #expect(simd_distance(a.at, b.at) * fps < 84 + 340 + 1)
            }
            last = w.steps.feet
        }
        #expect(!w.walk.isWalking)
        #expect(steps > 16)
    }

    @Test func arrivesAndStandsOnBothFeet() {
        var w = Walker(), arrivals = 0
        w.walk.go([V2(90, 40)], facing: 0)
        for _ in 0..<300 where w.move(1 / 60) { arrivals += 1 }
        #expect(arrivals == 1)
        #expect(simd_distance(w.walk.at, V2(90, 40)) < 1)
        #expect(abs(w.walk.heading) < 0.5)
        for (foot, side) in zip(w.steps.feet, [-10, 10] as [Float]) {
            #expect(foot.swing == nil)
            #expect(simd_distance(foot.at, w.walk.at + V2(side, 0)) < 2)
        }
    }

    @Test func theWayDoesntDependOnTheFrameRate() {
        func end(_ fps: Float) -> V2 {
            var w = Walk()
            w.go([V2(200, 0), V2(200, 100)])
            for _ in 0..<Int(2 * fps) { w.move(1 / fps) }
            return w.at
        }
        #expect(simd_distance(end(60), end(120)) < 3)
        #expect(simd_distance(end(30), end(120)) < 8)
    }

    @Test func aPirouetteKeepsItsDirection() {
        var w = Walk(), before: Float = 0, turned: Float = 0
        w.facing = -179
        for i in 0..<90 {
            if i == 20 { w.facing = 0 }
            w.move(1 / 60)
            turned += wrapped(w.heading - before)
            before = w.heading
        }
        #expect(abs(turned + 360) < 1)
    }

    @Test func oneStepToTheSideIsNoWalk() {
        var w = Walk()
        w.go([V2(-6, 0)])
        for _ in 0..<60 {
            w.move(1 / 60)
            #expect(abs(w.heading) < 0.01)
        }
        #expect(simd_distance(w.at, V2(-6, 0)) < 0.6)
    }

    @Test func aHandTakesTheDifferenceAlong() {
        var hand = Handover<Int>(), last = hand.follow(.zero, on: 0, 1 / 60), most: Float = 0
        for _ in 0..<90 {
            let now = hand.follow(V3(0, 60, 20), on: 1, 1 / 60)
            most = max(most, simd_distance(now, last))
            last = now
        }
        #expect(most < 8)
        #expect(simd_distance(last, V3(0, 60, 20)) < 0.1)
    }
}
