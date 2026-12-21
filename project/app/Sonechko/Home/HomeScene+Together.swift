import HearthCore
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit

/// What people at home do together. None of it needs her, and all of it stops when she wants something.
extension HomeScene {
    enum LittleScene: String, CaseIterable {
        case lap, dance, readAloud, hideAndSeek, chase, broom, tea, hug, goodNight, lesson
    }

    private func figure(_ who: PersonID) -> FigureResident? { people[who] as? FigureResident }
    /// Everybody on two feet.
    private var folk: [FigureResident] { store.residents.compactMap { self.figure($0) }.filter { !$0.isCat && !$0.isBaby } }
    private var grownUps: [FigureResident] { [PersonID.a, .b, .gran].compactMap(figure) }
    var canPlay: Bool { !Task.isCancelled && store.moment == nil && !store.isOutside && store.brush == nil && store.sheet == nil && !store.isShowtime && store.screen == .home && pending == nil && builtStage >= 0 }

    // MARK: Coming home

    /// She's back. Somebody carries in what she made last, or two of them are up to something.
    func welcome() {
        let new = store.house.things.filter { unseen.contains($0.item) && $0.perch != nil }
        unseen = []
        guard builtStage >= 0 else { return }
        refreshThings()
        // A wish for the house that came true while the app was closed is thanked for first.
        if let wish = store.progress.houseWish, wish.isDone(in: store.house) {
            for (i, thing) in new.enumerated() { popUp(thing.item, after: 0.7 + Double(i) * 0.3) }
            return thank(for: wish)
        }
        if let dish = store.progress.supper, store.engine.isPlaced("ktable"), pending == nil {
            for (i, thing) in new.enumerated() { popUp(thing.item, after: 0.7 + Double(i) * 0.3) }
            play?.cancel()
            play = Task { await haveSupper(dish) }
            return
        }
        let last = new.last
        for (i, thing) in new.dropLast().enumerated() { popUp(thing.item, after: 0.7 + Double(i) * 0.3) }
        guard let last else {
            guard let who = store.habitDue else { return maybePlay(after: 1.4) }
            // Let her look around first.
            return store.after(2.2) { if self.canPlay, self.store.habitDue == who { self.store.enqueue(.habit(who)) } }
        }
        things[last.item]?.alpha = 0
        play?.cancel()
        play = Task {
            try? await Task.sleep(for: .seconds(0.5))
            if canPlay, let who = folk.first(where: { $0.who == last.person }) ?? figure(.a) { await carryIn(last, who) } else { popUp(last.item, after: 0.2) }
            lastPlay = Date()
        }
    }

    private func popUp(_ item: ItemID, after delay: TimeInterval) {
        guard let node = things[item] else { return }
        node.alpha = 1
        node.setScale(0)
        node.run(.sequence([.wait(forDuration: delay), .run { [weak self] in
            self?.store.fire(.land)
            self?.twinkle(at: node.position, width: node.size.width)
        }, .scale(to: 1.2, duration: 0.12).eased(.easeOut), .scale(to: 1, duration: 0.14).eased()]))
    }

    func spot(_ room: Int, _ x: CGFloat, _ y: CGFloat, _ act: PersonAct = .idle, cat: CatAct = .sit, _ heading: Float = 0, _ key: String) -> Resident.Goal {
        Resident.Goal(room: room, x: min(room == 4 ? 770 : 372, max(28, x)), y: y, act: act, catAct: cat, depth: depth(room, y), key: "play.\(key)", heading: heading)
    }

    private func carryIn(_ thing: Thing, _ who: FigureResident) async {
        guard let perch = thing.perch else { return }
        playing += 1
        defer { playing -= 1 }
        if focus != perch.room { focus(on: perch.room) }
        let at = store.house.spot(perch), side: CGFloat = at.x > Place.size(perch.room).width - 70 ? -34 : 34
        let floor = perch.project.flatMap { Furnishing.byProject[$0] }.map { store.house.spot($0).y + 18 } ?? at.y + 8
        // They come in by the door that's further away, so there's something to see.
        let door = Resident.doors(to: perch.room), entry = perch.room == 4 ? door.entry : CGPoint(x: at.x < 200 ? 384 : 16, y: 376)
        who.hurry(to: spot(perch.room, entry.x, entry.y, .idle, entry.x < 200 ? 70 : -70, "door"))
        try? await Task.sleep(for: .seconds(0.4))
        guard canPlay else {
            if who.goal?.key == "play.door" { who.relax() }
            return popUp(thing.item, after: 0)
        }
        await who.come(to: spot(perch.room, at.x + side, perch.room == 4 ? max(110, floor) : min(402, max(344, floor)), .idle, side > 0 ? -44 : 44, "carry"), carrying: true)
        popUp(thing.item, after: 0.05)
        let here = things[thing.item].map(\.position)
        who.watch(1.4) { here }
        try? await Task.sleep(for: .seconds(1.3))
        guard canPlay else { return who.goal?.key == "play.carry" ? who.relax() : () }
        who.cheer()
        for other in people.values where other !== who && other.room == perch.room { (other as? FigureResident)?.watch(3) { here } }
        try? await Task.sleep(for: .seconds(1.9))
        who.lookAtUs(2.5)
        who.relax(after: 3)
    }

    /// Somebody starts with it right away, so she can see what she picked.
    func show(_ habit: Habit, _ who: PersonID) {
        guard let r = figure(who) else { return }
        for _ in 0..<24 {
            let goal = pickGoal(for: r, near: focus)
            guard goal.room == focus, habit.acts.contains(r.isCat ? goal.catAct.rawValue : goal.act.rawValue) else { continue }
            return r.go(to: goal)
        }
    }

    // MARK: Supper

    /// The table is laid, and everybody comes. Two sit, the others stand behind it, and the cat hopes.
    func haveSupper(_ dish: Int) async {
        guard let table = Furnishing.byProject["ktable"], canPlay else { return }
        playing += 1
        defer { playing -= 1 }
        store.progress.supper = nil
        lastPlay = Date()
        let at = store.house.spot(table), back = depth(of: table) - 0.4
        focus(on: table.room)
        let food = serve(dish, at: at)
        let people = folk, seats = table.seats.enumerated().map { place($0.element, table, "ktable.\($0.offset)") }
        var guests: [(FigureResident, Resident.Goal)] = []
        for (i, r) in people.enumerated() {
            if i < seats.count {
                guests.append((r, seats[i]))
            } else {
                let x = at.x + [0, -40, 40, -70][min(3, i - seats.count)]
                // Far enough back to look over a bench. Children stand on something.
                let y = at.y - table.size.height * (store.family[r.who].look.build == .child ? 0.8 : 0.52)
                guests.append((r, .init(room: table.room, x: x, y: y, act: .idle, depth: back, key: "supper\(i)")))
            }
        }
        await withTaskGroup(of: Void.self) { all in
            for (r, goal) in guests { all.addTask { _ = await r.come(to: goal) } }
            // The small ones have the best view from the floor.
            if let cat = figure(.cat) { all.addTask { _ = await cat.come(to: .init(room: table.room, x: at.x - 34, y: 404, catAct: .sit, depth: self.depth(table.room, 412), key: "supper cat")) } }
            if let baby = figure(.child), baby.isBaby { all.addTask { _ = await baby.come(to: .init(room: table.room, x: at.x + 32, y: 406, act: .cheer, depth: self.depth(table.room, 414), key: "supper baby")) } }
        }
        let plate = CGPoint(x: point(table.room, at.x, 0).x, y: point(table.room, 0, at.y - 72).y)
        defer {
            for (r, goal) in guests where !Task.isCancelled || r.goal?.key == goal.key { r.relax(after: .random(in: 6...14)) }
            for small in [PersonID.cat, .child] where !guests.contains(where: { $0.0.who == small }) { figure(small)?.relax(after: .random(in: 3...9)) }
            food.run(.sequence([.wait(forDuration: 5), .fadeOut(withDuration: 0.6), .removeFromParent()]))
        }
        guard canPlay else { return }
        store.fire(.supper)
        for (r, _) in guests { r.feel(.love, 5) }
        figure(.cat)?.watch(14) { plate }
        guard let speaker = people.randomElement() else { return }
        say(store.family.fill(Story.atTable.randomElement()!.replacingOccurrences(of: "{it}", with: World.dishes[dish])), speaker)
        for _ in 0..<4 {
            for (r, _) in guests {
                let other = guests.map(\.0).filter { $0 !== r }.randomElement()
                r.watch(2.6) { [weak other] in Bool.random() ? plate : other?.head ?? plate }
            }
            try? await Task.sleep(for: .seconds(2.7))
            guard canPlay else { return }
        }
        speaker.lookAtUs(3)
        speaker.feel(.love, 3)
        try? await Task.sleep(for: .seconds(3))
    }

    /// The dish in the middle of the table: what it's served in, and what's in it.
    private func serve(_ dish: Int, at table: CGPoint) -> SKNode {
        let node = SKNode(), vessel = ["clay.2", "clay.3", "clay.4", "clay.5", "clay.6"][dish / 5 % 5], taste = ["bake.3", "berry.3", "green.3", "green.8", "bloom.3"][dish % 5]
        node.position = point(1, table.x, table.y - 61)
        node.zPosition = depth(of: Furnishing.byProject["ktable"]!) + 0.6
        for (id, x, w) in [(vessel, -4, 42), (taste, 34, 30)] as [(String, CGFloat, CGFloat)] {
            let s = sprite(.item(id), w, z: 0)
            s.anchorPoint = CGPoint(x: 0.5, y: 0.08)
            s.position = CGPoint(x: x, y: 0)
            node.addChild(s)
        }
        let steam = SKAction.run { [weak self, weak node] in
            guard let self, let node else { return }
            let puff = sprite(.ornament(.dust), 13, z: 1)
            puff.alpha = 0
            puff.position = CGPoint(x: .random(in: -12...6), y: 34)
            puff.run(.sequence([.group([.moveBy(x: .random(in: -6...6), y: 30, duration: 1.8), .sequence([.fadeAlpha(to: 0.5, duration: 0.4), .fadeOut(withDuration: 1.4)]), .scale(to: 1.7, duration: 1.8)]), .removeFromParent()]))
            node.addChild(puff)
        }
        node.run(.repeatForever(.sequence([steam, .wait(forDuration: 0.55)])))
        node.setScale(0)
        node.run(.sequence([.wait(forDuration: 0.5), .scale(to: 1.15, duration: 0.12).eased(.easeOut), .scale(to: 1, duration: 0.1)]), withKey: "lay")
        world.addChild(node)
        return node
    }

    // MARK: Little scenes

    /// One now and then, and those she hasn't seen yet come first.
    func maybePlay(after delay: TimeInterval) {
        guard Date().timeIntervalSince(lastPlay) > 150, store.residents.count > 1 else { return }
        play?.cancel()
        play = Task {
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled, canPlay else { return }
            let able = LittleScene.allCases.filter { cast(for: $0) != nil }.shuffled().sorted { store.progress.scenes[$0.rawValue, default: 0] < store.progress.scenes[$1.rawValue, default: 0] }
            if let scene = able.first { await play(scene) }
        }
    }

    /// Who plays it, in the room she's looking at unless another is given, or nil if it isn't possible there.
    /// Somebody she asked always has a part, one that suits them: the cat is held, chased or swept around, and a baby listens or crawls after the cat.
    private func cast(for scene: LittleScene, in place: Int? = nil, with asked: FigureResident? = nil) -> [FigureResident]? {
        let room = place ?? focus, cat = figure(.cat), small = figure(.child), gran = figure(.gran), pair: [FigureResident?] = grownUps.shuffled()
        // A baby listens to stories and goes after the cat. Hiding and knitting come later.
        let child = small?.isBaby == true ? nil : small
        func seats(_ act: Set<PersonAct>) -> Int { free(act, in: room).count }
        // Everybody who could play each part, the likeliest first.
        let parts: [[FigureResident?]] = switch scene {
        case .lap: seats([.read, .knit]) > 0 ? [pair, [cat]] : []
        case .dance, .hug: [pair, pair]
        case .readAloud: seats([.read, .knit]) > 0 ? [[gran] + pair, [small, cat]] : []
        case .hideAndSeek: hidingPlace(in: room) != nil ? [pair, [child] + pair] : []
        case .chase: [[small] + pair, [cat]]
        case .broom: [pair, [cat]]
        case .tea: seats([.tea]) > 1 ? [pair, pair] : []
        case .goodNight: light == .night && seats([.sleep]) > 0 ? [pair, pair] : []
        case .lesson: seats([.read, .knit]) > 0 ? [[gran], [child] + pair] : []
        }
        guard !parts.isEmpty else { return nil }
        var cast = [FigureResident?](repeating: nil, count: parts.count)
        if let asked {
            if asked.isCat, ![.lap, .chase, .broom].contains(scene) { return nil }
            if asked.isBaby, ![.readAloud, .chase].contains(scene) { return nil }
            guard let i = parts.firstIndex(where: { part in part.contains { $0 === asked } }) else { return nil }
            cast[i] = asked
        }
        for i in parts.indices where cast[i] == nil {
            guard let next = parts[i].lazy.compactMap({ $0 }).first(where: { who in !cast.contains { $0 === who } }) else { return nil }
            cast[i] = next
        }
        return cast.compactMap { $0 }
    }

    /// Seats in a room that nobody uses.
    private func free(_ acts: Set<PersonAct>, in room: Int) -> [Resident.Goal] {
        let taken = Set(people.values.compactMap { $0.goal?.key })
        return Furnishing.all.filter { $0.room == room && store.engine.isPlaced(ProjectID($0.project)) && $0.project != pending }.flatMap { f in
            f.seats.enumerated().compactMap { i, seat in
                guard let act = seat.act, acts.contains(act), !taken.contains("\(f.project).\(i)") else { return nil }
                return place(seat, f, "\(f.project).\(i)")
            }
        }
    }

    /// Something big enough to stand behind.
    private func hidingPlace(in room: Int) -> Furnishing? {
        Furnishing.all.filter { f in f.room == room && f.layer == .standing && f.size.width > 84 && f.size.height > 88 && store.house.spot(f).y > (room == 4 ? 150 : 345) && store.engine.isPlaced(ProjectID(f.project)) }.max { $0.size.height < $1.size.height }
    }

    // MARK: Asked for

    /// What somebody could do with somebody else right now, in the room they're in. The one she has seen least comes first.
    func scenes(with who: Resident) -> [LittleScene] {
        guard let asked = who as? FigureResident else { return [] }
        return LittleScene.allCases.filter { cast(for: $0, in: who.room, with: asked) != nil }.shuffled().sorted { store.progress.scenes[$0.rawValue, default: 0] < store.progress.scenes[$1.rawValue, default: 0] }
    }

    /// Whether somebody she tapped can be asked to do something with somebody: nothing else is being played or shown, nobody is on the way to say thank you for the house, and there's something possible.
    func canAsk(_ who: Resident) -> Bool { canPlay && playing == 0 && thanks == nil && !scenes(with: who).isEmpty }

    /// She asked. Whatever is possible that she has seen least is played right where they are, without waiting for the next one.
    func playTogether(_ who: Resident) {
        guard canPlay, playing == 0, thanks == nil, let asked = who as? FigureResident, let scene = scenes(with: who).first, let cast = cast(for: scene, in: who.room, with: asked) else { return }
        let room = who.room
        play?.cancel()
        play = Task { await play(scene, cast: cast, in: room) }
    }

    // MARK: Playing

    /// Plays a scene. A cast that's given was asked for, and plays in the room that's given.
    func play(_ scene: LittleScene, cast asked: [FigureResident]? = nil, in place: Int? = nil) async {
        guard let cast = asked ?? cast(for: scene), let one = cast.first, let two = cast.last, one !== two else { return }
        lastPlay = Date()
        store.progress.scenes[scene.rawValue, default: 0] += 1
        store.diary.event("scene", asked == nil ? scene.rawValue : "\(scene.rawValue) asked")
        playing += 1
        defer { playing -= 1 }
        let room = place ?? focus, wide = Place.size(room).width, mid = room == 4 ? 590 : wide * 0.46, front: CGFloat = room == 4 ? 342 : 394
        func rest(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        func eachOther(_ seconds: Double) {
            one.watch(seconds) { [weak two] in two?.head }
            two.watch(seconds) { [weak one] in one?.head }
        }
        /// Every place the scene sends somebody to, seats included, so they can be let go of if it's called off.
        var given: Set<String> = []
        func send(_ r: FigureResident, to goal: Resident.Goal, running: Bool = false) async {
            given.insert(goal.key)
            await r.come(to: goal, running: running)
        }
        func together(_ a: Resident.Goal, _ b: Resident.Goal, running: Bool = false) async {
            given.formUnion([a.key, b.key])
            async let x = one.come(to: a), y = two.come(to: b, running: running)
            _ = await (x, y)
        }
        func love() { store.fx.hearts(store.art.texture(.icon(.heart), 22), at: onScreen(one.head)) }
        // Called off, they go back to their own lives, unless somebody else has asked for them by now.
        defer { for r in cast where !Task.isCancelled || r.goal.map({ given.contains($0.key) }) ?? true { r.relax(after: .random(in: 5...14)) } }

        switch scene {
        case .lap:
            guard let seat = free([.read, .knit], in: room).randomElement() else { return }
            two.watch(12) { [weak one] in one?.head }
            await together(seat, spot(room, seat.x - 46, min(402, (seat.floor ?? seat.y) + 34), cat: .sit, 30, "lap"))
            one.watch(9) { [weak two] in two?.head }
            await rest(0.9)
            guard canPlay else { return }
            two.curlUp(on: one)
            store.fire(.purr)
            await rest(1.2)
            one.feel(.love, 8)
            await rest(26)
        case .dance:
            await together(spot(room, mid - 34, front, .idle, 40, "d1"), spot(room, mid + 34, front + 2, .idle, -40, "d2"))
            eachOther(9)
            one.do(.dance); two.do(.dance)
            one.feel(.love, 9); two.feel(.love, 9)
            await rest(2.5)
            love()
            await rest(6)
        case .hug:
            await together(spot(room, mid - 17, front, .idle, 62, "h1"), spot(room, mid + 17, front + 1, .idle, -62, "h2"))
            eachOther(4)
            one.feel(.love, 5); two.feel(.love, 5)
            await rest(0.5)
            one.do(.cheer); two.do(.cheer)
            love()
            await rest(2.4)
            one.do(.idle); two.do(.idle)
            await rest(1)
        case .readAloud, .lesson:
            guard var seat = free([.read, .knit], in: room).randomElement() else { return }
            seat.act = scene == .lesson ? .knit : .read
            let left: CGFloat = seat.x > 110 ? -58 : 58
            await together(seat, spot(room, seat.x + left, min(402, (seat.floor ?? seat.y) + 30), .sit, cat: .loaf, left < 0 ? 36 : -36, "listen"))
            two.watch(14) { [weak one] in one?.head }
            await rest(4)
            one.watch(2) { [weak two] in two?.head }
            await rest(5)
            two.feel(.love, 5)
            one.watch(3) { [weak two] in two?.head }
            await rest(3)
        case .hideAndSeek:
            guard let f = hidingPlace(in: room) else { return }
            let at = store.house.spot(f), away: CGFloat = at.x > wide / 2 ? -1 : 1
            await send(two, to: spot(room, at.x, at.y - 9, .idle, 0, "hide"), running: true)
            await send(one, to: spot(room, at.x + away * 128, front, .idle, 0, "seek"))
            for turn in [48, -48, 40] as [Float] {
                one.person?.turn(to: turn)
                await rest(0.8)
            }
            guard canPlay else { return }
            await send(one, to: spot(room, at.x + away * (f.size.width / 2 + 20), min(402, at.y + 16), .idle, Float(-away) * 60, "found"))
            eachOther(5)
            await send(two, to: spot(room, at.x - away * (f.size.width / 2 + 14), min(402, at.y + 14), .idle, Float(away) * 40, "boo"))
            one.do(.cheer); two.do(.cheer)
            one.feel(.love); two.feel(.love)
            store.fire(.heart)
            await rest(2.2)
        case .chase:
            two.watch(3) { [weak one] in one?.head }
            for (i, x) in [wide * 0.24, wide * 0.7, mid].enumerated() {
                guard canPlay else { return }
                let run = spot(room, x, front - 8, cat: i == 2 ? .loaf : .sit, 0, "run\(i)"), after = spot(room, x + (i == 1 ? -44 : 44), front, .idle, i == 1 ? 50 : -50, "after\(i)")
                given.formUnion([run.key, after.key])
                async let cat = two.come(to: run, running: true)
                await rest(0.35)
                async let child = one.come(to: after)
                _ = await (cat, child)
                await rest(0.4)
            }
            one.watch(5) { [weak two] in two?.head }
            one.do(PersonAct.sit)
            one.feel(.love, 6)
            store.fire(.purr)
            await rest(4)
        case .broom:
            await together(spot(room, mid + 24, front - 6, .sweep, -20, "sweep"), spot(room, mid - 30, front + 4, cat: .bat, 40, "paws"))
            one.watch(8) { [weak two] in two?.head }
            await rest(5)
            one.feel(.love, 3)
            await send(two, to: spot(room, mid - 70, front, cat: .stretch, -30, "away"))
            await rest(2)
        case .tea:
            let seats = free([.tea], in: room)
            guard seats.count > 1 else { return }
            await together(seats[0], seats[1])
            eachOther(9)
            await rest(5)
            one.feel(.love, 5); two.feel(.love, 5)
            await rest(10)
        case .goodNight:
            guard let bed = free([.sleep], in: room).first else { return }
            await send(one, to: bed)
            await rest(2.5)
            await send(two, to: spot(room, bed.x + 64, min(402, (bed.floor ?? bed.y) + 22), .idle, -70, "good night"))
            two.watch(4) { [weak one] in one?.head }
            two.feel(.love, 4)
            await rest(2)
            love()
            await rest(2)
            two.relax(after: 0.5)
            await rest(18)
        }
    }

    func onScreen(_ p: CGPoint) -> CGPoint { view.map { $0.convert(convertPoint(toView: p), to: nil) } ?? .zero }

    // MARK: Stroking the cat

    /// A finger that starts on the cat strokes it instead of moving the house.
    func strokes(_ g: UIPanGestureRecognizer, in view: UIView) -> Bool {
        let p = convertPoint(fromView: g.location(in: view))
        switch g.state {
        case .began:
            let move = g.translation(in: view), start = convertPoint(fromView: CGPoint(x: g.location(in: view).x - move.x, y: g.location(in: view).y - move.y))
            guard let cat = figure(.cat), cat.box.insetBy(dx: -8, dy: -8).contains(start) else { return false }
            stroked = cat
            cat.lookAtUs(5)
            store.fire(.purr)
        case .changed:
            guard let stroked else { return false }
            stroked.stroke(p)
            if Int.random(in: 0..<26) == 0 {
                store.fire(.purr)
                store.fx.hearts(store.art.texture(.icon(.heart), 18), at: onScreen(stroked.head), count: 1)
            }
        default:
            guard stroked != nil else { return false }
            stroked?.stroke(nil)
            stroked = nil
        }
        return stroked != nil || g.state == .ended
    }
}
