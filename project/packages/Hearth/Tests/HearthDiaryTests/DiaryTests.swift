import Foundation
import HearthCore
@testable import HearthDiary
import Testing

private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000.123456)

private let book: Rulebook = {
    var b = Balance()
    b.rows = 3
    b.columns = 4
    b.rowsByChapter = [3]
    let cells: [StartCell] = [.item("bag.1"), .item("yarn.1"), .item("yarn.1")] + Array(repeating: .empty, count: 9)
    return Rulebook(
        chains: [
            Chain("yarn", "Yarn", [.init("Fluff"), .init("Ball"), .init("Scarf"), .init("Jumper")]),
            Chain("bag", "Bag", [.init("Bag", "", .producer(Workshop(makes: ["yarn"], odds: [3, 1])))]),
        ],
        chapters: [Chapter("a", "A", reward: Reward(), parts: [Part(["yarn"], [Project("rug", "Rug", by: "x", needs: ["yarn.4"], reward: Reward(xp: 10))])])],
        tastes: [Taste("x", from: 0, likes: ["yarn"], lines: ["Hi"])], start: cells, balance: b, runGifts: LootTable([(.give(.coins, 2), 1)])
    )
}()

/// Mostly sensible moves with odd and refused ones in between.
private func game(moves: Int) -> (Session, Engine) {
    var engine = Engine(book: book, seed: 5, now: t0), time = t0, entries: [Entry] = [], dice = SeededRandom(seed: 9)
    let opening = Opening(game: "test", phone: "test", time: t0, state: engine.state)
    for _ in 0..<moves {
        time.addTimeInterval(dice.unit() * 7.3)
        let a = Int(dice.next() % 12), b = Int(dice.next() % 12), spots = engine.state.cells.indices
        let bag = spots.first { engine.item(at: $0)?.isProducer == true } ?? 0
        let pair = spots.lazy.flatMap { x in spots.map { (x, $0) } }.first { engine.canMerge($0, $1) } ?? (a, b)
        let odd: [Action] = [.tap(a), .merge(from: a, to: b), .move(from: a, to: b), .sell(a), .undo, .popBubble(a), .keepBubble(b), .tick, .stow(a, slot: nil), .unstow(slot: a % 5, to: b)]
        let action: Action = dice.chance(0.4) ? .tap(bag) : dice.chance(0.5) ? .merge(from: pair.0, to: pair.1) : odd[Int(dice.next() % UInt64(odd.count))]
        engine.perform(action, at: time)
        entries.append(Entry(time, .move(action)))
    }
    return (Session(opening: opening, entries: entries), engine)
}

private func inEmptyFolder(_ body: (URL) async throws -> Void) async rethrows {
    let folder = URL.temporaryDirectory.appending(path: "diary-\(UUID())")
    defer { try? FileManager.default.removeItem(at: folder) }
    try await body(folder)
}

@Test func aSessionPlayedAgainEndsTheSameWay() async throws {
    let (session, engine) = game(moves: 600)
    #expect(engine.state.stats.taps > 50)
    try await inEmptyFolder { folder in
        let writer = DiaryWriter(folder: folder)
        await writer.open(session.opening)
        for entry in session.entries { await writer.write(entry) }
        await writer.close()
        let file = try #require(FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).first)
        let read = try Session(data: Data(contentsOf: file))
        #expect(read.entries == session.entries)
        #expect(read.replay(book).state == engine.state)
    }
}

@Test func notesAndEventsSurviveTheTrip() throws {
    for what: Entry.What in [.event("open", "shop"), .event("bye", nil), .note("Too loud ☀️\nreally", picture: "a.jpg"), .note("No picture", picture: nil), .move(.giveProject("rug"))] {
        let entry = Entry(t0, what), data = try JSONEncoder().encode(entry)
        #expect(!data.contains(UInt8(ascii: "\n")))
        #expect(try JSONDecoder().decode(Entry.self, from: data) == entry)
    }
}

@Test func aHandOverFromBeforeItSaidWhichPieceStillReads() throws {
    let old = Data(#"{"giveWish":{"_0":5}}"#.utf8)
    #expect(try JSONDecoder().decode(Action.self, from: old) == .giveWish(5))
    #expect(try JSONEncoder().encode(Action.giveWish(5)) == old, "without a piece it's written as before")
    #expect(try JSONDecoder().decode(Action.self, from: JSONEncoder().encode(Action.giveProject("rug", from: 3))) == .giveProject("rug", from: 3))
}

@Test func aCrashKeepsEverythingBeforeTheLastLine() throws {
    let (session, _) = game(moves: 20)
    var data = Data()
    data.append(try JSONEncoder().encode(session.opening))
    for e in session.entries { data.append(UInt8(ascii: "\n")); data.append(try JSONEncoder().encode(e)) }
    let read = try Session(data: data.dropLast(9))
    #expect(read.entries == session.entries.dropLast())
    #expect(!read.saidGoodbye)
}

@Test func aSessionFromBeforeANewRuleStillOpens() throws {
    let (session, _) = game(moves: 20)
    var opening = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(session.opening)) as? [String: Any])
    var state = try #require(opening["state"] as? [String: Any])
    state["lately"] = nil
    opening["state"] = state
    var data = try JSONSerialization.data(withJSONObject: opening)
    for e in session.entries { data.append(UInt8(ascii: "\n")); data.append(try JSONEncoder().encode(e)) }
    #expect(throws: (any Error).self) { try Session(data: data) }
    let read = try Session(data: data, fresh: Engine(book: book, seed: 1, now: t0).state)
    #expect(read.opening.state.lately == [] && read.entries == session.entries)
}

@Test func theOldestSessionsMakeRoom() async throws {
    try await inEmptyFolder { folder in
        let writer = DiaryWriter(folder: folder, limit: 3000)
        for i in 0..<6 {
            await writer.open(Opening(game: "\(i)", phone: "", time: t0.addingTimeInterval(Double(i) * 60), state: game(moves: 0).1.state))
            await writer.keep(Data(count: 900), named: "picture-\(i).jpg")
            await writer.close()
            try await Task.sleep(for: .milliseconds(15))
        }
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        #expect(names.contains("picture-5.jpg"))
        #expect(!names.contains("picture-0.jpg"))
    }
}

@Test func aFingerprintIsTheSameOnEveryPhoneAndChangesWithTheBoard() {
    let state = game(moves: 30).1.state
    #expect(Fingerprint.of(state) == Fingerprint.of(game(moves: 30).1.state))
    #expect(Fingerprint.of(state).count == 16)
    var richer = state, moved = state
    richer.coins += 1
    moved.cells.swapAt(0, 11)
    #expect(Set([Fingerprint.of(state), Fingerprint.of(richer), Fingerprint.of(moved)]).count == 3)
    #expect(Fingerprint.fnv1a("a") == 0xaf63_dc4c_8601_ec8c, "the same number in every run, unlike Swift's own hashes")
}
