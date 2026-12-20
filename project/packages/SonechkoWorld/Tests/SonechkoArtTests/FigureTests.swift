import Foundation
import HearthFigure
import HearthPuppet
import SonechkoArt
import SpriteKit
import Testing
import simd

/// The furthest a joint goes in one frame while somebody changes from one thing to another, and the furthest a standing foot slides.
private func follow(_ life: Puppet, slides: () -> [Float], seconds: Float = 4, change: () -> Void) -> (jump: Float, slide: Float, at: String) {
    var last: [V3] = [], jump: Float = 0, slide: Float = 0, at = ""
    for i in 0..<Int(seconds * 60) {
        if i == 60 { change() }
        _ = life.live(1 / 60)
        for (k, (a, b)) in zip(last, life.joints).enumerated() where simd_distance(a, b) > jump { (jump, at) = (simd_distance(a, b), "joint \(k), \(i - 60) frames after the change") }
        slide = max(slide, slides().max() ?? 0)
        last = life.joints
    }
    return (jump, slide, at)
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
            #expect(worst.jump < 8, "\(from) to \(to): \(worst.at)")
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

    @Test func turnsItsBackWithoutItsHeadInFront() {
        // Walking away, the body is nearer to us than the head in every frame. Coming towards us, the other way round.
        for (heading, away) in [(150, true), (165, true), (180, true), (195, true), (210, true), (-25, false), (0, false), (25, false)] as [(Float, Bool)] {
            let cat = CatLife(CatLook())
            cat.settle(at: .zero, heading: heading, .walk)
            cat.go(to: V2(sin(heading.radians), cos(heading.radians)) * 9000)
            for frame in 0..<180 {
                _ = cat.live(1 / 60)
                if frame > 10 { #expect(cat.headBehind == away, "\(heading)° at frame \(frame)") }
            }
        }
    }

    @Test func aSittingTailNeverPointsAtUs() {
        for i in 0..<24 {
            let cat = CatLife(CatLook()), heading = Float(i) * 15
            cat.settle(at: .zero, heading: heading)
            for _ in 0..<60 { _ = cat.live(1 / 60) }
            // From its root along the floor. Towards us is +z. The root is given as the body sees it.
            let way = cat.joints[11] - Frame().turned(cat.heading)(cat.joints[10]), flat = V2(way.x, way.z)
            #expect(flat.y / simd_length(flat) < 0.82, "at \(i * 15)°")
        }
    }

    @Test(arguments: CatLook.Coat.allCases) func everyCoatCanBeDrawn(coat: CatLook.Coat) {
        for marks in 0..<4 {
            let cat = CatLife(CatLook(coat: coat, marks: marks))
            for act in CatAct.allCases {
                cat.settle(at: .zero, heading: 50, act)
                let moment = cut(cat, cat.live(1 / 60))
                #expect(moment.whole && moment.quads > 300 && moment.quads < 2400, "\(act)")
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
            #expect(worst.jump < 8, "\(from) to \(to): \(worst.at)")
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

    @Test func everySlotCanBeWornAtOnce() {
        // A garment in every slot, three of them with trims and two with something on the head: no two parts may share an id, whatever is done.
        let one = PersonLife(PersonLook(glasses: true), wearing: Garment.basics + [.blouse, .jumper, .pleatedSkirt, .cardigan, .raincoat, .beanie, .scarf])
        for act in PersonAct.allCases {
            one.settle(at: .zero, heading: 20, act)
            for _ in 0..<20 { _ = one.live(1 / 60) }
            let solids = one.live(1 / 60), ids = solids.map(\.id)
            #expect(Set(ids).count == ids.count, "\(act)")
            #expect(cut(one, solids).whole, "\(act)")
        }
    }

    @Test func picksThingsUpWithoutGrowingThem() {
        // A book fades in at its full size, and is there for good a moment later.
        let one = PersonLife(look)
        one.settle(at: .zero, height: 26, .sit)
        _ = one.live(1 / 60)
        one.begin(.read)
        var faded = false
        for _ in 0..<30 { faded = one.live(1 / 60).contains { $0.fade < 0.999 } || faded }
        #expect(faded)
        #expect(!one.live(1 / 60).contains { $0.fade < 0.999 })
    }

    @Test(arguments: 0..<6) func everyOutfitCanBeDrawn(outfit: Int) {
        for build in [PersonLook.Build.adult, .elder, .child] {
            let one = PersonLife(PersonLook(build: build, skin: outfit, hair: outfit % 2, hairColor: outfit, outfit: outfit, color: outfit, glasses: outfit % 2 == 0))
            for act in PersonAct.allCases {
                one.settle(at: .zero, heading: 30, act)
                for _ in 0..<20 { _ = one.live(1 / 60) }
                let moment = cut(one, one.live(1 / 60))
                #expect(moment.whole && moment.quads > 300 && moment.quads < 2400, "\(build) \(act): \(moment.quads)")
            }
        }
    }
}

@Suite struct PaintTests {
    /// The triangles a solid is painted with, without its drawings, shade and ink.
    private func paint(_ solid: Solid) -> [Triangle] {
        var s = solid, tracer = Tracer(corner: .zero, size: V2(1, 1), tiles: Array(repeating: Tile(corner: .zero, size: V2(1, 1)), count: 99))
        (s.wrap, s.shade, s.ink, s.patches, s.strokes) = (nil, nil, nil, [], [])
        tracer.trace([s])
        let p = tracer.strips.target
        var out: [Triangle] = []
        for k in stride(from: 0, to: p.count - 3, by: 2) {
            out.append(Triangle(a: p[k], b: p[k + 1], c: p[k + 2]))
            out.append(Triangle(a: p[k + 1], b: p[k + 3], c: p[k + 2]))
        }
        // Strips are joined by triangles without any area.
        return out.filter { abs($0.area) > 0.001 }
    }
    private struct Triangle {
        var a: V2, b: V2, c: V2
        var area: Float { Self.area(a, b, c) }
        static func area(_ a: V2, _ b: V2, _ c: V2) -> Float { simd_cross(b - a, c - a).z / 2 }
        func covers(_ q: V2) -> Bool {
            let x = Self.area(a, b, q), y = Self.area(b, c, q), z = Self.area(c, a, q)
            return min(x, y, z) > -0.01 || max(x, y, z) < 0.01
        }
    }

    /// How much paint lands beyond the outline, in square units. A fill that stays inside covers just as much as its outline holds.
    private func spilled(_ solid: Solid) -> Float {
        let all = paint(solid).map(\.area)
        return (all.reduce(0) { $0 + abs($1) } - abs(all.reduce(0, +))) / 2
    }

    /// Points well inside a limb that have no paint on them. Very thin ones are left out.
    private func holes(_ solid: Solid) -> Int {
        let all = paint(solid), view = Frame.rotation(0, nod: 12)
        return solid.rings.filter { min(simd_length($0.side), simd_length($0.front)) > 2 }.flatMap { r in
            (0..<8).map { k -> V2 in (view * mix(r.at, r.point(Float(k) * .pi / 4), 0.8)).xy }
        }.filter { q in !all.contains { $0.covers(q) } }.count
    }

    @Test(arguments: PersonLook.hairNames.indices) func hairStaysOffTheFace(hair: Int) {
        for hat in [[], [Garment.beanie], [.raincoat]] {
            let one = PersonLife(PersonLook(hair: hair), wearing: Garment.basics + [.jumper] + hat)
            for turn in 0..<24 {
                one.settle(at: .zero, heading: Float(turn) * 15)
                for s in one.live(1 / 60) where s.cut != nil { #expect(spilled(s) < 2.5, "\(PersonLook.hairNames[hair]) \(hat.map(\.name)) at \(turn * 15)°, solid \(s.id)") }
            }
        }
    }

    @Test func everythingStaysInsideItsLines() {
        func watch(_ name: String, _ life: Puppet, _ settle: (Float) -> Void) {
            for turn in 0..<12 {
                settle(Float(turn) * 30)
                for frame in 0..<120 {
                    let all = life.live(1 / 60)
                    guard frame % 13 == 12 else { continue }
                    for s in all where s.form == .egg || s.form == .tube {
                        #expect(spilled(s) < 2.5, "\(name) at \(turn * 30)°, solid \(s.id)")
                        // Arms, legs and tails. The paws under a loafing cat may lack a little, because nobody sees them.
                        if s.form == .tube, s.ends != .zero { #expect(holes(s) <= 3, "\(name) at \(turn * 30)°, solid \(s.id)") }
                    }
                }
            }
        }
        for act in CatAct.allCases { let cat = CatLife(CatLook()); watch("cat, \(act)", cat) { cat.settle(at: .zero, heading: $0, act) } }
        for act in PersonAct.allCases { let one = PersonLife(PersonLook(hair: 7, outfit: 1)); watch("person, \(act)", one) { one.settle(at: .zero, heading: $0, act) } }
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

    @Test func isTappedWhereItIsAndNowhereElse() {
        let box = node.frame
        #expect(box.width > 30 && box.width < 100 && box.height > 50 && box.height < 120, "\(box)")
        #expect(node.contains(CGPoint(x: box.midX, y: box.midY)) && !node.contains(CGPoint(x: box.maxX + 4, y: box.midY)))
    }

    @Test(arguments: [60.0, 120]) func movesSixtyTimesASecondOnEveryScreen(rate: Double) throws {
        var moves = 0
        node.wakeUp { _ in moves += 1 }
        try roll(from: 0, frames: Int(rate) * 2, rate: rate)
        #expect((116...121).contains(moves), "\(moves) moves in two seconds")
    }
}
