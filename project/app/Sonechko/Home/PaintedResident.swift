import HearthCore
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit

/// Somebody shown frame by frame. Only the baby still is, because crawling needs a body of its own.
final class PaintedResident: Resident {
    private let sprite = SKSpriteNode()
    private var blanket: SKSpriteNode?
    private var zees: SKNode?
    private var turn = 0
    private var look: PersonLook { home.store.family[who].look }
    private let width: CGFloat = 114

    override var node: SKNode { sprite }
    override var box: CGRect { sprite.frame.insetBy(dx: 24, dy: 4) }

    override init(_ who: PersonID, home: HomeScene) {
        super.init(who, home: home)
        sprite.anchorPoint = CGPoint(x: 0.5, y: 10 / 190)
        sprite.name = who.rawValue
        sprite.size = CGSize(width: width, height: width * 190 / 150)
        home.world.addChild(sprite)
    }

    private func show(_ act: PersonAct, fps: Double = 9) {
        turn += 1
        let mine = turn, look = look, list = (0..<act.frames).map { Sprite.person(look, act, $0) }
        if sprite.texture == nil { sprite.texture = home.store.art.texture(list[0], width) }
        Task {
            let frames = await home.store.art.frames(list, width)
            guard mine == turn, !frames.isEmpty else { return }
            sprite.removeAction(forKey: "act")
            sprite.texture = frames[0]
            sprite.run(.repeatForever(.animate(with: frames, timePerFrame: 1 / fps)), withKey: "act")
        }
    }

    override func settle(in startRoom: Int, stays: Bool = false) {
        let first = home.pickGoal(for: self, near: startRoom, stays: stays)
        getUp()
        sprite.removeAction(forKey: "walk")
        (sprite.xScale, sprite.alpha) = (1, 1)
        (goal, room) = (first, first.room)
        sprite.position = home.point(first.room, first.x, first.y)
        sprite.zPosition = first.depth
        begin(first)
        relax(after: .random(in: 9...24))
    }

    private func begin(_ g: Goal) {
        show(g.act, fps: g.act == .sleep ? 5 : 9)
        if g.act == .sleep { zees = home.snooze(on: sprite, at: CGPoint(x: -14, y: 44)) }
    }

    private func getUp() {
        zees?.removeFromParent()
        zees = nil
        sprite.removeAction(forKey: "plan")
    }

    override func go(to next: Goal, then done: (() -> Void)? = nil) {
        getUp()
        sprite.removeAction(forKey: "walk")
        goal = next
        let here = home.local(sprite.position, room), start = CGPoint(x: here.x, y: min(402, max(332, here.y)))
        var steps: [SKAction] = [.move(to: home.point(room, start.x, start.y), duration: 0.12)]
        let from = room
        if next.room != from {
            let (exit, entry) = Self.doors(to: next.room)
            steps += walk(from, start, exit)
            steps += [.fadeOut(withDuration: 0.2), .run { [weak self] in
                guard let self else { return }
                room = next.room
                sprite.position = home.point(next.room, entry.x, entry.y)
            }, .fadeIn(withDuration: 0.2)]
            steps += walk(next.room, entry, CGPoint(x: next.x, y: next.y))
        } else {
            steps += walk(from, start, CGPoint(x: next.x, y: next.y))
        }
        steps.append(.run { [weak self] in
            guard let self else { return }
            room = next.room
            sprite.xScale = 1
            sprite.position = home.point(next.room, next.x, next.y)
            sprite.zPosition = next.depth
            if let done { done() } else {
                begin(next)
                relax(after: .random(in: 9...24))
            }
        })
        show(.walk, fps: 11)
        sprite.run(.sequence(steps), withKey: "walk")
    }

    private func walk(_ room: Int, _ a: CGPoint, _ b: CGPoint) -> [SKAction] {
        let d = hypot(b.x - a.x, (b.y - a.y) * 1.4), facing: CGFloat = b.x > a.x ? -1 : 1
        return [.run { [weak self] in self?.sprite.xScale = facing }, .move(to: home.point(room, b.x, b.y), duration: max(0.1, d / 34))]
    }

    /// Keeps whoever is lower on the screen in front while walking.
    override func frame() { if sprite.action(forKey: "walk") != nil { sprite.zPosition = home.depth(room, home.local(sprite.position, room).y) } }

    override func hurry(to g: Goal) {
        isBusy = true
        getUp()
        sprite.removeAction(forKey: "walk")
        (goal, room) = (g, g.room)
        sprite.xScale = 1
        sprite.run(.sequence([.fadeOut(withDuration: 0.12), .run { [weak self] in
            guard let self else { return }
            sprite.position = home.point(g.room, g.x, g.y)
            sprite.zPosition = g.depth
            show(g.act)
        }, .fadeIn(withDuration: 0.16)]))
    }

    override func cheer() {
        show(.cheer)
        sprite.run(.sequence([.wait(forDuration: 1.6), .run { [weak self] in
            guard let self, let goal else { return }
            show(goal.act)
        }]), withKey: "cheer")
    }

    override func greet() { sprite.run(.sequence([.moveBy(x: 0, y: 10, duration: 0.1).eased(.easeOut), .moveBy(x: 0, y: -10, duration: 0.1).eased(.easeIn)])) }

    override func lookChanged() {
        sprite.texture = nil
        if let goal { show(goal.act) }
    }

    override func leave() {
        getUp()
        super.leave()
    }
}
