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
        cat.jump(to: V2(90, -20), height: 55, then: .loaf)
        var high: Float = 0
        for _ in 0..<150 {
            _ = cat.live(1 / 60)
            high = max(high, cat.height)
        }
        #expect(high > 58 && cat.height == 55 && cat.act == .loaf)
        #expect(simd_distance(cat.place, V2(90, -20)) < 0.01)
        cat.jump(to: .zero, height: 0)
        for _ in 0..<150 { _ = cat.live(1 / 60) }
        #expect(cat.height == 0 && cat.act == .sit)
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
        for _ in 0..<240 { _ = one.live(1 / 60) }
        #expect(one.act == .read && one.height == 26 && one.isUp && one.lap != nil)
        #expect(simd_distance(one.place, V2(0, -50)) < 0.01)
        one.go(to: V2(80, 20), then: .wave)
        for _ in 0..<240 { _ = one.live(1 / 60) }
        #expect(one.act == .wave && one.height == 0 && !one.isUp && one.lap == nil)
        #expect(simd_distance(one.place, V2(80, 20)) < 1)
    }

    @Test func goesToBedAndGetsUpAgain() {
        let one = PersonLife(look)
        one.settle(at: .zero)
        one.sit(at: V2(0, -40), height: 40, from: V2(0, 20), .sleep)
        for _ in 0..<240 { _ = one.live(1 / 60) }
        #expect(one.act == .sleep && one.lying > 0.97)
        one.go(to: V2(80, 20))
        for _ in 0..<300 { _ = one.live(1 / 60) }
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
                // Boots have legs and trousers a seat. That costs, and is still within the time for six people at once.
                #expect(moment.whole && moment.quads > 300 && moment.quads < 2400, "\(build) \(act): \(moment.quads)")
            }
        }
    }
}

@Suite struct WardrobeTests {
    private static let everything = (Garment.basic + Garment.sewn + Garment.knitted).map(\.id)
    private static let worn = [Clothes("trousers", Cloth(.plain, 24)), Clothes("boots", Cloth(.plain, 25)), Clothes("jumper", Cloth(.plain, 1))]

    private func dressed(_ look: PersonLook, _ clothes: [Clothes]) -> PersonLife {
        PersonLife(look, wearing: Clothes.outfit(clothes.reduce(Self.worn) { Clothes.putOn($1, over: $0) }))
    }
    /// The highest point of these solids, as far as their rings reach.
    private func top(_ solids: [Solid], _ ids: ClosedRange<Int>) -> Float {
        solids.filter { ids.contains($0.id) }.flatMap(\.rings).map { $0.at.y + ($0.side.y * $0.side.y + $0.front.y * $0.front.y).squareRoot() }.max() ?? -.infinity
    }

    /// Save files know clothes and hairdos by these, and the game's code by the lists. New ones only ever come at the end.
    @Test func theNamesStayAsTheyAre() {
        #expect(Garment.basic.map(\.id) == [
            "jumper", "stripes", "hoodie", "blouse", "dungarees", "pyjamas", "trousers", "dress", "skirt", "cardigan", "coat", "beanie", "scarf", "boots", "shoes",
            "tshirt", "shorts", "slippers", "nightgown", "beads",
        ])
        #expect(Garment.sewn.map(\.id) == [
            "raincoat", "embroidered", "pinafore", "waistcoat", "sundress", "longskirt", "cape", "dressinggown", "smock", "wideleg", "partydress", "jacket", "apron",
            "strawhat", "beret", "headscarf", "shawl", "bowtie", "wreath", "satchel", "wellies",
        ])
        #expect(Garment.knitted.map(\.id) == ["booties", "mittens", "longscarf", "cablejumper", "cablecardigan", "matching"])
        #expect(Array(PersonLook.hairNames.prefix(10)) == ["Tousled", "Bob", "Long", "Bun", "Curls", "Ponytail", "Side part", "Braids", "Cropped", "Waves"])
        #expect(Set(PersonLook.hairNames).count == 18)
        #expect(Array(PersonLook.skins.prefix(6)) == [0xFCE3CF, 0xF7D2B2, 0xE9B88F, 0xD09A70, 0xAE7957, 0x8B6049] && PersonLook.skins.count == 8)
        #expect(Array(PersonLook.hairs.prefix(9)) == [0x4B3B3B, 0x7A523F, 0xA96C45, 0xD58A4E, 0xEBC77F, 0xBDB7B5, 0xF3EEE6, 0xE3A0A8, 0x7FA9AE] && PersonLook.hairs.count == 12)
        let slots: [String: Garment.Slot] = [
            "nightgown": .dress, "beads": .accessory, "waistcoat": .coat, "longskirt": .dress, "cape": .coat, "dressinggown": .coat, "apron": .accessory, "shawl": .accessory,
            "bowtie": .accessory, "wreath": .hat, "satchel": .accessory, "wellies": .shoes, "booties": .shoes, "mittens": .accessory, "longscarf": .accessory,
            "cablejumper": .top, "cablecardigan": .coat, "matching": .top,
        ]
        for (id, slot) in slots { #expect(Garment.all[id]?.slot == slot, "\(id)") }
    }

    /// It stands under a card 72 points wide.
    @Test func everythingHasAShortNameAndALine() {
        #expect(Set(Garment.notes.keys) == Set(Self.everything))
        for id in Self.everything {
            let name = Garment.all[id]!.name, note = Garment.notes[id] ?? ""
            #expect(name.split(separator: " ").count <= 2 && name.count <= 15, "\(name)")
            #expect(note.count > 8 && note.count < 60 && (note.hasSuffix(".") || note.hasSuffix("?")), "\(id): \(note)")
        }
    }

    @Test(arguments: everything) func fitsEverybodyInEverything(id: String) {
        var round = PersonLook(build: .child, hair: 5), strong = PersonLook(skin: 7, hair: 15), slim = PersonLook(build: .elder, hair: 2, glasses: true)
        (round.body, strong.body, slim.body) = (.round, .strong, .slim)
        for look in [PersonLook(hair: 9), round, strong, slim] {
            let one = dressed(look, [Clothes(id, Cloth(.roses, 1, 19))])
            for act in PersonAct.allCases {
                one.settle(at: .zero, heading: 30, act)
                for _ in 0..<12 { _ = one.live(1 / 60) }
                let solids = one.live(1 / 60), moment = cut(one, solids)
                #expect(Set(solids.map(\.id)).count == solids.count, "\(act): two things share a place in the painter's order")
                #expect(moment.whole && moment.quads > 300 && moment.quads < 4200, "\(act): \(moment.quads)")
            }
        }
    }

    @Test func aWholeWinterOnOnePerson() {
        let coats = Self.everything.filter { Garment.all[$0]!.slot == .coat }, hats = Self.everything.filter { Garment.all[$0]!.slot == .hat }
        let more = Self.everything.filter { Garment.all[$0]!.slot == .accessory }
        for coat in coats {
            for hat in hats {
                for extra in more {
                    let one = dressed(PersonLook(hair: 2), ["wideleg", "wellies", "cablejumper", coat, hat, extra].map { Clothes($0, Cloth(.gingham, 14, 0)) })
                    for act in [PersonAct.idle, .sleep] {
                        one.settle(at: .zero, heading: -40, act)
                        let solids = one.live(1 / 60), moment = cut(one, solids)
                        #expect(Set(solids.map(\.id)).count == solids.count && moment.whole && moment.quads < Strips.limit * 3 / 4, "\(coat), \(hat), \(extra): \(moment.quads)")
                    }
                }
            }
        }
    }

    @Test(arguments: PersonLook.hairNames.indices) func noHairComesThroughAHat(hair: Int) {
        let heads = Self.everything.filter { Garment.all[$0]!.slot == .hat && Garment.all[$0]!.shell != nil } + ["raincoat", "cape"]
        for head in heads {
            for build in [PersonLook.Build.adult, .child] {
                let one = dressed(PersonLook(build: build, hair: hair), [Clothes(head, Cloth(.plain, 12))])
                for act in [PersonAct.idle, .dance, .sleep] {
                    one.settle(at: .zero, heading: 20, act)
                    for _ in 0..<20 { _ = one.live(1 / 60) }
                    let solids = one.live(1 / 60), moment = cut(one, solids)
                    #expect(moment.whole && Set(solids.map(\.id)).count == solids.count)
                    if act != .sleep { #expect(top(solids, 55...69) < top(solids, 200...231) + 0.5, "\(head), \(build), \(act)") }
                }
            }
        }
    }

    @Test func everyHairdoIsAnotherOne() {
        let shapes = PersonLook.hairNames.indices.map { i -> [Float] in
            let one = PersonLife(PersonLook(hair: i))
            one.settle(at: .zero, heading: 30)
            let hair = one.live(1 / 60).filter { (55...69).contains($0.id) || $0.id >= 300 }.flatMap(\.rings)
            return [Float(hair.count), hair.map(\.at.y).max()!, hair.map(\.at.y).min()!, hair.map(\.at.x).max()!].map { ($0 * 10).rounded() }
        }
        #expect(Set(shapes).count == shapes.count)
    }

    @MainActor @Test func cardsShowAllOfIt() {
        for id in Self.everything {
            let doll = Mannequin([Clothes(id, Cloth(.dots, 12, 0))]), box = doll.box
            var tracer = Tracer(corner: .zero, size: V2(1, 1), tiles: doll.cutouts.map { _ in Tile(corner: .zero, size: V2(1, 1)) })
            tracer.trace(doll.live(1 / 60))
            let all = tracer.strips.target, low = all.reduce(all[0], simd_min), high = all.reduce(all[0], simd_max)
            #expect(Float(box.minX) < low.x && Float(box.maxX) > high.x && Float(box.minY) < low.y && Float(box.maxY) > high.y, "\(id) is cut off")
            #expect(max(high.x - low.x, high.y - low.y) > Float(box.width) * 0.45, "\(id) is lost on its card")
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
