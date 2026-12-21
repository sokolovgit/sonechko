import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import SonechkoArt
import SpriteKit
import Testing
import simd

/// The furthest a joint goes in one frame while somebody changes from one thing to another, and the furthest a standing foot slides.
func follow(_ life: Puppet, slides: () -> [Float], seconds: Float = 4, change: () -> Void) -> (jump: Float, slide: Float, at: String) {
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
func cut(_ life: Puppet, _ solids: [Solid]) -> (quads: Int, whole: Bool) {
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

    /// Turning round, the head looks back at us over a shoulder, then straight ahead once the back is turned, and never whips from one shoulder to the other.
    @Test func looksBackWithoutAWhip() {
        for (share, most): (Float, Float) in [(0.5, 50), (1, 70)] {
            var last = PersonLife.towardsUs(-180, share: share, most: most)
            for heading in stride(from: Float(-179), through: 180, by: 1) {
                let now = PersonLife.towardsUs(heading, share: share, most: most)
                #expect(abs(now - last) <= 1.05, "at \(heading)")
                last = now
            }
            #expect(PersonLife.towardsUs(0, share: share, most: most) == 0 && abs(PersonLife.towardsUs(-90, share: share, most: most)) == min(most, 90 * share))
        }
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
        // A garment in every slot, several of them with trims and two with something on the head, and layers that nothing could wear: no two parts may share an id, whatever is done.
        let one = PersonLife(PersonLook(glasses: true), wearing: [Garment.trousers, .boots] + [.blouse, .jumper, .pleatedSkirt, .cardigan, .raincoat, .beanie, .scarf, .pyjamas, .coat, .mittens, .longScarf])
        for act in PersonAct.allCases {
            one.settle(at: .zero, heading: 20, act)
            for _ in 0..<20 { _ = one.live(1 / 60) }
            let solids = one.live(1 / 60), ids = solids.map(\.id)
            #expect(Set(ids).count == ids.count, "\(act)")
            #expect(cut(one, solids).whole, "\(act)")
        }
    }

    @Test(arguments: [PersonLook.Build.adult, .elder, .child]) func everyPartHasAnIdOfItsOwn(build: PersonLook.Build) {
        // One garment in every slot, so up to nine layers with trims, hoods, strings, ears, ribbons and flowers. Every hairdo under every hat, and with none,
        // and between them every garment there is, every body, earrings and the rest of a face, and every activity, with whatever it puts in the hands.
        let all = (Garment.basic + Garment.sewn + Garment.knitted).map(\.id), slots = Dictionary(grouping: all) { Garment.all[$0]!.slot }
        let hats = (slots[.hat] ?? []).map(Optional.some) + [nil], acts = PersonAct.allCases
        for hair in PersonLook.hairNames.indices {
            for (k, hat) in hats.enumerated() {
                let n = hair * hats.count + k
                let picked = Garment.Slot.allCases.compactMap { slot in slot == .hat ? hat : slots[slot].map { $0[n % $0.count] } }
                let worn = picked.reduce([Clothes]()) { Clothes.putOn(Clothes($1, Cloth.readyMade[n % Cloth.readyMade.count]), over: $0) }
                var look = PersonLook(build: build, skin: n % PersonLook.skins.count, hair: hair, hairColor: n % PersonLook.hairs.count, glasses: n % 3 == 0)
                look.body = PersonLook.Body.allCases[n % PersonLook.Body.allCases.count]
                look.extras = n % 2 == 0 ? Set(PersonLook.Extra.allCases) : []
                let one = PersonLife(look, wearing: Clothes.outfit(worn))
                for act in [acts[n % acts.count], acts[(n * 7 + 3) % acts.count]] {
                    one.settle(at: .zero, heading: Float(n * 37 % 360), act)
                    for _ in 0..<8 { _ = one.live(1 / 60) }
                    let solids = one.live(1 / 60), ids = solids.map(\.id)
                    let twice = Dictionary(grouping: ids) { $0 }.filter { $0.value.count > 1 }.keys.sorted()
                    #expect(twice.isEmpty, "\(build), \(PersonLook.hairNames[hair]), \(worn.map(\.garment)), \(act): \(twice) twice")
                    #expect(cut(one, solids).whole, "\(build), \(PersonLook.hairNames[hair]), \(act)")
                }
            }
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
                // Boots have legs, trousers a seat and glasses round lenses. That costs, and is still within the time for six people at once.
                #expect(moment.whole && moment.quads > 300 && moment.quads < 2600, "\(build) \(act): \(moment.quads)")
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

    /// The triangles a solid is cut into, by the drawing they come from.
    private func drawn(_ solid: Solid, drawings: Int) -> [Int: [Triangle]] {
        var tracer = Tracer(corner: .zero, size: V2(1, 1), tiles: (0..<drawings).map { Tile(corner: V2(Float($0), 0), size: V2(0.99, 1)) })
        tracer.trace([solid])
        let from = tracer.strips.source, p = tracer.strips.target
        var out: [Int: [Triangle]] = [:]
        for k in stride(from: 0, to: p.count - 3, by: 2) where (k...(k + 3)).allSatisfy({ Int(from[$0].x) == Int(from[k].x) }) {
            for t in [Triangle(a: p[k], b: p[k + 1], c: p[k + 2]), Triangle(a: p[k + 1], b: p[k + 3], c: p[k + 2])] where abs(t.area) > 0.001 { out[Int(from[k].x), default: []].append(t) }
        }
        return out
    }

    /// Lines combed into hair end where the hair does, from every side and with the head turned either way from behind:
    /// at its outline, which hugging the head squeezes more than the lines just inside it, and at the border, which some of them reach past.
    @Test(arguments: PersonLook.hairNames.indices) func hairLinesStayOnTheHair(hair: Int) {
        let poses = stride(from: 0, to: 360, by: 10).map { (Float($0), Float?.none) } + stride(from: -30, through: 30, by: 3).map { (Float(180), Float?.some(Float($0))) }
        for hat in [[], [Garment.beret]] {
            let one = PersonLife(PersonLook(hair: hair), wearing: [Garment.trousers, .boots, .jumper] + hat), drawings = one.cutouts.count
            for (heading, head) in poses {
                one.settle(at: .zero, heading: heading)
                one.interest = head.map { let a = (heading + $0).radians; return .point(V3(sin(a) * 2000, 95, cos(a) * 2000)) } ?? .nothing
                var solids: [Solid] = []
                for _ in 0..<20 { solids = one.live(1 / 60) }
                for s in solids where s.cut != nil && !s.strokes.isEmpty {
                    // Whatever the fill or the ink line covers is inside.
                    let parts = drawn(s, drawings: drawings), paint = (parts[s.fill] ?? []) + (s.ink.flatMap { parts[$0.cutout] } ?? [])
                    let out = Set(s.strokes.map(\.ink)).flatMap { parts[$0] ?? [] }.flatMap { [$0.a, $0.b, $0.c] }.filter { q in !paint.contains { $0.covers(q) } }
                    #expect(out.isEmpty, "\(PersonLook.hairNames[hair]) \(hat.map(\.name)) at \(heading)°, head turned by \(head ?? 0)°: \(out.count) corners of its lines lie outside")
                }
            }
        }
    }

    @Test(arguments: PersonLook.hairNames.indices) func hairStaysOffTheFace(hair: Int) {
        for hat in [[], [Garment.beanie], [.raincoat]] {
            let one = PersonLife(PersonLook(hair: hair), wearing: [Garment.trousers, .boots] + [.jumper] + hat)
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
                        // Arms, legs and tails. The paws under a loafing cat may lack a little, because nobody sees them. What's open has no paint of its own.
                        if s.form == .tube, s.ends != .zero, !s.open { #expect(holes(s) <= 3, "\(name) at \(turn * 30)°, solid \(s.id)") }
                    }
                }
            }
        }
        for act in CatAct.allCases { let cat = CatLife(CatLook()); watch("cat, \(act)", cat) { cat.settle(at: .zero, heading: $0, act) } }
        for act in PersonAct.allCases { let one = PersonLife(PersonLook(hair: 7, outfit: 1)); watch("person, \(act)", one) { one.settle(at: .zero, heading: $0, act) } }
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
                    // Hair is 925 and up, hats and hoods 600 to 699, as `PersonDrawing` numbers them.
                    if act != .sleep { #expect(top(solids, 925...999) < top(solids, 600...699) + 0.5, "\(head), \(build), \(act)") }
                }
            }
        }
    }

    @Test func everyHairdoIsAnotherOne() {
        let shapes = PersonLook.hairNames.indices.map { i -> [Float] in
            let one = PersonLife(PersonLook(hair: i))
            one.settle(at: .zero, heading: 30)
            let hair = one.live(1 / 60).filter { (925...999).contains($0.id) || (800...899).contains($0.id) }.flatMap(\.rings)
            return [Float(hair.count), hair.map(\.at.y).max()!, hair.map(\.at.y).min()!, hair.map(\.at.x).max()!].map { ($0 * 10).rounded() }
        }
        #expect(Set(shapes).count == shapes.count)
    }

    @MainActor @Test func cardsShowAllOfIt() {
        for id in Self.everything {
            let doll = Mannequin([Clothes(id, Cloth(.dots, 12, 0))]), box = doll.box
            var tracer = Tracer(corner: .zero, size: V2(1, 1), tiles: doll.cutouts.map { _ in Tile(corner: .zero, size: V2(1, 1)) })
            let solids = doll.live(1 / 60)
            #expect(Set(solids.map(\.id)).count == solids.count, "\(id): two parts share an id")
            tracer.trace(solids)
            let all = tracer.strips.target, low = all.reduce(all[0], simd_min), high = all.reduce(all[0], simd_max)
            #expect(Float(box.minX) < low.x && Float(box.maxX) > high.x && Float(box.minY) < low.y && Float(box.maxY) > high.y, "\(id) is cut off")
            #expect(max(high.x - low.x, high.y - low.y) > Float(box.width) * 0.45, "\(id) is lost on its card")
        }
    }
}

@Suite struct SheetTests {
    /// Cloth once round is drawn three times side by side, so that it goes on past its ends. At the back seam two of them each cover a part of
    /// the same pixel, and the two parts must still cover all of it.
    @Test func nothingShowsThroughTheBackSeam() {
        // 112.5 pixels once round, so that the seams lie inside pixels.
        let around: CGFloat = 37.5, sheet = Sheet([.wrapped(around: around, 10) { pen in
            pen.c.setFillColor(CGColor(gray: 0.4, alpha: 1))
            pen.c.fill(CGRect(x: -around / 2, y: -1, width: around, height: 12))
        }], density: 3)
        let image = sheet.image, w = image.width, h = image.height, tile = sheet.tiles[0]
        var px = [UInt8](repeating: 0, count: w * h * 4)
        px.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h)) }
        // The pixels of the cloth, without the outermost ones.
        let left = Int(tile.corner.x * Float(w) + 0.5), top = Int((1 - tile.corner.y) * Float(h) + 0.5)
        let wide = Int(tile.size.x * Float(w) + 0.5), high = Int(-tile.size.y * Float(h) + 0.5)
        var thinnest: [Int: UInt8] = [:]
        for x in (left + 1)..<(left + wide - 1) {
            for y in (top + 1)..<(top + high - 1) { thinnest[x] = min(thinnest[x] ?? 255, px[(y * w + x) * 4 + 3]) }
        }
        let open = thinnest.filter { $0.value < 255 }.sorted { $0.key < $1.key }
        #expect(open.isEmpty, "columns one can see through: \(open)")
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
