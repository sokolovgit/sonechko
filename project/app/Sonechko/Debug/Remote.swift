#if targetEnvironment(simulator)
import Foundation
import HearthCore
import HearthFigure
import HearthPuppet
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit
import SwiftUI

/// Lets a script on the Mac drive the app in the simulator through two files:
/// it reads commands from Documents/remote/in.txt (one per line) and writes what happened to Documents/remote/out.json.
enum Remote {
    private static let folder = URL.documentsDirectory.appending(path: "remote")

    static func start(_ store: GameStore) {
        if ProcessInfo.processInfo.arguments.contains("-fresh") { store.startOver() }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let input = folder.appending(path: "in.txt")
        // Commands left over from an earlier run are dropped, ones sent during launch are kept.
        let sent = (try? FileManager.default.attributesOfItem(atPath: input.path))?[.modificationDate] as? Date
        if let sent, Date.now.timeIntervalSince(sent) > 10 { try? FileManager.default.removeItem(at: input) }
        Task {
            // A test can't write files for the app, so it brings its commands along: -remote "skip;scene 1 3"
            let words = ProcessInfo.processInfo.arguments
            if let i = words.firstIndex(of: "-remote"), words.indices.contains(i + 1) { for line in words[i + 1].split(separator: ";") { await run(line.split(separator: " ").map(String.init), store) } }
            while true {
                if let text = try? String(contentsOf: input, encoding: .utf8) {
                    try? FileManager.default.removeItem(at: input)
                    cues = []
                    for line in text.split(separator: "\n") { await run(line.split(separator: " ").map(String.init), store) }
                    report(store)
                }
                try? await Task.sleep(for: .seconds(0.08))
            }
        }
    }

    private static var hits: [String] = []
    /// Every cue since the last report, to check that nothing sounds twice.
    private static var cues: [String] = []
    static func heard(_ cue: Cue) { cues.append("\(cue)") }

    private static func spot(_ s: String) -> Spot { Int(s) ?? 0 }

    private static func run(_ words: [String], _ store: GameStore) async {
        func word(_ i: Int) -> String { words.count > i ? words[i] : "" }
        switch word(0) {
        case "wait": try? await Task.sleep(for: .seconds(Double(word(1)) ?? 1))
        case "go": store.go(Screen(rawValue: word(1)) ?? .home)
        case "goon": store.goOn() // the doorbell's "Open the door"
        case "touch": // touch X Y: a finger on the house, in screen points
            let at = CGPoint(x: Double(word(1)) ?? 0, y: Double(word(2)) ?? 0)
            store.home.tap(at: at)
        case "buyshape": // buyshape bed 3: a shape for coins, the way the brush buys it
            if let piece = Furnishing.byProject[word(1)] { store.buyShape(Int(word(2)) ?? 3, of: piece) }
        case "next": store.finishMoment()
        case "skip": // ends every queued moment
            for _ in 0..<12 where store.moment != nil { store.finishMoment(); try? await Task.sleep(for: .seconds(0.05)) }
        case "select": store.selected = Int(word(1))
        case "tap": store.selected = spot(word(1)); store.send(.tap(spot(word(1))))
        case "merge": store.send(.merge(from: spot(word(1)), to: spot(word(2))))
        case "move": store.send(.move(from: spot(word(1)), to: spot(word(2))))
        case "drag": // drag FROM TO, drag FROM storage, drag FROM table, or drag FROM card (the first card that wants it): a real finger path through the touch code
            let item = store.engine.item(at: spot(word(1)))?.id
            let card: BoardAnchor? = item.flatMap { item in store.engine.openProjects.first { store.engine.needs(of: $0).contains(item) }.map { .project($0.id) } ?? store.state.wishes.first { $0.needs.contains(item) }.map { .wish($0.id) } }
            let anchors: [String: BoardAnchor] = ["storage": .storage, "table": .table, "card": card ?? .home]
            let a = store.board.point(spot(word(1))), b = anchors[word(2)].map(store.anchor) ?? store.board.point(spot(word(2)))
            store.board.press(at: a)
            for i in 1...14 {
                let t = CGFloat(i) / 14
                store.board.drag(to: CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - 26 - a.y) * t))
                try? await Task.sleep(for: .seconds(0.016))
            }
            store.board.release()
        case "press":
            store.board.press(at: store.board.point(spot(word(1))))
            try? await Task.sleep(for: .seconds(0.05))
            store.board.release()
        case "hold": store.board.press(at: store.board.point(spot(word(1)))) // until "release"
        case "release": store.board.release()
        case "pairs": store.board.hintAtPair(glowing: true)
        case "hit": // which view would get a touch here?
            let p = CGPoint(x: Double(word(1)) ?? 0, y: Double(word(2)) ?? 0)
            let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
            let view = window?.hitTest(p, with: nil)
            hits.append("\(Int(p.x)),\(Int(p.y)): \((view as? SKView)?.scene.map { "\(type(of: $0))" } ?? view.map { "\(type(of: $0))" } ?? "nothing")")
        case "use": store.send(.use(from: spot(word(1)), on: spot(word(2))))
        case "give": store.conjure(Array(words.dropFirst()))
        case "undo": store.send(.undo)
        case "double": store.send(.setDouble(!store.state.isDouble))
        case "boost": // boost joker 12, boost paws
            if let booster = Booster(rawValue: word(1)) { store.grantBooster(booster); store.send(.useBooster(booster, on: words.count > 2 ? spot(word(2)) : nil)) }
        case "belt": for booster in Booster.allCases { store.grantBooster(booster) }
        case "warm": store.warm(spot(word(1)), Int(word(2)) ?? 10)
        case "serve": store.send(.serve(vessel: spot(word(1)), taste: spot(word(2))))
        case "state": break // only prints
        case "sell": store.send(.sell(spot(word(1))))
        case "stow": store.send(.stow(spot(word(1)), slot: nil))
        case "unstow": store.send(.unstow(slot: spot(word(1)), to: nil))
        case "doorstep": store.send(.takeFromDoorstep)
        case "wish": if let w = store.state.wishes.first(where: { store.engine.spots(for: $0.needs) != nil }) { store.send(.giveWish(w.id)) }
        case "project": store.send(.giveProject(ProjectID(word(1))))
        case "ladybug": store.send(.catchLadybug)
        case "drawer": withAnimation { store.storageOpen.toggle() }
        case "room": store.home.focus(on: Int(word(1)) ?? 0)
        case "overview": store.home.overview()
        case "time": store.clockOffset += (Double(word(1)) ?? 0) * 60; store.send(.tick)
        case "sheet":
            store.sheet = switch word(1) {
            case "legend": .legend(ItemID(word(2)))
            case "album": .album
            case "wish": store.state.wishes.first.map { .wish($0.id) }
            case "shop": .shop
            case "energy": .energy
            case "settings": .settings
            case "family": .family
            case "person": .person(PersonID(word(2)))
            case "sewing": .sewing
            case "post": .post
            case "road": .road
            case "project": .project(ProjectID(word(2)))
            case "house": .house
            default: nil
            }
        case "auto": await autoplay(store, steps: Int(word(1)) ?? 20)
        case "scene": scene(store, word(1), Int(word(2)) ?? 9)
        case "finish": // finish 0: the evening a chapter ends
            let c = Int(word(1)) ?? 0
            scene(store, word(1), 9)
            var state = store.state
            state.chaptersFinished = c + 1
            store.load(SaveFile(state: state, family: store.family, house: store.house, settings: store.settings, progress: store.progress))
            store.catchUp()
        case "load": // load PATH: a save file from `studio play`
            if let data = try? Data(contentsOf: URL(filePath: word(1))), let save = try? SaveFile(data: data) { store.load(save) }
        case "style", "build", "open", "wear", "type", "later", "done", "line": store.remoteControl?(words)
        case "hour": // hour 21: what the house looks like then
            let hour = Calendar.current.component(.hour, from: store.now)
            store.clockOffset += Double(((Int(word(1)) ?? 12) - hour + 24) % 24) * 3600
            store.home.relight()
        case "outside": // outside, outside roof, outside name, outside tap 200 600, outside undo, outside in
            switch word(1) {
            case "in": store.goInside()
            case "undo": store.undoFront()
            case "tap": store.home.tapFront(at: store.home.convertPoint(fromView: CGPoint(x: Double(word(2)) ?? 0, y: Double(word(3)) ?? 0)))
            case "name": store.aim(.naming)
            case "": store.yard == nil ? store.goOutside() : store.aim(.looking)
            default: if let part = Front.Part(rawValue: word(1)) { store.aim(.painting(part)) }
            }
        case "front": // front roof 2 10: shape and paint of a part, also the ones that cost coins
            if let part = Front.Part(rawValue: word(1)) { store.dress(part, Front.Look(Int(word(2)) ?? 0, Int(word(3)) ?? 0)) } else if word(1) == "name" { store.nameHouse(words.dropFirst(2).joined(separator: " ")) }
        case "brush": // brush bed, brush wall 0, brush floor 1, brush basket, brush off
            switch word(1) {
            case "off": store.closeBrush()
            case "wall": store.openBrush(.wall(Int(word(2)) ?? 0))
            case "floor": store.openBrush(.floor(Int(word(2)) ?? 0))
            case "basket": store.openBrush(.basket)
            case "thing": store.openBrush(.thing(ItemID(word(2)))); if let c = Int(word(3)) { store.paint(ItemID(word(2)), c) }
            case "picture": store.openBrush(.picture(Int(word(2)) ?? 1))
            case "undo": store.undoDecorating()
            default: store.openBrush(.piece(ProjectID(word(1))))
            }
        case "hometap": store.home.tap(at: CGPoint(x: Double(word(1)) ?? 0, y: Double(word(2)) ?? 0)) // hometap 200 300: a finger on the house, in screen points
        case "pet": // pet a: somebody at home is tapped
            let home = store.home
            if let one = home.people[PersonID(word(1))] { home.pet(one, at: home.convertPoint(toView: CGPoint(x: one.box.midX, y: one.box.midY))) }
        case "together": // the two hearts beside whoever was tapped last are tapped
            if let hearts = store.home.world.childNode(withName: "together") { store.home.tap(at: store.home.convertPoint(toView: hearts.position)) } else { hits.append("together: no button") }
        case "where": // where a, where hanger, where bed: somebody, something named or a piece, in screen points
            let home = store.home
            if let box = home.people[PersonID(word(1))]?.box ?? home.world.childNode(withName: word(1))?.calculateAccumulatedFrame() {
                let a = home.convertPoint(toView: CGPoint(x: box.minX, y: box.maxY)), b = home.convertPoint(toView: CGPoint(x: box.maxX, y: box.minY))
                hits.append("\(word(1)): \(Int(a.x)),\(Int(a.y)) to \(Int(b.x)),\(Int(b.y))")
            } else if let p = home.screenPoint(of: ProjectID(word(1))) {
                hits.append("\(word(1)): \(Int(p.x)),\(Int(p.y))")
            }
        case "movein": for id in words.dropFirst() { store.moveIn(ItemID(id), for: .a) }
        case "wetwall": store.wetWall = WetWall(room: Int(word(1)) ?? 0, wall: Wall(Cloth.readyMade[Int(word(2)) ?? 5]))
        case "stroke": store.home.debugStroke(Double(word(1)) ?? 0.5)
        case "figures": figures(store, show: word(1) != "off")
        case "moment":
            let i = Int(word(2)) ?? 0
            switch word(1) {
            case "level": store.enqueue(.levelUp(7, Reward(coins: 48, energy: 60, items: ["parcel.2"], boosters: [.paws])))
            case "finale": store.enqueue(.finale(i))
            case "note": store.enqueue(.note(i))
            case "plate": store.enqueue(.plate)
            case "create": store.enqueue(.create(PersonID(word(2))))
            case "recast": store.enqueue(.recast(["light"], ["oven", "can"]))
            case "lesson": store.enqueue(.lesson(World.book.chapters.flatMap(\.projects).compactMap(\.teaches)[i]))
            case "box": store.enqueue(.box)
            case "habit": store.enqueue(.habit(PersonID(word(2))))
            default: store.enqueue(.title)
            }
        case "wall": await wall(Array(words.dropFirst()), store)
        case "house": house(Array(words.dropFirst()), store)
        case "lay": // lay ROOM KIND TONE: a new floor, the way the brush lays it
            store.lay(Int(word(1)) ?? 0, Floor(Floor.Kind(rawValue: word(2)) ?? .tiles, Int(word(3)) ?? 4, 9))
        case "pad": if word(1) == "off" { withAnimation { store.isDrawing = false } } else { store.draw(on: Int(word(1))) }
        case "habit": store.enqueue(.habit(PersonID(word(1))))
        case "supper": store.home.play = Task { await store.home.haveSupper(Int(word(1)) ?? 7) }
        case "who": // who a armchair, who b floor 0 200 390 dance, who cat lap a, who a look b, who gather 1
            let home = store.home
            if word(2) == "tap", let one = home.people[PersonID(word(1))] { home.pet(one, at: CGPoint(x: 200, y: 400)); break }
            if word(1) == "gather" { home.gather(in: Int(word(2)) ?? 0); break }
            if word(1) == "play", let scene = HomeScene.LittleScene(rawValue: word(2)) { home.play = Task { await home.play(scene) }; break }
            guard let who = home.people[PersonID(word(1))] as? FigureResident else { break }
            switch word(2) {
            case "lap": if let host = home.people[PersonID(word(3))] as? FigureResident { who.curlUp(on: host) }
            case "look": if let other = home.people[PersonID(word(3))] as? FigureResident { who.watch(8) { other.head } } else { who.lookAtUs(8) }
            case "floor":
                let x = Double(word(4)) ?? 200, y = Double(word(5)) ?? 390, room = Int(word(3)) ?? 0
                who.isBusy = true
                who.go(to: .init(room: room, x: x, y: y, act: PersonAct(rawValue: word(6)) ?? .idle, catAct: CatAct(rawValue: word(6)) ?? .sit, depth: home.depth(room, y), key: "debug\(word(1))"), carrying: words.contains("carrying"), running: words.contains("running")) {}
            default:
                guard let f = Furnishing.byProject[word(2)], let seat = f.seats.filter({ who.isCat ? $0.catAct != nil : $0.act != nil }).dropFirst(Int(word(3)) ?? 0).first else { break }
                who.isBusy = true
                who.go(to: home.place(seat, f, "debug\(word(1))")) {}
            }
        case "tab": store.remoteControl?(words)
        case "remark": // remark TEXT...: writes a note the way a finger would
            store.openRemark()
            try? await Task.sleep(for: .seconds(1))
            store.remoteControl?(words)
        case "keep": store.closeRemark(words.dropFirst().joined(separator: " "))
        case "save": store.save()
        case "size": // size 375 667: the app as it looks on another phone, in the middle of this one; size off
            guard let window = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first, let screen = window.windowScene?.screen.bounds else { break }
            let w = CGFloat(Double(word(1)) ?? 0), h = CGFloat(Double(word(2)) ?? 0)
            window.frame = w > 0 && h > 0 ? CGRect(x: (screen.width - w) / 2, y: (screen.height - h) / 2, width: w, height: h) : screen
        case "photo": // photo NAME: what the app shows, also where it's bigger than the screen
            if let window = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first {
                let picture = UIGraphicsImageRenderer(size: window.bounds.size).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: false) }
                try? picture.pngData()?.write(to: folder.appending(path: "\(word(1)).png"))
            }
        case "music": store.sound.skip() // on to the next piece, rest or small sound
        default: break
        }
    }

    /// Plays sensible moves, the way a person might.
    private static func autoplay(_ store: GameStore, steps: Int) async {
        for _ in 0..<steps {
            let e = store.engine
            let cells = e.state.cells.indices
            if let a = cells.first(where: { i in cells.contains { e.canMerge(i, $0) } }), let b = cells.first(where: { e.canMerge(a, $0) }) {
                store.send(.merge(from: a, to: b))
            } else if let w = e.state.wishes.first(where: { e.spots(for: $0.needs) != nil }) {
                store.send(.giveWish(w.id))
            } else if let s = cells.filter({ e.item(at: $0)?.isProducer == true }).randomElement(), !e.freeSpots.isEmpty {
                store.send(.tap(s))
            }
            try? await Task.sleep(for: .seconds(0.32))
        }
    }

    /// Jumps to a point in the story: `scene <chapter> <projects done>`.
    private static func scene(_ store: GameStore, _ chapter: String, _ done: Int) {
        let c = Int(chapter) ?? 0, book = World.book
        var engine = Engine(book: book, seed: 7, now: store.now)
        var state = engine.state, house = House()
        for (i, ch) in book.chapters.enumerated() {
            for (k, p) in ch.projects.enumerated() where i < c || (i == c && k < done) { state.placed.append(p.id); if let f = Furnishing.byProject[p.id.rawValue] { house.finishes[p.id] = f.offers[(k + i) % 3] } }
        }
        state.chapter = c
        state.chaptersFinished = c
        state.level = 1 + c * 8 + done
        state.coins = 340 + c * 400
        for id in book.items.keys where book[id].tier <= 4 + c { state.seen.insert(id) }
        state.post = Array(state.placed.suffix(2))
        engine = Engine(book: book, state: state)
        engine.catchUp()
        engine.bringBoxes()
        var progress = StoryProgress()
        progress.opened = c + 1
        progress.finales = c
        progress.notes = Set(0..<c)
        progress.created = Set(Story.chapters.prefix(c + 1).flatMap(\.arrives))
        progress.coachDone = true
        var family = store.family
        family.child.look.build = c >= 4 ? .child : .baby
        store.load(SaveFile(state: engine.state, family: family, house: house, settings: store.settings, progress: progress))
        // As if the last of those pieces had just been built.
        store.offerHouseWish()
    }

    /// Somebody's wish for the house: `house offer` as after a piece, `house ask floor 1`, `house go`, `house later`, `house tap`, `house drop`, `house done wall.0`, `house forget`.
    private static func house(_ words: [String], _ store: GameStore) {
        func word(_ i: Int) -> String { words.count > i ? words[i] : "" }
        switch word(0) {
        case "offer": store.offerHouseWish()
        case "ask": if let kind = HouseWishes.Kind(rawValue: word(1)) { store.progress.houseWish = HouseRequest(kind, in: Int(word(2)) ?? store.home.focus, line: Int(word(3)) ?? 0, house: store.house) }
        case "go":
            store.sheet = nil
            store.startHouseWish()
        case "later":
            store.putOffHouseWish()
            store.sheet = nil
        case "tap":
            guard let bubble = store.home.houseBubble else { break }
            let frame = bubble.calculateAccumulatedFrame()
            hits.append("house bubble \(store.home.tapHouseBubble(at: CGPoint(x: frame.midX, y: frame.midY)) ? "tapped" : "not there")")
        case "drop": store.progress.houseWish = nil
        case "done": store.progress.houseDone.insert(word(1))
        case "forget":
            store.progress.houseDone = []
            store.progress.houseOffers = [:]
            store.progress.houseAskedAt = 0
        default: break
        }
    }

    /// The figures of the new kind in the first room, beside the ones they will replace: `figures`, and `figures off`.
    private static func figures(_ store: GameStore, show: Bool) {
        let home = store.home, floor = SKNode()
        home.world.childNode(withName: "figures")?.removeFromParent()
        guard show else { return }
        floor.name = "figures"
        floor.position = home.point(0, 0, 0)
        home.world.addChild(floor)
        let person = PersonLife(store.family.a.look, seed: 3), cat = CatLife(store.family.cat.look, seed: 5)
        let nodes = [FigureNode(person, unit: 0.76), FigureNode(cat, unit: 0.567)]
        for node in nodes {
            floor.addChild(node)
            node.wakeUp { [weak home] in $0.zPosition = home?.depth(0, -$0.position.y) ?? $0.zPosition }
        }
        func on(_ node: FigureNode, _ x: CGFloat, _ y: CGFloat) -> V2 { node.floor(CGPoint(x: x, y: -y)) }
        person.settle(at: on(nodes[0], 150, 392), heading: 10, .wave)
        cat.settle(at: on(nodes[1], 214, 404), heading: -14)
        cat.interest = .us
        Task {
            let acts: [PersonAct] = [.idle, .dance, .sweep, .cheer, .water, .wave]
            for i in 0... {
                try? await Task.sleep(for: .seconds(6))
                guard floor.parent != nil else { return }
                let there = i.isMultiple(of: 2)
                person.go(to: on(nodes[0], there ? 236 : 150, there ? 374 : 392), heading: there ? -12 : 10, then: acts[i % acts.count])
                cat.go(to: on(nodes[1], there ? 120 : 214, there ? 398 : 404), run: i % 3 == 2, heading: there ? 20 : -14, then: CatAct.allCases[i % CatAct.allCases.count])
            }
        }
        hits.append("figures: \(nodes.map(\.quads)) quads")
    }

    private static func report(_ store: GameStore) {
        let e = store.engine
        let board = e.state.cells.enumerated().map { i, c in
            let id = c.piece?.item.rawValue ?? "."
            return c.cover == .shut ? "##" : c.cover == .covered ? "[\(c.warmth)]" : c.cover == .wrapped ? "(\(id))" : id + ((c.piece?.warmth ?? 0) > 0 ? "~\(c.piece!.warmth)" : "")
        }
        let out: [String: Any] = [
            "hits": hits, "cues": cues, "storage": e.state.storage.map { $0?.item.rawValue ?? "-" }, "selected": store.selected ?? -1, "screen": store.screen.rawValue, "music": store.sound.nowPlaying, "moment": store.moment.map { "\($0)".prefix(60).description } ?? "", "sheet": store.sheet.map { "\($0)" } ?? "", "yard": store.yard.map { "\($0)" } ?? "",
            "energy": e.state.energy, "coins": e.state.coins, "xp": e.state.xp, "level": e.state.level, "chapter": e.state.chapter,
            "placed": e.state.placed.map(\.rawValue), "merges": e.state.stats.merges, "part": e.state.part + 1, "free": e.freeSpots.count, "belt": e.state.belt.map { "\($0.key) \($0.value)" }, "cast": e.cast.map(\.rawValue).sorted(), "shelf": e.state.shelf.map(\.item.rawValue), "tricks": e.tricks.count, "doorstep": e.state.doorstep.map(\.item.rawValue),
            "board": stride(from: 0, to: 63, by: 7).map { board[$0..<$0 + 7].joined(separator: " ") },
            "wishes": e.state.wishes.map { "\($0.person): \($0.needs.map(\.rawValue).joined(separator: " "))" },
            "projects": e.openProjects.map { "\($0.id): \(e.needs(of: $0).map(\.rawValue).joined(separator: " "))" },
            "wall": wallReport(store),
            "scenes": store.progress.scenes, "playing": store.home.playing,
            "people": store.home.people.map { "\($0.key.rawValue): room \($0.value.room), \($0.value.goal?.key ?? "-")\($0.value.isBusy ? ", busy" : "")" }.sorted(),
            "house": store.progress.houseWish.map { "\($0.id) by \($0.person)\($0.later ? ", later" : "")\($0.isDone(in: store.house) ? ", done" : "")" } ?? "",
            "houseDone": store.progress.houseDone.sorted(), "houseOffers": store.progress.houseOffers.sorted { $0.key < $1.key }.map { "chapter \($0.key + 1): \($0.value)" },
        ]
        if let data = try? JSONSerialization.data(withJSONObject: out, options: [.prettyPrinted, .sortedKeys]) { try? data.write(to: folder.appending(path: "out.json")) }
    }
}
#endif
