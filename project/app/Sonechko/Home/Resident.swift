import HearthCore
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit

/// Someone living in the house. They pick something to do, go there, do it for a while, and pick again.
/// What can be done comes from the furniture, so every new piece gives them new habits.
final class Resident {
    struct Goal {
        var room: Int
        var x: CGFloat, y: CGFloat
        var act: PersonAct = .idle
        var catAct: CatAct = .sit
        var project: String?
        var depth: CGFloat
        var key: String
    }

    let who: PersonID
    let node = SKSpriteNode()
    private unowned let home: HomeScene
    private(set) var goal: Goal?
    private var room = 0
    private var blanket: SKSpriteNode?
    private var zees: SKNode?
    private var turn = 0
    var isBusy = false

    private var isCat: Bool { who == .cat }
    private var look: PersonLook { home.store.family[who].look }
    private var isBaby: Bool { look.build == .baby }
    private var width: CGFloat { isCat ? 68 : 114 }

    init(_ who: PersonID, home: HomeScene) {
        self.who = who
        self.home = home
        node.anchorPoint = CGPoint(x: 0.5, y: isCat ? 10 / 110 : 10 / 190)
        node.name = who.rawValue
        node.size = CGSize(width: width, height: isCat ? width * 110 / 120 : width * 190 / 150)
    }

    private func sprites(_ act: PersonAct, _ catAct: CatAct) -> [Sprite] {
        isCat ? (0..<catAct.frames).map { .cat(home.store.family.cat.look, catAct, $0) } : (0..<act.frames).map { .person(look, act, $0) }
    }

    private func show(_ act: PersonAct, _ catAct: CatAct, fps: Double = 9) {
        turn += 1
        let mine = turn, list = sprites(act, catAct)
        if node.texture == nil { node.texture = home.store.art.texture(list[0], width) }
        Task {
            let frames = await home.store.art.frames(list, width)
            guard mine == turn, !frames.isEmpty else { return }
            node.removeAction(forKey: "act")
            node.texture = frames[0]
            node.run(.repeatForever(.animate(with: frames, timePerFrame: 1 / fps)), withKey: "act")
        }
    }

    // MARK: Living

    /// Puts them somewhere at once, without walking.
    func settle(in startRoom: Int) {
        room = startRoom
        let first = home.pickGoal(for: self, near: startRoom)
        goal = first
        room = first.room
        node.position = home.point(first.room, first.x, first.y)
        node.zPosition = first.depth
        begin(first)
    }

    private func begin(_ g: Goal) {
        let still: Set<PersonAct> = [.sleep]
        show(g.act, g.catAct, fps: still.contains(g.act) || g.catAct == .sleep && isCat ? 5 : 9)
        if (!isCat && g.act == .sleep) || (isCat && g.catAct == .sleep) { snooze() }
        if !isCat, g.act == .sleep, let project = g.project, Furnishing.covers.contains(project) { pullUpBlanket(project, g) }
        node.run(.sequence([.wait(forDuration: .random(in: 9...24)), .run { [weak self] in self?.moveOn() }]), withKey: "plan")
    }

    private func pullUpBlanket(_ project: String, _ g: Goal) {
        guard let f = Furnishing.byProject[project] else { return }
        let spot = home.store.house.spot(f)
        let b = SKSpriteNode(texture: home.store.art.texture(.furniture(project + "+", home.store.house.finish(f), 0), f.canvas.width), size: f.canvas)
        b.xScale = home.store.house.shifts[ProjectID(project)]?.flipped == true ? -1 : 1
        b.anchorPoint = CGPoint(x: 0.5, y: f.bleed / f.canvas.height)
        b.position = home.point(g.room, spot.x, spot.y)
        b.zPosition = g.depth + 0.4
        b.run(.repeatForever(.sequence([.scaleY(to: 1.02, duration: 1.4).eased(), .scaleY(to: 1, duration: 1.4).eased()])))
        home.world.addChild(b)
        blanket = b
    }

    private func snooze() {
        let z = SKNode()
        z.position = CGPoint(x: isCat ? 10 : -14, y: isCat ? 26 : 44)
        z.run(.repeatForever(.sequence([.run { [weak self, weak z] in
            guard let self, let z else { return }
            let s = SKSpriteNode(texture: home.store.art.texture(.ornament(.sleep), 18), size: CGSize(width: 18, height: 18))
            s.alpha = 0
            z.addChild(s)
            s.run(.sequence([.group([.moveBy(x: 12, y: 26, duration: 2), .sequence([.fadeAlpha(to: 0.9, duration: 0.5), .wait(forDuration: 0.8), .fadeOut(withDuration: 0.7)])]), .removeFromParent()]))
        }, .wait(forDuration: 2.4)])))
        node.addChild(z)
        zees = z
    }

    private func getUp() {
        blanket?.removeFromParent()
        blanket = nil
        zees?.removeFromParent()
        zees = nil
        node.removeAction(forKey: "plan")
    }

    func moveOn() {
        guard !isBusy else { return }
        go(to: home.pickGoal(for: self, near: room))
    }

    func go(to next: Goal, then done: (() -> Void)? = nil) {
        getUp()
        node.removeAction(forKey: "walk")
        goal = next
        let here = home.local(node.position, room)
        // Stand on the floor before walking off.
        let floor = min(402, max(332, here.y)), start = CGPoint(x: here.x, y: floor)
        var steps: [SKAction] = [.move(to: home.point(room, start.x, start.y), duration: 0.12)]
        let from = room
        if next.room != from {
            let exit: CGFloat = next.room % 2 == 1 || next.room == 4 ? 384 : 16, entry: CGFloat = 400 - exit
            let door = CGPoint(x: exit, y: 372), inside = CGPoint(x: next.room == 4 ? 390 : entry, y: next.room == 4 ? 60 : 372)
            steps += walk(from, start, door)
            steps += [.fadeOut(withDuration: 0.2), .run { [weak self] in
                guard let self else { return }
                room = next.room
                node.position = home.point(next.room, inside.x, inside.y)
            }, .fadeIn(withDuration: 0.2)]
            steps += walk(next.room, inside, CGPoint(x: next.x, y: next.y))
        } else {
            steps += walk(from, start, CGPoint(x: next.x, y: next.y))
        }
        steps.append(.run { [weak self] in
            guard let self else { return }
            room = next.room
            node.xScale = 1
            node.position = home.point(next.room, next.x, next.y)
            node.zPosition = next.depth
            if let done { done() } else { begin(next) }
        })
        show(.walk, .walk, fps: 11)
        node.run(.sequence(steps), withKey: "walk")
    }

    private func walk(_ room: Int, _ a: CGPoint, _ b: CGPoint) -> [SKAction] {
        let pace: CGFloat = isCat ? 92 : isBaby ? 34 : 66
        let d = hypot(b.x - a.x, (b.y - a.y) * 1.4), facing: CGFloat = b.x > a.x ? -1 : 1
        return [.run { [weak self] in self?.node.xScale = facing }, .move(to: home.point(room, b.x, b.y), duration: max(0.1, d / pace))]
    }

    /// Keeps whoever is lower on the screen in front while walking.
    func updateDepth() { if node.action(forKey: "walk") != nil { node.zPosition = home.depth(room, home.local(node.position, room).y) } }

    // MARK: Special moments

    func perform(_ act: PersonAct, _ catAct: CatAct = .sit, at g: Goal, for seconds: TimeInterval) async {
        isBusy = true
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in go(to: g) { done.resume() } }
        show(act, catAct)
        try? await Task.sleep(for: .seconds(seconds))
        isBusy = false
    }

    /// Jumps straight to a spot, for when nobody should wait for walking.
    func hurry(to g: Goal, _ act: PersonAct, _ catAct: CatAct = .sit) {
        isBusy = true
        getUp()
        node.removeAction(forKey: "walk")
        goal = g
        room = g.room
        node.xScale = 1
        node.run(.sequence([.fadeOut(withDuration: 0.12), .run { [weak self] in
            guard let self else { return }
            node.position = home.point(g.room, g.x, g.y)
            node.zPosition = g.depth
            show(act, catAct)
        }, .fadeIn(withDuration: 0.16)]))
    }

    func relax() {
        isBusy = false
        node.run(.sequence([.wait(forDuration: .random(in: 2...6)), .run { [weak self] in self?.moveOn() }]), withKey: "plan")
    }

    func cheer() {
        guard !isCat else { return hop() }
        show(.cheer, .sit)
        node.run(.sequence([.wait(forDuration: 1.6), .run { [weak self] in
            guard let self, let goal else { return }
            show(goal.act, goal.catAct)
        }]), withKey: "cheer")
    }

    func hop() { node.run(.sequence([.moveBy(x: 0, y: 10, duration: 0.1).eased(.easeOut), .moveBy(x: 0, y: -10, duration: 0.1).eased(.easeIn)])) }

    func lookChanged() {
        node.texture = nil
        if let goal { show(goal.act, goal.catAct) }
    }

    func leave() {
        getUp()
        node.removeFromParent()
    }
}
