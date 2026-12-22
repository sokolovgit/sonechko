#if os(iOS)
import HearthCore
import SpriteKit
import SwiftUI

/// Pictures the board needs. The game decides what they look like.
public enum BoardPicture: Hashable, Sendable {
    /// `boil` is 0 ..< 3: the same drawing with a fresh line, for things that should look alive.
    case item(ItemID, boil: Int)
    case cover(Int), tissue, bubble
    /// A box for a room that comes with a later chapter.
    case shut(Int, chapter: Int)
    /// What a producer stands on, and what treats lie on.
    case mat(ItemID, ready: Bool), doily
    case ladybug(open: Int, frame: Int)
    case tray(columns: Int, rows: Int)
    case shadow, spark, petal, ring, selection, tick, sleep, glow
    /// A round gauge, 0 to 24 filled.
    case dial(Int)
    /// Warmth around a thing, 0 to 24 filled.
    case warmth(Int)
    case sunBadge, doubleBadge, freeBadge
    /// Light that falls on the tray around a lamp.
    case lamplight
    /// Three places for a producer's pieces. Every bit is a piece that's in.
    case pieces(Int)
    case cat(BoardCat, Int)
    /// The front of the empty box, to put before the cat.
    case boxFront
    /// For a board with earth on it.
    case dig(DigPicture)
}

/// What the cat does on the board. Every act loops through `frames` pictures.
public enum BoardCat: Hashable, Sendable {
    case walk, sleep
    public var frames: Int { self == .walk ? 8 : 10 }
}

public protocol BoardArt: AnyObject {
    /// Rendered `points` wide, ready to show.
    func texture(_ picture: BoardPicture, _ points: CGFloat) -> SKTexture
    func label(_ text: String, size: CGFloat, tone: BoardTone) -> NSAttributedString
    func sparkTones(for item: ItemID) -> [UIColor]
}

public enum BoardTone: Sendable { case plain, hot, warning, good }

/// What the board scene needs from the game around it.
public protocol BoardHost: AnyObject {
    var engine: Engine { get }
    var now: Date { get }
    var selected: Spot? { get set }
    /// A booster from the belt that's looking for its target. Call `BoardScene.showTargets` when it changes.
    var aiming: Booster? { get set }
    /// Performs the action and plays what happened back through `BoardScene.play`.
    func send(_ action: HearthCore.Action)
    func fire(_ cue: Cue)
    /// A piece was dropped outside the board, in scene points. Return true if something took it.
    func dropped(_ spot: Spot, at point: CGPoint) -> Bool
    /// What else makes room on a full board when nothing can be merged, if anything does.
    var wayOut: String? { get }
    /// Where things fly to and from, in scene points.
    func anchor(_ place: BoardAnchor) -> CGPoint
    /// An animation wants rewards to fly from here, now or a little later. The counters know about them at once.
    func collected(_ kind: Currency, _ amount: Int, from point: CGPoint, after delay: TimeInterval)
    func gained(_ booster: Booster, from point: CGPoint)
}

public enum BoardAnchor: Hashable, Sendable { case storage, doorstep, wish(Int), project(ProjectID), coins, home, table }

/// An SKView that only takes touches inside `hotArea`, so it can lie over other controls.
public final class StageView: SKView {
    public var hotArea: CGRect?
    override public func point(inside point: CGPoint, with event: UIEvent?) -> Bool { hotArea?.contains(point) ?? super.point(inside: point, with: event) }
}

public struct Stage: UIViewRepresentable {
    let scene: SKScene
    let hotArea: CGRect?
    let fps: Int

    public init(_ scene: SKScene, hotArea: CGRect? = nil, fps: Int = 120) {
        self.scene = scene
        self.hotArea = hotArea
        self.fps = fps
    }

    public func makeUIView(context: Context) -> StageView {
        let view = StageView()
        view.allowsTransparency = true
        view.backgroundColor = .clear
        view.ignoresSiblingOrder = true
        view.preferredFramesPerSecond = fps
        view.isMultipleTouchEnabled = true
        view.presentScene(scene)
        return view
    }

    public func updateUIView(_ view: StageView, context: Context) {
        view.hotArea = hotArea
        if view.scene !== scene { view.presentScene(scene) }
    }
}

// MARK: Motion shorthand

public extension SKAction {
    func eased(_ mode: SKActionTimingMode = .easeInEaseOut) -> SKAction {
        timingMode = mode
        return self
    }

    static func pop(_ peak: CGFloat) -> SKAction {
        .sequence([
            .scale(to: peak, duration: 0.09).eased(.easeOut), .scale(to: 0.92, duration: 0.09).eased(),
            .scale(to: 1.04, duration: 0.08).eased(), .scale(to: 1, duration: 0.08).eased(),
        ])
    }

    static let squash: SKAction = .sequence([
        .scaleX(to: 1.16, y: 0.82, duration: 0.06).eased(.easeOut), .scaleX(to: 0.94, y: 1.08, duration: 0.08).eased(), .scale(to: 1, duration: 0.08).eased(),
    ])

    /// A tiny sign of life.
    static let fidget: SKAction = .sequence([
        .scaleX(to: 1.05, y: 0.94, duration: 0.12).eased(), .group([.scaleX(to: 0.97, y: 1.05, duration: 0.13).eased(), .moveBy(x: 0, y: 2.5, duration: 0.13).eased(.easeOut)]),
        .group([.scaleX(to: 1.02, y: 0.98, duration: 0.11).eased(), .moveBy(x: 0, y: -2.5, duration: 0.11).eased(.easeIn)]), .scale(to: 1, duration: 0.1).eased(),
    ])

    static let wiggle: SKAction = .repeat(.sequence([.rotate(toAngle: 0.1, duration: 0.05), .rotate(toAngle: -0.1, duration: 0.1), .rotate(toAngle: 0, duration: 0.05)]), count: 2)

    /// Flies along a soft arch and arrives accelerating.
    static func arc(from a: CGPoint, to b: CGPoint, lift: CGFloat, duration: TimeInterval) -> SKAction {
        let path = CGMutablePath()
        path.move(to: a)
        path.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: max(a.y, b.y) + lift))
        return SKAction.follow(path, asOffset: false, orientToPath: false, duration: duration).eased(.easeIn)
    }
}
#endif
