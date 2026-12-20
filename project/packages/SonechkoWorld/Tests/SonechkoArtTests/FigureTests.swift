import Foundation
import HearthFigure
import HearthPuppet
import SonechkoArt
import SpriteKit
import Testing
import simd

/// The furthest a joint goes in one frame while somebody changes from one thing to another, and the furthest a standing foot slides.
private func follow(_ life: Puppet, slides: () -> [Float], seconds: Float = 4, change: () -> Void) -> (jump: Float, slide: Float) {
    var last: [V3] = [], jump: Float = 0, slide: Float = 0
    for i in 0..<Int(seconds * 60) {
        if i == 60 { change() }
        _ = life.live(1 / 60)
        for (a, b) in zip(last, life.joints) { jump = max(jump, simd_distance(a, b)) }
        slide = max(slide, slides().max() ?? 0)
        last = life.joints
    }
    return (jump, slide)
}

/// Lives on for a while. Gives the furthest a joint goes in one frame.
private func roll(_ life: Puppet, _ seconds: Float, each: () -> Void = {}) -> Float {
    var last: [V3] = [], jump: Float = 0
    for _ in 0..<Int(seconds * 60) {
        _ = life.live(1 / 60)
        for (a, b) in zip(last, life.joints) { jump = max(jump, simd_distance(a, b)) }
        last = life.joints
        each()
    }
    return jump
}

/// How many quads a moment takes, and whether every point of it is a number.
private func cut(_ life: Puppet, _ solids: [Solid]) -> (quads: Int, whole: Bool) {
    var tracer = Tracer(corner: .zero, size: V2(1, 1), tiles: life.cutouts.map { _ in Tile(corner: .zero, size: V2(1, 1)) })
    tracer.trace(solids)
    return (tracer.strips.rows, tracer.strips.target.allSatisfy { $0.x.isFinite && $0.y.isFinite })
}

@Suite struct CatTests {
    @Test(arguments: CatAct.allCases) func changesWithoutAJump(from: CatAct) {
        for to in CatAct.allCases where to != from {
            let cat = CatLife(CatLook(), seed: 2)
            cat.settle(at: .zero, heading: -40, from)
            let worst = follow(cat, slides: { cat.slides }) { if to == .walk { cat.go(to: V2(220, 60)) } else { cat.begin(to) } }
            #expect(worst.jump < 8, "\(from) to \(to)")
            #expect(worst.slide < 1, "\(from) to \(to)")
            #expect(cat.act == (to == .walk ? .sit : to))
        }
    }

    @Test func jumpsUpAndDown() {
        let cat = CatLife(CatLook())
        cat.settle(at: .zero, heading: 30)
        _ = cat.live(1 / 60)
        cat.jump(to: V2(90, -20), height: 55, then: .loaf)
        var high: Float = 0
        #expect(roll(cat, 2.5) { high = max(high, cat.height) } < 8)
        #expect(high > 58 && cat.height == 55 && cat.act == .loaf)
        #expect(simd_distance(cat.place, V2(90, -20)) < 0.01)
        cat.jump(to: .zero, height: 0)
        #expect(roll(cat, 2.5) < 8)
        #expect(cat.height == 0 && cat.act == .sit)
    }

    @Test func runsTurnsBackAndStops() {
        let cat = CatLife(CatLook())
        cat.settle(at: .zero, heading: 90)
        _ = cat.live(1 / 60)
        cat.go(to: V2(900, 0), run: true)
        #expect(roll(cat, 1.2) < 8)
        cat.go(to: V2(0, 40), run: true)
        #expect(roll(cat, 5) < 8)
        #expect(cat.act == .sit && simd_distance(cat.place, V2(0, 40)) < 1)
    }

    @Test func leansIntoTheFingerAndClosesItsEyes() {
        func head(_ finger: V3?) -> V3 {
            let cat = CatLife(CatLook())
            cat.settle(at: .zero)
            cat.finger = finger
            for _ in 0..<40 { _ = cat.live(1 / 60) }
            return cat.joints[5]
        }
        #expect(head(V3(14, 90, 14)).x - head(nil).x > 1.5)
        #expect(head(V3(-14, 90, 14)).x - head(nil).x < -1.5)
    }

    @Test(arguments: CatLook.Coat.allCases) func everyCoatCanBeDrawn(coat: CatLook.Coat) {
        for marks in 0..<4 {
            let cat = CatLife(CatLook(coat: coat, marks: marks))
            for act in CatAct.allCases {
                cat.settle(at: .zero, heading: 50, act)
                let moment = cut(cat, cat.live(1 / 60))
                #expect(moment.whole && moment.quads > 300 && moment.quads < 2000, "\(act)")
            }
        }
    }
}

@Suite struct PersonTests {
    private let look = PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1)

    @Test(arguments: PersonAct.allCases) func changesWithoutAJump(from: PersonAct) {
        for to in PersonAct.allCases where to != from {
            let one = PersonLife(look, seed: 2)
            one.settle(at: .zero, from == .walk ? .idle : from)
            let worst = follow(one, slides: { one.slides }) { if to == .walk { one.go(to: V2(160, 60)) } else { one.begin(to) } }
            #expect(worst.jump < 8, "\(from) to \(to)")
            #expect(worst.slide < 1, "\(from) to \(to)")
            #expect(one.act == to || to == .walk && one.act == .idle)
        }
    }

    @Test func sitsDownInAChairAndGetsUpAgain() {
        let one = PersonLife(look)
        one.settle(at: V2(-100, 0))
        one.sit(at: V2(0, -50), height: 26, from: V2(0, 20), .read)
        #expect(roll(one, 4) < 8)
        #expect(one.act == .read && one.height == 26 && one.isUp && one.lap != nil)
        #expect(simd_distance(one.place, V2(0, -50)) < 0.01)
        one.go(to: V2(80, 20), then: .wave)
        #expect(roll(one, 4) < 8)
        #expect(one.act == .wave && one.height == 0 && !one.isUp && one.lap == nil)
        #expect(simd_distance(one.place, V2(80, 20)) < 1)
    }

    @Test func goesToBedAndGetsUpAgain() {
        let one = PersonLife(look)
        one.settle(at: .zero)
        one.sit(at: V2(0, -40), height: 40, from: V2(0, 20), .sleep)
        #expect(roll(one, 4) < 8)
        #expect(one.act == .sleep && one.lying > 0.97)
        one.go(to: V2(80, 20))
        #expect(roll(one, 5) < 8)
        #expect(one.act == .idle && one.lying < 0.01 && one.height == 0)
    }

    @Test func nobodyStandsStiff() {
        let one = PersonLife(look)
        one.settle(at: .zero)
        var low = [V3](repeating: V3(repeating: .infinity), count: 3), high = low.map { -$0 }
        for _ in 0..<900 {
            _ = one.live(1 / 60)
            for i in 0..<3 { low[i] = simd_min(low[i], one.joints[i]); high[i] = simd_max(high[i], one.joints[i]) }
        }
        // Hips go from side to side, and chest and head with them.
        #expect(high[0].x - low[0].x > 2)
        #expect(high[2].x - low[2].x > 3)
        #expect(high[1].y - low[1].y > 0.3)
    }

    @Test func theSameSeedGivesTheSameFilm() {
        func end() -> [V3] {
            let one = PersonLife(look, seed: 4)
            one.settle(at: .zero)
            one.go(to: V2(100, 30), then: .dance)
            for _ in 0..<400 { _ = one.live(1 / 60) }
            return one.joints
        }
        #expect(end() == end())
    }

    @Test(arguments: 0..<6) func everyOutfitCanBeDrawn(outfit: Int) {
        for build in [PersonLook.Build.adult, .elder, .child] {
            let one = PersonLife(PersonLook(build: build, skin: outfit, hair: outfit % 2, hairColor: outfit, outfit: outfit, color: outfit, glasses: outfit % 2 == 0))
            for act in PersonAct.allCases {
                one.settle(at: .zero, heading: 30, act)
                for _ in 0..<20 { _ = one.live(1 / 60) }
                let moment = cut(one, one.live(1 / 60))
                #expect(moment.whole && moment.quads > 300 && moment.quads < 2200, "\(build) \(act): \(moment.quads)")
            }
        }
    }
}

@MainActor @Suite struct NodeTests {
    private let camera = Camera(), scene = SKScene(size: CGSize(width: 120, height: 140)), node = FigureNode(CatLife(CatLook()))

    init() { scene.addChild(node) }

    private func roll(from start: Double, frames: Int, rate: Double = 60) throws {
        let camera = try #require(camera)
        for i in 0..<frames { _ = camera.expose(scene, at: start + Double(i) / rate, width: 120, height: 140) }
    }

    @Test func fadesAsOnePictureAndComesBackWithoutAVeil() throws {
        try roll(from: 0, frames: 3)
        node.fade(to: 0.4, duration: 0.1)
        try roll(from: 0.1, frames: 15)
        let veil = try #require(node.sprite.parent as? SKEffectNode)
        #expect(abs(veil.alpha - 0.4) < 0.01)
        node.fade(to: 1, duration: 0.1)
        try roll(from: 0.5, frames: 15)
        #expect(node.sprite.parent === node && veil.parent == nil)
    }

    @Test(arguments: [60.0, 120]) func movesSixtyTimesASecondOnEveryScreen(rate: Double) throws {
        var moves = 0
        node.wakeUp { _ in moves += 1 }
        try roll(from: 0, frames: Int(rate) * 2, rate: rate)
        #expect((116...121).contains(moves), "\(moves) moves in two seconds")
    }
}
