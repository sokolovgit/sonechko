import HearthCore
import HearthFigure
import HearthPuppet
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit

/// Someone living in the house. They pick something to do, go there, do it for a while, and pick again.
/// What can be done comes from the furniture, so every new piece gives them new habits.
class Resident {
    struct Goal {
        var room: Int
        /// Where they are in the room. On a seat that's where the feet hang.
        var x: CGFloat, y: CGFloat
        var act: PersonAct = .idle
        var catAct: CatAct = .sit
        var project: String?
        var depth: CGFloat
        var key: String
        /// The floor under a seat that stands on legs, or nil for a place on the floor itself.
        var floor: CGFloat?
        /// 0 looks at us, positive is to our right.
        var heading: Float = 0
        /// The bed has been turned around, so the head lies on the other side.
        var isFlipped = false
        /// What's worn for it, if it isn't clear from the place.
        var dress: Occasion?
    }

    let who: PersonID
    unowned let home: HomeScene
    var goal: Goal?
    var room = 0
    /// Somebody else decides what they do right now.
    var isBusy = false

    var node: SKNode { fatalError("every resident has a node") }
    /// Where a finger finds them, in the house.
    var box: CGRect { node.frame }

    init(_ who: PersonID, home: HomeScene) {
        self.who = who
        self.home = home
    }

    /// Not drawn and not alive for now, because nobody can see them.
    var isAway = false { didSet { (node.isHidden, node.isPaused) = (isAway, isAway) } }

    /// Puts them somewhere at once, without walking: in this room if they can, or in any case if they have to stay there.
    func settle(in startRoom: Int, stays: Bool = false) {}
    func go(to next: Goal, then done: (() -> Void)? = nil) {}
    /// Jumps straight to a spot, for when nobody should wait for walking.
    func hurry(to g: Goal) {}
    func cheer() {}
    /// Somebody touched them.
    func greet() {}
    func lookChanged() {}
    /// Once for every picture.
    func frame() {}
    func leave() { node.removeFromParent() }

    func moveOn() {
        guard !isBusy else { return }
        go(to: home.pickGoal(for: self, near: room))
    }

    /// Goes back to doing what they like, after a while.
    func relax(after seconds: TimeInterval = .random(in: 2...6)) {
        isBusy = false
        node.run(.sequence([.wait(forDuration: seconds), .run { [weak self] in self?.moveOn() }]), withKey: "plan")
    }

    /// Where they go out of a room and come into another.
    static func doors(to room: Int) -> (exit: CGPoint, entry: CGPoint) {
        let exit: CGFloat = room % 2 == 1 || room == 4 ? 384 : 16
        return (CGPoint(x: exit, y: 372), room == 4 ? CGPoint(x: 390, y: 60) : CGPoint(x: 400 - exit, y: 372))
    }
}

/// A body that can turn, walk and sit down.
final class FigureResident: Resident {
    private var figure: FigureNode
    /// Who's shown, and in which clothes.
    private var model: Model, occasion: Occasion
    private(set) var person: (any Somebody)?
    private(set) var cat: CatLife?
    /// Set while they're on their way. Called once, when they've arrived and started.
    private var arrived: (() -> Void)?
    private var isOnTheWay = false
    /// Arrived where the goal is. Until then they're drawn where they stand.
    private var isThere = false
    private var wasUp = false, seatDepth: CGFloat = 0, isMirrored = false
    private var blanket: Blanket?, zees: SKNode?
    private var lastMoment = CACurrentMediaTime()
    /// Whoever they look at, and for how long.
    private var watched: (() -> CGPoint?)?, watchedUntil: TimeInterval = 0
    /// The cat lies on somebody's lap.
    private(set) weak var host: FigureResident?

    static let personUnit: CGFloat = 0.76, catUnit: CGFloat = 0.567
    private static let order: [PersonID] = [.a, .b, .cat, .child, .gran]

    override var node: SKNode { figure }
    private var scale: CGFloat { figure.unit }
    var isCat: Bool { cat != nil }
    /// On four legs, and never on a chair.
    var isBaby: Bool { person is BabyLife }
    private var isUp: Bool { person?.isUp ?? cat?.isUp ?? false }
    private var act: String { person?.act.rawValue ?? cat?.act.rawValue ?? "" }
    private var place: V2 { person?.place ?? cat?.place ?? .zero }
    /// Where they are on the floor of the room.
    var ground: CGPoint { CGPoint(x: CGFloat(place.x) * scale, y: CGFloat(place.y * Ground.slope) * scale) }
    /// The middle of the face, in the house.
    var head: CGPoint {
        let joints = figure.puppet.joints, foot = foot
        var at = isCat || joints.count < 3 ? V3(0, isCat ? 62 : 102, 0) : joints[2]
        // People give their joints as the body sees them, without its turn.
        if let one = person as? PersonLife { at = Frame().turned(one.heading)(at) }
        return CGPoint(x: foot.x + CGFloat(at.x) * scale, y: foot.y + CGFloat(at.y) * scale)
    }
    private var foot: CGPoint { figure.parent.map { CGPoint(x: $0.position.x + figure.position.x, y: $0.position.y + figure.position.y) } ?? .zero }

    override var box: CGRect {
        let at = foot, lying = (person?.lying ?? 0) > 0.5
        let w: CGFloat = isCat ? 50 : lying ? isBaby ? 68 : 96 : 54, h: CGFloat = isCat ? 48 : lying ? isBaby ? 38 : 44 : (isBaby ? 104 : 132) * scale
        return CGRect(x: at.x - w / 2, y: at.y - 2, width: w, height: h)
    }

    override init(_ who: PersonID, home: HomeScene) {
        occasion = .home
        model = home.store.model(who, occasion)
        (figure, person, cat) = Self.body(who, model)
        super.init(who, home: home)
        wake()
    }

    private static func body(_ who: PersonID, _ model: Model) -> (FigureNode, (any Somebody)?, CatLife?) {
        let puppet = model.puppet(seed: 3 + (order.firstIndex(of: who) ?? 0) * 7)
        return (FigureNode(puppet, unit: who == .cat ? catUnit : personUnit), puppet as? any Somebody, puppet as? CatLife)
    }

    // MARK: Clothes

    private func suits(_ g: Goal) -> Occasion { g.dress ?? (g.act == .sleep ? .bed : g.room == 4 ? .out : .home) }

    /// Gets a new body in other clothes. Whoever calls this puts it in its place.
    private func dress(_ new: Occasion) {
        occasion = new
        let next = home.store.model(who, new)
        guard next != model else { return }
        model = next
        figure.removeFromParent()
        (figure, person, cat) = Self.body(who, next)
        wake()
    }

    /// Once round, and they're in their other clothes.
    private func spin(into new: Occasion, _ then: @escaping () -> Void) {
        guard let person, home.store.model(who, new) != model else { return then() }
        person.turn(to: person.heading + 170)
        figure.run(.sequence([.wait(forDuration: 0.32), .run { [weak self] in
            guard let self, let before = self.person else { return }
            let at = before.place, turned = before.heading
            dress(new)
            self.person?.settle(at: at, heading: turned + 8)
            self.person?.turn(to: 0)
            figure.live(0)
            home.twinkle(at: CGPoint(x: box.midX, y: box.minY), width: 44)
            figure.run(.sequence([.wait(forDuration: 0.5), .run(then)]), withKey: "spin")
        }]), withKey: "spin")
    }

    private func wake() {
        figure.name = who.rawValue
        home.floor(room).addChild(figure)
        figure.wakeUp { [weak self] _ in self?.lived() }
    }

    private func spot(_ x: CGFloat, _ y: CGFloat) -> V2 { figure.floor(CGPoint(x: x, y: -y)) }

    // MARK: Living

    override func settle(in startRoom: Int, stays: Bool = false) {
        drop()
        appear(at: home.pickGoal(for: self, near: startRoom, stays: stays))
        figure.fade(to: 1, duration: 0)
        relax(after: .random(in: 9...24))
    }

    private func move(into next: Int) {
        guard next != room || figure.parent == nil else { return }
        room = next
        figure.removeFromParent()
        home.floor(next).addChild(figure)
    }

    private func appear(at g: Goal) {
        goal = g
        host = nil
        (isOnTheWay, arrived) = (false, nil)
        dress(suits(g))
        move(into: g.room)
        let height = Float(max(0, (g.floor ?? g.y) - g.y) / scale), at = spot(g.x, g.floor ?? g.y)
        person?.settle(at: at, height: height, heading: g.heading, g.act)
        cat?.settle(at: at, height: height, heading: g.heading == 0 ? .random(in: -40...40) : g.heading, g.catAct)
        (wasUp, seatDepth) = (isUp, g.depth)
        mirror(g.isFlipped && g.act == .sleep)
        figure.live(0)
        isThere = true
        begun()
    }

    /// They've started doing what they came for.
    private func begun() {
        guard let goal else { return }
        if person != nil, goal.act == .sleep, let project = goal.project, Furnishing.covers.contains(project), blanket == nil {
            let cover = home.cover(of: project)
            cover.zPosition = goal.depth + 0.1
            blanket = Blanket(cover)
        }
        // Nobody waves for a quarter of a minute.
        if !isCat, [.wave, .cheer].contains(goal.act) {
            let key = goal.key
            figure.run(.sequence([.wait(forDuration: 2.6), .run { [weak self] in
                guard let self, self.goal?.key == key, person?.act == goal.act else { return }
                person?.begin(.idle)
            }]), withKey: "enough")
        }
        if goal.act == .sleep && !isCat || goal.catAct == .sleep && isCat { zees = zees ?? home.snooze(on: home.world, at: isCat ? CGPoint(x: head.x + 10, y: head.y - 16) : CGPoint(x: foot.x - (isBaby ? 8 : 30), y: foot.y + (isBaby ? 30 : 43))) }
    }

    private func getUp() {
        zees?.removeFromParent()
        zees = nil
        figure.removeAction(forKey: "plan")
    }

    /// Stops whatever they were up to, even halfway through a door.
    private func drop() {
        giveUp()
        getUp()
        figure.removeAction(forKey: "door")
        (isOnTheWay, arrived) = (false, nil)
    }

    override func go(to next: Goal, then done: (() -> Void)? = nil) {
        // Carrying something is a way of walking, not something to do on the spot.
        var next = next
        let carrying = next.act == .carry
        if carrying { next.act = .idle }
        go(to: next, carrying: carrying, running: home.store.family.habit(who)?.acts.contains(Habit.runs) == true, then: done)
    }

    /// Goes there and comes back to the script when they've arrived. False if something else came up.
    @discardableResult
    func come(to next: Goal, carrying: Bool = false, running: Bool = false) async -> Bool {
        guard !Task.isCancelled else { return false }
        isBusy = true
        return await withCheckedContinuation { c in
            go(to: next, carrying: carrying, running: running) { [weak self] in
                let waiting = self?.waiting
                self?.waiting = nil
                waiting?.resume(returning: true)
            }
            waiting = c
        }
    }
    private var waiting: CheckedContinuation<Bool, Never>?

    private func giveUp() {
        let old = waiting
        waiting = nil
        old?.resume(returning: false)
    }

    /// Does something on the spot, for a script.
    func `do`(_ act: PersonAct) { if !Task.isCancelled, !isSeated || [.sit, .read, .tea, .knit].contains(act) { person?.begin(act) } }
    func `do`(_ act: CatAct) { if !Task.isCancelled { cat?.begin(act) } }
    func face(_ p: CGPoint) {
        guard !Task.isCancelled else { return }
        let turn: Float = p.x > ground.x ? 48 : -48
        if !isSeated { person?.turn(to: turn) }
        cat?.turn(to: turn)
    }
    func feel(_ mood: Mood?, _ seconds: TimeInterval = 4) {
        guard !Task.isCancelled else { return }
        person?.mood = mood
        watchedUntil = max(watchedUntil, CACurrentMediaTime() + seconds)
    }

    func go(to next: Goal, carrying: Bool, running: Bool = false, then done: (() -> Void)? = nil) {
        // A script that was called off has no say any more.
        guard !Task.isCancelled else { return }
        giveUp()
        getUp()
        isThere = false
        let before = goal
        goal = next
        host = nil
        let finish = done ?? { [weak self] in self?.relax(after: .random(in: 9...24)) }
        guard next.room != room else { return cross(to: next, from: before, carrying, running, finish) }
        let (exit, entry) = Self.doors(to: next.room)
        stroll(to: exit, carrying, running) { [weak self] in
            guard let self else { return }
            figure.fade(to: 0, duration: 0.2)
            figure.run(.sequence([.wait(forDuration: 0.22), .run { [weak self] in
                guard let self, goal?.key == next.key else { return }
                // Behind a door nobody needs to spin. Only for the night they change beside the bed.
                dress(suits(next) == .bed ? .home : suits(next))
                figure.fade(to: 0, duration: 0)
                move(into: next.room)
                person?.settle(at: spot(entry.x, entry.y), heading: entry.x < 200 ? 80 : -80, .idle)
                cat?.settle(at: spot(entry.x, entry.y), heading: entry.x < 200 ? 80 : -80)
                figure.live(0)
                figure.fade(to: 1, duration: 0.2)
                cross(to: next, from: nil, carrying, running, finish)
            }]), withKey: "door")
        }
    }

    /// Goes there inside this room. If that needs other clothes, they change beside the bed first.
    private func cross(to next: Goal, from before: Goal?, _ carrying: Bool, _ running: Bool, _ finish: @escaping () -> Void) {
        guard person != nil, suits(next) != occasion, home.store.model(who, suits(next)) != model else { return walk(to: next, carrying, running, finish) }
        let bed = suits(next) == .bed ? next : before ?? next, at = front(bed)
        stroll(to: CGPoint(x: at.x + (bed.act == .sleep ? 56 : 0), y: at.y), false, false) { [weak self] in
            guard let self, goal?.key == next.key else { return }
            spin(into: suits(next)) { [weak self] in
                guard let self, goal?.key == next.key else { return }
                walk(to: next, carrying, running, finish)
            }
        }
    }

    /// Where to stand before getting onto a seat.
    private func front(_ g: Goal) -> CGPoint { CGPoint(x: g.x, y: g.floor.map { $0 + 28 } ?? g.y + 12) }

    private func walk(to g: Goal, _ carrying: Bool, _ running: Bool, _ done: @escaping () -> Void) {
        let sits = [.sit, .read, .tea, .knit, .sleep].contains(g.act)
        arrived = { [weak self] in
            self?.isThere = true
            self?.begun()
            done()
        }
        person?.hurries = running
        if let person {
            if sits {
                let at = front(g)
                person.sit(at: spot(g.x, g.floor ?? g.y), height: Float(max(0, (g.floor ?? g.y) - g.y) / scale), via: way(to: at), from: spot(at.x, at.y), g.act)
            } else {
                person.go(to: spot(g.x, g.y), via: way(to: CGPoint(x: g.x, y: g.y)), heading: g.heading, carrying: carrying, then: g.act)
            }
            isOnTheWay = true
        } else if let floor = g.floor {
            let height = Float((floor - g.y) / scale), at = front(g)
            stroll(to: at, false, running) { [weak self] in
                guard let self, goal?.key == g.key else { return }
                arrived = { [weak self] in
                    self?.isThere = true
                    self?.begun()
                    done()
                }
                cat?.jump(to: spot(g.x, floor), height: height, heading: .random(in: -50...50), then: g.catAct)
                isOnTheWay = true
            }
        } else {
            down { [weak self] in
                guard let self else { return }
                cat?.go(to: spot(g.x, g.y), via: way(to: CGPoint(x: g.x, y: g.y)), run: running, heading: g.heading == 0 ? .random(in: -50...50) : g.heading, then: g.catAct)
                isOnTheWay = true
            }
        }
    }

    /// Just walks to a point on the floor.
    private func stroll(to p: CGPoint, _ carrying: Bool, _ running: Bool, _ done: @escaping () -> Void) {
        arrived = done
        down { [weak self] in
            guard let self else { return }
            person?.go(to: spot(p.x, p.y), via: way(to: p), carrying: carrying, then: .idle)
            cat?.go(to: spot(p.x, p.y), via: way(to: p), run: running, then: .sit)
            isOnTheWay = true
        }
    }

    /// People get down from a seat by themselves. The cat jumps, and goes on when it has landed.
    private func down(_ then: @escaping () -> Void) {
        guard let cat, cat.isUp else { return then() }
        let next = arrived
        arrived = { [weak self] in
            self?.arrived = next
            then()
        }
        isOnTheWay = true
        cat.jump(to: cat.place + V2(0, Float(26 / scale) / Ground.slope), height: 0)
    }

    /// Long ways lead through the middle of the room, not along the furniture.
    private func way(to p: CGPoint) -> [V2] {
        let here = ground
        guard room != 4, abs(here.x - p.x) > 120, min(here.y, p.y) < 366 else { return [] }
        let y = CGFloat.random(in: 370...392), step: CGFloat = p.x > here.x ? 24 : -24
        return [spot(here.x + step, y), spot(p.x - step, y)]
    }

    // MARK: Every moment

    private func lived() {
        let now = CACurrentMediaTime(), dt = min(0.05, now - lastMoment)
        lastMoment = now
        if let host, !figure.ride(on: host.figure) { stepOff() }
        if host == nil {
            let up = isUp
            if up, !wasUp {
                seatDepth = goal?.depth ?? home.depth(room, ground.y)
                mirror(goal?.isFlipped == true && goal?.act == .sleep)
            } else if !up, wasUp { mirror(false) }
            wasUp = up
            figure.zPosition = up ? seatDepth : isThere && !isOnTheWay ? goal?.depth ?? home.depth(room, ground.y) : home.depth(room, ground.y)
        }
        if let blanket {
            let covers = (person?.lying ?? 0) > 0.55
            blanket.live(Float(dt), covers: covers, breath: person?.breathing ?? 0)
            if blanket.sprite.isHidden, goal?.act != .sleep {
                blanket.sprite.removeFromParent()
                self.blanket = nil
            }
        }
        if now > watchedUntil, watched != nil || watchedUntil > 0 {
            (watched, watchedUntil) = (nil, 0)
            person?.interest = .nothing
            cat?.interest = .nothing
            person?.mood = nil
        } else if let at = watched?() { look(towards: at) }
        if isOnTheWay, act != "walk", act != "carry" {
            isOnTheWay = false
            let done = arrived
            arrived = nil
            done?()
        }
    }

    /// Somebody lying with the head to the right is the same picture, mirrored.
    private func mirror(_ on: Bool) {
        guard on != isMirrored else { return }
        isMirrored = on
        figure.xScale = (on ? -1 : 1) * abs(figure.xScale)
    }

    // MARK: Looking

    private func look(towards p: CGPoint) {
        guard let parent = figure.parent else { return }
        let dx = Float((p.x - parent.position.x - figure.position.x) / scale), up = Float((p.y - parent.position.y - figure.position.y) / scale)
        // Nobody can look at a point in a flat picture, so it lies a little in front of them.
        let at = V3(dx, up, 46)
        person?.interest = .point(at)
        cat?.interest = .point(at)
    }

    /// Follows something with the eyes for a while.
    func watch(_ seconds: TimeInterval, _ what: @escaping () -> CGPoint?) {
        guard !Task.isCancelled else { return }
        watched = what
        watchedUntil = CACurrentMediaTime() + seconds
    }

    func lookAtUs(_ seconds: TimeInterval) {
        guard !Task.isCancelled else { return }
        watched = nil
        watchedUntil = CACurrentMediaTime() + seconds
        person?.interest = .us
        cat?.interest = .us
    }

    // MARK: Special moments

    override func hurry(to g: Goal) {
        guard !Task.isCancelled else { return }
        isBusy = true
        isThere = false
        drop()
        goal = g
        figure.fade(to: 0, duration: 0.12)
        figure.run(.sequence([.wait(forDuration: 0.13), .run { [weak self] in
            guard let self, goal?.key == g.key else { return }
            appear(at: g)
            figure.fade(to: 1, duration: 0.16)
        }]), withKey: "door")
    }

    /// A baby sits whatever it does.
    var isSeated: Bool { [.read, .tea, .knit, .sleep].contains(person?.act ?? .idle) || person?.act == .sit && !isBaby }

    override func cheer() {
        guard !Task.isCancelled else { return }
        guard let person else { return greet() }
        person.mood = .love
        watchedUntil = CACurrentMediaTime() + 1.9
        guard !isSeated, !isOnTheWay else { return bounce() }
        let before = person.act
        person.begin(.cheer)
        figure.run(.sequence([.wait(forDuration: 1.7), .run { [weak self] in if self?.person?.act == .cheer { self?.person?.begin(before) } }]), withKey: "cheer")
    }

    override func greet() {
        lookAtUs(3.6)
        person?.mood = .love
        cat?.blinkSlowly()
        bounce()
        guard let person, !isSeated, !isOnTheWay, person.act != .wave, Double.random(in: 0...1) < 0.5 else { return }
        let before = person.act
        person.begin(.wave)
        figure.run(.sequence([.wait(forDuration: 1.8), .run { [weak self] in if self?.person?.act == .wave { self?.person?.begin(before) } }]), withKey: "cheer")
    }

    private func bounce() { figure.sprite.run(.sequence([.moveBy(x: 0, y: 8 / scale, duration: 0.09).eased(.easeOut), .moveBy(x: 0, y: -8 / scale, duration: 0.1).eased(.easeIn)])) }

    /// A finger moves over the cat. Nil when it's gone.
    func stroke(_ p: CGPoint?) {
        guard let cat, let parent = figure.parent else { return }
        guard let p else {
            cat.finger = nil
            return cat.blinkSlowly()
        }
        cat.finger = V3(Float((p.x - parent.position.x - figure.position.x) / scale), Float((p.y - parent.position.y - figure.position.y) / scale), 16)
    }

    /// The cat jumps onto somebody's lap, kneads it and falls asleep.
    func curlUp(on person: FigureResident) {
        guard !Task.isCancelled, let cat, person.person?.lap != nil, person.room == room else { return }
        getUp()
        cat.jump(to: cat.place, height: 10, heading: -30, then: .knead)
        host = person
        figure.run(.sequence([.wait(forDuration: 5), .run { [weak self] in
            guard let self, host != nil else { return }
            self.cat?.begin(.sleep)
            zees = zees ?? home.snooze(on: home.world, at: CGPoint(x: head.x + 10, y: head.y - 16))
        }]), withKey: "lap")
    }

    private func stepOff() {
        host = nil
        figure.removeAction(forKey: "lap")
        getUp()
        isBusy = false
        moveOn()
    }

    override func lookChanged() {
        let new = home.store.model(who, occasion)
        guard new != model else { return }
        blanket?.sprite.removeFromParent()
        blanket = nil
        // Somebody who has just grown up doesn't fit into the cot any more.
        let hasGrown = if case .baby = new { !isBaby } else { isBaby }
        if hasGrown { appear(at: home.pickGoal(for: self, near: room)) } else if let goal { appear(at: goal) } else { dress(occasion) }
        relax(after: .random(in: 6...14))
    }

    override func leave() {
        giveUp()
        getUp()
        blanket?.sprite.removeFromParent()
        super.leave()
    }
}
