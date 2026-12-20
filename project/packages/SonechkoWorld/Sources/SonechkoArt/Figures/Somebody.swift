import HearthFigure
import HearthPuppet

/// What somebody looks at. A point is in figure units, seen from where they are.
public enum Interest: Sendable { case nothing, us, point(V3) }

/// One of the family, on two legs or still on four. The home asks everybody for the same things, and how they do them is up to them.
public protocol Somebody: Puppet {
    var act: PersonAct { get }
    var heading: Float { get }
    /// Off the floor: on a seat, in a bed, or on the way there. Then they belong to that piece of furniture.
    var isUp: Bool { get }
    /// 0 to 1: how full the lungs are, and how far they've lain down. A blanket follows both.
    var breathing: Float { get }
    var lying: Float { get }
    /// The middle of the lap, seen from `place`, while there is one.
    var lap: V3? { get }
    var interest: Interest { get set }
    /// Overrides the mood that goes with the activity.
    var mood: Mood? { get set }
    /// Goes everywhere a good deal faster.
    var hurries: Bool { get set }
    /// How far everything that stands on the floor moved since the last frame, in figure units.
    var slides: [Float] { get }

    /// Is there at once, without getting up and walking.
    func settle(at p: V2, height: Float, heading: Float, _ act: PersonAct)
    /// Does this here, after sitting down or getting up if that's needed.
    func begin(_ act: PersonAct)
    /// Goes there. `heading` is where they look in the end.
    func go(to p: V2, via: [V2], heading: Float?, carrying: Bool, then act: PersonAct)
    /// Goes to the front of a seat, gets on it and starts. `height` is where the feet hang.
    func sit(at seat: V2, height: Float, via: [V2], from front: V2, _ act: PersonAct)
    func turn(to heading: Float)
}

/// The same with the usual left out.
extension Somebody {
    public func settle(at p: V2, height: Float = 0, heading: Float = 0, _ act: PersonAct = .idle) { settle(at: p, height: height, heading: heading, act) }
    public func go(to p: V2, via: [V2] = [], heading: Float? = nil, carrying: Bool = false, then act: PersonAct = .idle) { go(to: p, via: via, heading: heading, carrying: carrying, then: act) }
    public func sit(at seat: V2, height: Float, via: [V2] = [], from front: V2, _ act: PersonAct = .sit) { sit(at: seat, height: height, via: via, from: front, act) }
}
