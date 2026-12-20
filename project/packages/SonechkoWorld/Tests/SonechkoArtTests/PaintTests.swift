import CoreGraphics
import Foundation
import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import Testing

// Can a glance tell things apart? All of it is measured from the drawings, without the ink line.

private let book = World.book
private let items = book.chainOrder.flatMap { book.chains[$0]!.items }.map { book[$0] }
private let goods = items.filter { PaintBox.chains[$0.chain.rawValue] != nil }
private let workers = items.filter(\.isProducer)
/// Goods, parts, treats and helpers: everything that lies on the board without a mat.
private let loose = items.filter { !$0.isProducer }
private let looks = Dictionary(uniqueKeysWithValues: loose.map { ($0.id, Look($0.id.rawValue)) })

private func signature(_ item: Item) -> Tone { PaintBox.chains[item.chain.rawValue]!.main }
private func percent(_ v: Double) -> String { "\(Int((v * 100).rounded()))%" }

@Test func everyThingWearsTheColourOfItsFamily() {
    #expect(goods.count == 133)
    for item in goods {
        let own = looks[item.id]!.share(of: signature(item))
        #expect(own >= 0.45, "\(item.name): \(percent(own))")
    }
}

@Test func nothingBorrowsTheColourOfAnotherFamily() {
    for item in goods {
        for (chain, box) in PaintBox.chains where chain != item.chain.rawValue {
            let share = looks[item.id]!.share(of: box.main, besides: signature(item))
            #expect(share <= 0.3, "\(item.name): \(percent(share)) \(chain)")
        }
    }
}

@Test(arguments: [Hue.sageDark, Hue.sagePale]) func thingsStandOffTheBoard(board: Tone) {
    for item in loose {
        let contrast = looks[item.id]!.contrast(to: board)
        #expect(contrast >= 15, "\(item.name): \(contrast)")
    }
}

/// Through the paper you can tell what waits there, and at the same time that it isn't free yet.
@Test func paperShowsWhatItWraps() {
    let board = Lab(Hue.sagePale), paper = glance([(.tissue, 98, 50)])
    for item in loose {
        let id = item.id.rawValue, inside = glance([(.item(id), 70, 50)]), shown = glance(wrapped(id))
        let seen = inside.indices.filter { inside[$0].distance(to: board) > 3 }.map { shown[$0].distance(to: paper[$0]) }
        let strength = seen.reduce(0, +) / Double(seen.count), wrapping = change(glance([(.item(id), 88, 50)]), shown).mean
        #expect(strength >= 9, "\(item.name) fades to \(strength)")
        #expect(wrapping >= 8, "\(item.name) looks free: \(wrapping)")
    }
}

@Test func everyLevelIsAClearStep() {
    for (item, next) in zip(loose, loose.dropFirst()) where item.chain == next.chain {
        let step = looks[item.id]!.distance(to: looks[next.id]!)
        #expect(step >= 0.55, "\(item.name) and \(next.name): \(step)")
    }
}

/// Two levels further on there's still no going back to the same picture.
@Test func noLevelRepeatsAnother() {
    for (i, a) in loose.enumerated() {
        for b in loose[(i + 1)...] where a.chain == b.chain {
            let distance = looks[a.id]!.distance(to: looks[b.id]!)
            #expect(distance >= 0.35, "\(a.name) and \(b.name): \(distance)")
        }
    }
}

/// Treats lie on a doily, which this can't see, so they may come a little closer.
@Test func strangersDoNotLookAlike() {
    for (i, a) in loose.enumerated() {
        for b in loose[(i + 1)...] where a.chain != b.chain {
            let distance = looks[a.id]!.distance(to: looks[b.id]!)
            #expect(distance >= (a.isTreat || b.isTreat ? 0.5 : 0.55), "\(a.name) and \(b.name): \(distance)")
        }
    }
}

@Test func thingsFillTheirCell() {
    for item in goods {
        let length = looks[item.id]!.length
        #expect((0.6...0.97).contains(length), "\(item.name): \(percent(length))")
    }
    for item in loose { #expect(looks[item.id]!.cover >= 0.15, "\(item.name) covers \(percent(looks[item.id]!.cover))") }
}

@Test func producersGrowInPlainSight() {
    for item in workers {
        guard let next = item.next else { continue }
        let growth = change(glance(producer(item.id.rawValue)), glance(producer(next.rawValue)))
        #expect(growth.mean >= 11 && growth.repainted >= 0.45, "\(item.name) and \(book[next].name): \(growth.mean), \(percent(growth.repainted)) repainted")
    }
}

/// The mat has the colours of what comes out, and so has the producer. They still have to come apart.
@Test func producersStandOffTheirMat() {
    let board = Lab(Hue.sagePale)
    for item in workers {
        let floor = glance([mat(item.id.rawValue)]), whole = glance(producer(item.id.rawValue))
        let standing = floor.indices.filter { floor[$0].distance(to: board) > 3 }.map { floor[$0].distance(to: whole[$0]) }.filter { $0 > 0.5 }
        let mean = standing.reduce(0, +) / Double(standing.count)
        #expect(mean >= 10, "\(item.name): \(mean)")
    }
}

@Test func everyMakerHasEightLooks() {
    for chain in book.families { #expect(book.chains[chain]!.items.map { book[$0].isProducer } == [false, false, false] + Array(repeating: true, count: 8), "\(chain)") }
}

/// Lids, shutters and snails have to show by themselves, on the same mat and without any fading.
@Test func restingShows() {
    for item in workers {
        let id = item.id.rawValue, mean = change(glance(producer(id)), glance(producer(id, rests: true))).mean
        #expect(mean >= 2, "\(item.name): \(mean)")
    }
}

/// At the size of a cell, each piece that's in has to light up its own button.
@Test func everyPieceLightsAButton() {
    func gold(_ bits: Int) -> Int {
        let seen = pixels(50, 20) { c in c.scaleBy(x: 0.5, y: 0.5); Sprite.ornament(.buttons(bits)).draw(in: c) }
        return (0..<seen.count / 4).count { Int(seen[$0 * 4]) - Int(seen[$0 * 4 + 2]) > 80 }
    }
    for bits in 0..<8 { for piece in 0..<3 where bits & (1 << piece) == 0 { #expect(gold(bits | 1 << piece) - gold(bits) >= 8, "piece \(piece) after \(bits)") } }
}

@Test func signaturesStayApart() {
    let all = Array(PaintBox.chains)
    for (i, a) in all.enumerated() {
        for b in all[(i + 1)...] {
            #expect(Lab(a.value.main).distance(to: Lab(b.value.main)) >= 18, "\(a.key) and \(b.key)")
            for red in [true, false] {
                let distance = Lab.blind(a.value.main, to: red).distance(to: .blind(b.value.main, to: red))
                #expect(distance >= 9, "\(a.key) and \(b.key) for a \(red ? "red" : "green")-blind eye: \(distance)")
            }
        }
    }
}

@Test func matsSayWhatComesOut() {
    for item in workers {
        guard case let .producer(drops, _, _, _) = item.role else { continue }
        var makes: [PaintBox] = []
        for entry in drops.entries { if let box = PaintBox.chains[book[entry.item].chain.rawValue], !makes.contains(box) { makes.append(box) } }
        #expect(PaintBox.made(by: item.id.rawValue) == makes, "\(item.name)")
    }
}

/// The app cuts every picture off at the edge of its canvas.
@Test func nothingIsCutOff() {
    for sprite in items.map({ Sprite.item($0.id.rawValue) }) + workers.flatMap({ [.mat($0.id.rawValue, ready: true), .resting($0.id.rawValue)] }) + [.doily, .tissue, .bubble, .ornament(.buttons(5)), .ornament(.sunBadge)] {
        #expect(spill(sprite) <= 1, "\(sprite)")
    }
}
