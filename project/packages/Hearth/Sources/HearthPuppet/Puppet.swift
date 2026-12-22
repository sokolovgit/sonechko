import Foundation
import HearthFigure

/// Someone made of solids and drawings who moves by themselves.
public protocol Puppet: AnyObject {
    /// What our pen has to draw for them, once.
    var cutouts: [Cutout] { get }
    /// Where they stand on the floor: x to the right, y towards us. In their own units.
    var place: V2 { get }
    /// How high above the floor, on furniture or in a jump.
    var height: Float { get }
    /// How big they are next to a grown-up of their kind.
    var size: Float { get }
    /// Where their joints are, for measuring how far they move in one frame. Those of the body as the body sees them, so that turning round isn't a jump.
    var joints: [V3] { get }
    /// Lives on for `dt` seconds and shows how it looks then, as seen from `place`.
    func live(_ dt: Float) -> [Solid]
}

/// The floor of a room is drawn steeper than the things on it. One step towards us is this far down on the picture.
public enum Ground {
    public static let slope: Float = 0.36
    /// Where something on the floor lies in figure space, so that it ends up at the right point of the picture.
    public static func spot(_ off: V2, lift: Float = 0, pitch: Float = 12) -> V3 {
        let s = sin(pitch.radians), c = cos(pitch.radians)
        return V3(off.x, (lift - off.y * (slope - s)) / c, off.y)
    }
}
