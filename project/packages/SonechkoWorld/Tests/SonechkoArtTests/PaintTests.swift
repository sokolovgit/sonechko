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
    #expect(goods.count == 127)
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
    for item in goods {
        let contrast = looks[item.id]!.contrast(to: board)
        #expect(contrast >= 15, "\(item.name): \(contrast)")
    }
}

@Test func everyLevelIsAClearStep() {
    for (item, next) in zip(goods, goods.dropFirst()) where item.chain == next.chain {
        let step = looks[item.id]!.distance(to: looks[next.id]!)
        #expect(step >= 0.6, "\(item.name) and \(next.name): \(step)")
    }
}

@Test func strangersDoNotLookAlike() {
    for (i, a) in loose.enumerated() {
        for b in loose[(i + 1)...] where a.chain != b.chain {
            let distance = looks[a.id]!.distance(to: looks[b.id]!)
            #expect(distance >= 0.6, "\(a.name) and \(b.name): \(distance)")
        }
    }
}

@Test func thingsFillTheirCell() {
    for item in goods {
        let length = looks[item.id]!.length
        #expect((0.6...0.97).contains(length), "\(item.name): \(percent(length))")
    }
}

@Test func producersGrowInPlainSight() {
    for item in workers {
        guard let next = item.next else { continue }
        let change = zip(glance(item.id.rawValue), glance(next.rawValue)).map { $0.distance(to: $1) }, count = Double(change.count)
        let mean = change.reduce(0, +) / count, repainted = Double(change.filter { $0 > 10 }.count) / count
        #expect(mean >= 8 && repainted >= 0.35, "\(item.name) and \(book[next].name): \(mean), \(percent(repainted)) repainted")
    }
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
    for sprite in items.map({ Sprite.item($0.id.rawValue) }) + workers.map({ .mat($0.id.rawValue, ready: true) }) + [.doily] {
        #expect(spill(sprite) <= 1, "\(sprite)")
    }
}
