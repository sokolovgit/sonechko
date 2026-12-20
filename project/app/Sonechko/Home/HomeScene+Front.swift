import HearthCore
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit
import SwiftUI

/// The house from outside: its closed front, and stepping out and in.
extension HomeScene {
    /// What's around the house besides the hills: old trees, the path, the sun or the moon, and smoke once there's a stove.
    func yard() -> [SKNode] {
        let plan = FrontPlan(stage: builtStage), f = plan.yard, sky = plan.sky(light)
        // Sharp when the whole house is in view.
        let ground = SKSpriteNode(texture: SKTexture(cgImage: store.art.cgImage(.front(.yard(stage: builtStage, season, light)), f.width / plan.view(on: store.screenSize).scale, keep: false)!), size: f.size)
        ground.position = CGPoint(x: f.midX, y: -f.midY)
        ground.zPosition = -50
        let disc = SKSpriteNode(texture: store.art.texture(.front(.sky(light)), 330), size: CGSize(width: 400 * sky.scale, height: 400 * sky.scale))
        disc.position = CGPoint(x: sky.at.x, y: -sky.at.y)
        disc.zPosition = -98
        guard store.engine.isPlaced("stove") else { return [ground, disc] }
        let smoke = SKEmitterNode()
        smoke.particleTexture = store.art.texture(.ornament(.dust), 24)
        smoke.particleColor = light == .night ? UIColor(red: 0.72, green: 0.74, blue: 0.9, alpha: 1) : .white
        smoke.particleColorBlendFactor = 1
        smoke.particleBirthRate = 1.1
        smoke.particleLifetime = 6
        smoke.particleSpeed = 24
        smoke.emissionAngle = .pi / 2 - 0.2
        smoke.emissionAngleRange = 0.35
        smoke.particleScale = 0.4
        smoke.particleScaleSpeed = 0.3
        smoke.particleRotationRange = .pi
        smoke.particleAlpha = light == .night ? 0.3 : 0.55
        smoke.particleAlphaSpeed = -0.09
        smoke.position = CGPoint(x: plan.chimney.x, y: -plan.chimney.y - 4)
        smoke.zPosition = -21
        smoke.advanceSimulationTime(6)
        return [ground, disc, smoke]
    }

    // MARK: Out and in

    private var picture: SKSpriteNode? { world.childNode(withName: "house") as? SKSpriteNode }
    /// Between the rooms, so they belong to the open house.
    private var beams: SKNode? { world.childNode(withName: "beams") }
    var roof: SKTexture? { picture?.texture }

    /// Shuts the front and steps back until all of the house is in view.
    func stepOutside(animated: Bool) {
        guard builtStage >= 0 else { return }
        let isNew = facade == nil, facade = facade ?? Facade(home: self), moves = animated && !UIAccessibility.isReduceMotionEnabled
        if isNew {
            self.facade = facade
            world.addChild(facade.node)
            refreshProjects()
        }
        let view = facade.plan.view(on: store.screenSize)
        moveEye(to: CGPoint(x: view.centre.x, y: -view.centre.y), scale: view.scale, duration: moves ? 0.9 : 0)
        beams?.removeAllActions()
        guard moves else {
            beams?.alpha = 0
            if animated {
                facade.node.alpha = 0
                facade.node.run(.fadeIn(withDuration: 0.3))
            }
            return
        }
        beams?.run(.sequence([.wait(forDuration: 0.5), .fadeOut(withDuration: 0.3)]))
        facade.shut { [weak self] in self?.store.fire(.close) }
    }

    /// The door opens, the front swings away and the camera walks in, to the room she was in last.
    func openFront(then done: @escaping () -> Void = {}) {
        guard let facade else { return done() }
        store.fire(.door)
        guard !UIAccessibility.isReduceMotionEnabled else {
            // Nothing moves: one picture fades into the other.
            let veil = SKSpriteNode(color: UIColor(Color.linen), size: CGSize(width: 2000, height: 3000))
            veil.zPosition = 500
            veil.alpha = 0
            eye.addChild(veil)
            veil.run(.sequence([.fadeIn(withDuration: 0.25), .run { [self] in
                comeInside()
                done()
            }, .fadeOut(withDuration: 0.35), .removeFromParent()]))
            return
        }
        beams?.run(.sequence([.wait(forDuration: 0.36), .fadeIn(withDuration: 0.3)]))
        facade.open { [self] in
            takeDown(facade)
            done()
        }
        store.after(0.5) { [self] in if self.facade === facade { focus(on: lastRoom, over: 1.0) } }
    }

    /// Takes the front away at once, for when nobody opens the door.
    func comeInside() {
        guard let facade else { return }
        takeDown(facade)
        focus(on: lastRoom, animated: false)
    }

    private var lastRoom: Int { min(store.progress.room ?? builtStage, builtStage) }

    private func takeDown(_ facade: Facade) {
        facade.letGo()
        facade.node.removeFromParent()
        guard self.facade === facade else { return }
        self.facade = nil
        beams?.alpha = 1
        refreshProjects()
    }

    /// The light has changed, or the whole game has. The front stays shut.
    func rebuildFront() {
        guard facade != nil || store.isOutside, facade?.isOpening != true else { return }
        facade?.node.removeFromParent()
        facade = nil
        stepOutside(animated: false)
        if let yard = store.yard { lookAtFront(yard) }
    }

    // MARK: The brush

    /// The panels lie over the scene, so a finger on them is none of its business.
    @objc func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let yard = store.yard, let view else { return true }
        return touch.location(in: view).y < view.bounds.height - yard.covered
    }

    /// A tap on the house points the brush at whatever is there. Somebody at a window comes first, unless she's painting already.
    func tapFront(at p: CGPoint) {
        guard let facade, let view, store.yard != .leaving else { return }
        let at = CGPoint(x: p.x, y: -p.y), there = store.yard == .looking ? facade.greet(at: at) : []
        if !there.isEmpty {
            store.fire(there == [.cat] ? .purr : .heart)
            store.fx.hearts(store.art.texture(.icon(.heart), 22), at: view.convert(convertPoint(toView: p), to: nil))
        } else if facade.plan.plate.insetBy(dx: -8, dy: -6).contains(at) {
            store.fire(.tap)
            store.aim(.naming)
        } else if let part = facade.plan.part(at: at) {
            store.fire(.tap)
            store.aim(.painting(part))
        } else {
            store.aim(.looking)
        }
    }

    /// The panel covers the lower part of the screen, so the house moves up and comes closer.
    func lookAtFront(_ yard: Yard) {
        guard let plan = facade?.plan else { return }
        let screen = store.screenSize, whole = plan.view(on: screen)
        let (part, panel): (CGRect?, CGFloat) = switch yard {
        case let .painting(part): (part == .roof || part == .walls ? plan.frame(of: .walls).union(plan.frame(of: .roof)) : part == .door || part == .lamp ? plan.doorFrame.insetBy(dx: -74, dy: -50) : plan.frame(of: part), FrontPanel.height)
        case .naming: (plan.plate.insetBy(dx: -30, dy: -70), 430)
        default: (nil, 0)
        }
        guard let part else { return moveEye(to: CGPoint(x: whole.centre.x, y: -whole.centre.y), scale: whole.scale, duration: 0.6) }
        let top: CGFloat = screen.height < 760 ? 16 : 64, free = screen.height - panel - top, k = max(0.8, part.width / (screen.width - 20), part.height / free)
        moveEye(to: CGPoint(x: part.midX, y: -part.midY - (screen.height / 2 - top - free / 2) * k), scale: k, duration: 0.6)
    }

    /// She has changed a part of the front, or taken a change back.
    func frontChanged(_ parts: [Front.Part] = Front.Part.allCases) {
        guard let facade else { return }
        for part in parts { facade.changed(part) }
        facade.write(store.house.front.name)
        guard parts.contains(.roof) || parts.contains(.walls), let picture else { return }
        let front = store.house.front
        Task {
            // She may have tried another colour while this one was being drawn.
            guard let texture = await store.art.fresh([.house(front, stage: builtStage, season, light)], 980).first, store.house.front[.roof] == front[.roof], store.house.front[.walls] == front[.walls] else { return }
            picture.texture = texture
            facade.tuck(under: texture)
        }
    }
}
