import CoreGraphics
import HearthFigure
import HearthPuppet
import SonechkoArt
import Testing
import simd

private let acts: [PersonAct] = [.idle, .walk, .sleep, .cheer, .wave, .dance]

@Suite struct BabyTests {
    private let look = PersonLook(build: .baby, skin: 2, hairColor: 2)

    private func live(_ one: any Somebody, _ seconds: Float) { for _ in 0..<Int(seconds * 60) { _ = one.live(1 / 60) } }

    @Test(arguments: acts) func changesWithoutAJump(from: PersonAct) {
        for to in acts where to != from {
            let baby = BabyLife(look, seed: 2)
            baby.settle(at: .zero, from)
            let worst = follow(baby, slides: { baby.slides }, seconds: 6) { if to == .walk { baby.go(to: V2(90, 40)) } else { baby.begin(to) } }
            #expect(worst.jump < 8, "\(from) to \(to)")
            #expect(worst.slide < 1, "\(from) to \(to)")
            #expect(baby.act == (to == .walk ? .idle : to))
        }
    }

    @Test func crawlsWithHandsAndKneesThatStayWhereTheyArePut() {
        let baby = BabyLife(look)
        baby.settle(at: .zero, .walk)
        baby.go(to: V2(150, 30), heading: -40, then: .wave)
        var stands: [Int] = [], slide: Float = 0
        for _ in 0..<360 {
            _ = baby.live(1 / 60)
            guard baby.act == .walk else { continue }
            stands.append(baby.slides.count)
            slide = max(slide, baby.slides.max() ?? 0)
        }
        #expect(stands.count > 120 && slide < 0.1)
        // Two of the four carry it, except in the moment when one takes over from another.
        #expect(stands.dropFirst().allSatisfy { $0 > 0 } && stands.filter { $0 < 2 }.count * 8 < stands.count, "\(stands)")
        #expect(baby.act == .wave && abs(baby.heading + 40) < 1)
        #expect(simd_distance(baby.place, V2(150, 30)) < 1)
    }

    @Test(arguments: BabyLife.Habit.allCases) func findsSomethingToDo(habit: BabyLife.Habit) {
        let baby = BabyLife(look, seed: 5)
        baby.settle(at: .zero)
        live(baby, 0.5)
        let sitting = baby.joints[2].y
        var high = sitting, low = sitting
        let worst = follow(baby, slides: { [] }, seconds: 7) { baby.play(habit) }
        baby.play(habit)
        for _ in 0..<240 {
            _ = baby.live(1 / 60)
            high = max(high, baby.joints[2].y)
            low = min(low, baby.joints[2].y)
        }
        #expect(worst.jump < 8)
        // Only one of them gets it onto its feet, and it doesn't stay there.
        #expect((high > sitting + 8) == (habit == .stand))
        live(baby, 3)
        #expect(baby.act == .idle && abs(baby.joints[2].y - sitting) < 6)
    }

    @Test func getsTiredOfStandingByItself() {
        let baby = BabyLife(look, seed: 1)
        baby.settle(at: .zero)
        var stood = 0, high = false
        for _ in 0..<(60 * 180) {
            _ = baby.live(1 / 60)
            let up = baby.joints[2].y > 68
            if up, !high { stood += 1 }
            high = up
        }
        #expect((2...9).contains(stood), "\(stood) times in three minutes")
        #expect(baby.place == .zero)
    }

    @Test func applaudsItselfForSittingDown() {
        let baby = BabyLife(look)
        baby.settle(at: .zero)
        baby.play(.stand)
        var apart: [Float] = []
        for _ in 0..<420 {
            _ = baby.live(1 / 60)
            apart.append(simd_distance(baby.joints[3], baby.joints[4]))
        }
        #expect(apart[..<240].min()! > 20 && apart[270...].min()! < 12)
    }

    @Test func climbsIntoItsCotAndOutAgain() {
        let baby = BabyLife(look)
        baby.settle(at: V2(60, 30))
        baby.sit(at: V2(0, -60), height: 60, from: V2(0, 40), .sleep)
        var early = false
        var worst = follow(baby, slides: { early = early || baby.act == .sleep && baby.height < 60; return baby.slides }, seconds: 9) {}
        #expect(worst.jump < 8 && !early)
        #expect(baby.act == .sleep && baby.height == 60 && baby.isUp && baby.lying > 0.97)
        #expect(simd_distance(baby.place, V2(0, -60)) < 0.01)
        worst = follow(baby, slides: { baby.slides }, seconds: 9) { baby.go(to: V2(80, 40)) }
        #expect(worst.jump < 8)
        #expect(baby.act == .idle && baby.height == 0 && !baby.isUp && baby.lying < 0.01)
        #expect(simd_distance(baby.place, V2(80, 40)) < 1)
    }

    @Test func climbsFromWhereItAlreadySits() {
        let baby = BabyLife(look)
        baby.settle(at: V2(0, 40))
        baby.sit(at: V2(0, -60), height: 60, from: V2(0, 40), .sleep)
        live(baby, 8)
        #expect(baby.act == .sleep && baby.height == 60)
    }

    @Test(arguments: [1.6, 2.4, 3, 3.6, 4.2] as [Float]) func neverStaysHalfWayUp(moment: Float) {
        for changesItsMind in [true, false] {
            let baby = BabyLife(look)
            baby.settle(at: V2(0, 40), heading: 180, .walk)
            baby.sit(at: V2(0, -60), height: 60, from: V2(0, 40), .sleep)
            live(baby, moment - 1.5)
            if changesItsMind { baby.go(to: V2(50, 60)) } else { baby.begin(.cheer) }
            live(baby, 8)
            #expect(baby.height == (changesItsMind ? 0 : 60) || !changesItsMind && baby.height == 0 && !baby.isUp, "\(moment)")
            #expect(baby.act == (changesItsMind ? .idle : .cheer))
        }
    }

    @Test func isTooYoungForMostThings() {
        let baby = BabyLife(look)
        baby.settle(at: .zero)
        for act in PersonAct.allCases where !acts.contains(act) && act != .sit {
            baby.begin(.wave)
            baby.begin(act)
            #expect(baby.act == .idle)
        }
        #expect(baby.lap == nil)
    }

    @Test func everybodyCanBeAskedTheSame() {
        for one in [PersonLife(PersonLook()), BabyLife(look)] as [any Somebody] {
            one.settle(at: V2(-40, 0))
            one.interest = .us
            one.mood = .surprised
            one.go(to: V2(60, 20), heading: 30)
            #expect(one.act == .walk)
            live(one, 6)
            #expect(one.act == .idle && abs(one.heading - 30) < 1 && simd_distance(one.place, V2(60, 20)) < 1)
            one.sit(at: V2(0, -30), height: 30, from: V2(0, 30), .sleep)
            live(one, 9)
            #expect(one.act == .sleep && one.isUp && one.lying > 0.97)
            one.begin(.wave)
            live(one, 3)
            one.turn(to: 0)
            #expect(one.act == .wave)
        }
    }

    @Test func keepsItsHandsBesideItsFaceWhenItCheers() {
        for act in [PersonAct.cheer, .wave] {
            let baby = BabyLife(look)
            baby.settle(at: .zero, act)
            var clear = 0
            for frame in 0..<300 {
                _ = baby.live(1 / 60)
                let head = baby.joints[2], hand = baby.joints[4]
                // As far out as half the head and half a fist.
                if frame > 30, abs(hand.x - head.x) > 31 { clear += 1 }
            }
            #expect(clear > 250, "\(act): \(clear) of 270 frames")
        }
    }

    @MainActor @Test func standsOnFeetThatCanBeSeen() throws {
        let baby = BabyLife(look)
        baby.settle(at: .zero)
        baby.play(.stand)
        for _ in 0..<150 { _ = baby.live(1 / 60) }
        #expect(baby.joints[2].y > 68)
        // Skin, and not only ink, where the feet are.
        let picture = try #require(Portrait.image(baby, box: CGRect(x: -20, y: -3, width: 40, height: 8), width: 40, scale: 2))
        var px = [UInt8](repeating: 0, count: picture.width * picture.height * 4)
        let paper = try #require(CGContext(data: &px, width: picture.width, height: picture.height, bitsPerComponent: 8, bytesPerRow: picture.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        paper.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
        var skin = 0
        for i in stride(from: 0, to: px.count, by: 4) where px[i + 3] > 250 {
            let off = [Int(px[i]) - 0xE9, Int(px[i + 1]) - 0xB8, Int(px[i + 2]) - 0x8F].map(abs).max()!
            if off < 30 { skin += 1 }
        }
        #expect(skin > 120, "\(skin) pixels of skin")
    }

    @Test func swaysButStaysOnItsBottom() {
        let baby = BabyLife(look, seed: 3)
        baby.settle(at: .zero)
        baby.interest = .us
        var low = [V3](repeating: V3(repeating: .infinity), count: 3), high = low.map { -$0 }
        for _ in 0..<900 {
            _ = baby.live(1 / 60)
            for i in 0..<3 { low[i] = simd_min(low[i], baby.joints[i]); high[i] = simd_max(high[i], baby.joints[i]) }
        }
        #expect(high[2].x - low[2].x > 4)
        #expect(high[0].x - low[0].x < 4)
        #expect(high[0].y - low[0].y < 2)
    }

    @Test func fitsIntoItsPictures() {
        let baby = BabyLife(look)
        for act in [PersonAct.idle, .wave, .cheer, .dance] {
            baby.settle(at: .zero, act)
            for _ in 0..<200 {
                _ = baby.live(1 / 60)
                let all = baby.joints.map { SIMD2(Double($0.x * baby.size), Double($0.y * baby.size)) }
                #expect(all.allSatisfy { BabyLife.whole.contains(.init(x: $0.x, y: $0.y)) })
                #expect(BabyLife.bust.insetBy(dx: 12, dy: 18).contains(.init(x: all[2].x, y: all[2].y)), "\(act)")
            }
        }
    }

    @Test func theSameSeedGivesTheSameFilm() {
        func end() -> [V3] {
            let baby = BabyLife(look, seed: 4)
            baby.settle(at: .zero)
            live(baby, 20)
            baby.go(to: V2(100, 30), then: .dance)
            live(baby, 5)
            return baby.joints
        }
        #expect(end() == end())
    }

    @Test(arguments: Cloth.Pattern.allCases) func everyOnesieCanBeDrawn(pattern: Cloth.Pattern) {
        let baby = BabyLife(PersonLook(build: .baby, skin: pattern.rawValue.count % 6), cloth: Cloth(pattern, 3, 20))
        for act in acts {
            baby.settle(at: .zero, heading: 30, act)
            for _ in 0..<20 { _ = baby.live(1 / 60) }
            let moment = cut(baby, baby.live(1 / 60))
            #expect(moment.whole && moment.quads > 300 && moment.quads < 2200, "\(act): \(moment.quads)")
        }
    }
}
