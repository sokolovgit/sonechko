import Foundation
import HearthFigure
import HearthInk

/// Hair as data: how wide it stands round the head, where it ends, and what sticks out or hangs down.
/// Heights are from the middle of the head, where chin and crown are 28 away.
public struct Hairdo: Sendable {
    public struct Lock: Sendable {
        /// Where it grows: degrees round the head from the front, and up from the middle.
        var round: Float, up: Float
        var height: Float, spread: Float = 17
        /// How far it runs along the head.
        var long: Float = 1.8
        /// Rolled over, like a quiff, instead of ending in a point.
        var isRolled = false
    }
    /// Half width and height, from the crown down.
    public var mass: [V2]
    public var depth: Float = 0.96, back: Float = 1.5
    /// Long hair gets flatter on its way down and lies on the back: depth and distance from the middle at the lowest point.
    public var fall: (depth: Float, back: Float)?
    /// The border, once round from the back through the fringe: degrees round the head, height, and how tightly it lies on the head, 0 to 1.
    /// Hair covers everything above it.
    public var edge: [V3]
    public var locks: [Lock] = []
    /// Whether the ears can be seen.
    public var ears = true
    /// Fine lines from the crown down, in the same measures.
    public var strands: [[V2]] = []
    /// Balls of hair, like a bun: where, and how big.
    public var knots: [(at: V3, size: Float)] = []
    /// A big one with curls all round.
    public var cloud: (at: V3, size: Float)?
    /// A braid once round the head: how high, how thick, and in how many turns.
    public var garland: (up: Float, size: Float, turns: Int)?
    public var tails: [Strand] = []
}

/// Something soft that's tied on at one end and swings: a braid, a ponytail, the ends of a scarf.
public struct Strand: Sendable {
    /// From where it's tied on to the tip: x to our right, y up, z to the front.
    public var path: [V3]
    /// Half widths at these points.
    public var wide: [Float]
    /// Depth as a share of the width.
    public var depth: Float = 1
    /// How often it swells on its way, like a braid.
    public var waves = 0
    /// Nothing means hair, or the cloth of the garment.
    public var tone: Tone?
    /// Its colour, if it's one of the cloth's: what it's dyed in, and the print.
    public var dye: (@Sendable (Tone, Tone) -> Tone)?
    /// A ribbon in the colour of the clothes, at the start or at the tip.
    public var tie: Tie?
    public enum Tie: Sendable { case start, tip }
    /// How big its knot is, if not as usual.
    public var knot: Float?
    /// Keeps its shape and goes with the body, like a bow or a bag.
    public var stiff = false
    /// Where its flat side looks, in degrees from the front. Otherwise away from the body.
    public var turn: Float?
    /// Drawn on it, from where it's tied on to the tip.
    public var draw: Garment.Drawing?
}

extension Hairdo {
    static func of(_ look: PersonLook) -> Hairdo { all.indices.contains(look.hair) ? all[look.hair] : tousled }
    /// In the order of `PersonLook.hairNames`.
    static let all = [tousled, bob, long, bun, curls, ponytail, sidePart, braids, cropped, waves, fringed, twoBuns, longBraid, puff, pixie, locs, quiff, crownBraid]

    static let bob = Hairdo(
        mass: [V2(0, 34), V2(20, 30.5), V2(31.5, 13), V2(34.2, -7), V2(31.5, -22), V2(21, -28.5), V2(0, -30)],
        edge: parted(to: -27), ears: false, strands: combed
    )
    static let long = Hairdo(
        mass: [V2(0, 34), V2(20, 30.5), V2(31.5, 13), V2(34.2, -8), V2(34.4, -32), V2(31, -51), V2(18, -56.5), V2(0, -56)], fall: (0.5, 9),
        edge: parted(to: -53), ears: false, strands: combed
    )
    static let waves = Hairdo(
        mass: [V2(0, 34), V2(20, 30.5), V2(32, 14), V2(37.5, -5), V2(32.5, -21), V2(39.5, -38), V2(33, -50), V2(14, -53), V2(0, -53)], fall: (0.5, 9),
        edge: parted(to: -50), ears: false, strands: combed
    )

    static let tousled = Hairdo(
        mass: [V2(0, 31.5), V2(19, 28), V2(30.5, 11), V2(32.3, -4), V2(28, -18), V2(16, -25), V2(0, -26.5)], back: 1,
        edge: [
            V3(-180, -19, 0.6), V3(-150, -21, 0.6), V3(-128, -17, 0.8), V3(-110, -13, 1), V3(-98, -3, 1), V3(-84, -1, 1), V3(-73, -5, 0.8), V3(-58, 2, 1), V3(-43, 5, 1), V3(-25, 13, 1), V3(-11, 6, 0.8), V3(5.5, 13, 1),
            V3(20, 5, 0.8), V3(32, 10, 1), V3(51, 7, 1), V3(62, 1, 1), V3(73, -5, 0.8), V3(84, -1, 1), V3(98, -3, 1), V3(110, -13, 1), V3(128, -17, 0.8), V3(150, -21, 0.6),
        ],
        locks: [
            Lock(round: -90, up: 12, height: 5.5), Lock(round: 90, up: 19, height: 7), Lock(round: -145, up: 14, height: 6), Lock(round: 145, up: 17, height: 6.5), Lock(round: 90, up: 86, height: 9, spread: 16, long: 2.2),
            Lock(round: -90, up: 52, height: 11), Lock(round: 90, up: 57, height: 10.5), Lock(round: -30, up: 50, height: 8), Lock(round: 30, up: 54, height: 8), Lock(round: -150, up: 54, height: 9.5), Lock(round: 150, up: 51, height: 10),
        ],
        strands: [[V2(-8, 30), V2(-14, 24), V2(-20, 16)], [V2(20, 29), V2(27, 22), V2(27, 11)], [V2(160, 24), V2(166, 10), V2(160, -6)], [V2(-150, 24), V2(-146, 10), V2(-152, -4)]]
    )
    static let curls = Hairdo(
        mass: [V2(0, 35), V2(22, 30.5), V2(34, 13), V2(36, -5), V2(32, -22), V2(19, -31), V2(0, -33)], back: 2.5,
        edge: [V3(-180, -27, 0.4), V3(-135, -28, 0.4), V3(-105, -24, 0.4), V3(-92, -15, 0.6), V3(-82, -2, 1)] + curled + [V3(82, -2, 1), V3(92, -15, 0.6), V3(105, -24, 0.4), V3(135, -28, 0.4)],
        locks: stride(from: Float(-180), to: 180, by: 36).flatMap { [Lock(round: $0, up: -8, height: 5, spread: 15, long: 1), Lock(round: $0 + 18, up: 36, height: 5, spread: 15, long: 1)] }
            + [0, 90, 180, 270].map { Lock(round: $0, up: 68, height: 4.5, spread: 15, long: 1) },
        ears: false,
        strands: [[V2(-36, 22), V2(-30, 27), V2(-24, 22), V2(-30, 18)], [V2(-8, 25), V2(-2, 30), V2(5, 25), V2(-2, 21)], [V2(18, 24), V2(25, 28), V2(32, 23), V2(25, 19)], [V2(140, 12), V2(148, 18), V2(156, 12), V2(148, 7)], [V2(-160, 2), V2(-150, 8), V2(-142, 2), V2(-151, -4)]]
    )
    static let cropped = Hairdo(
        mass: [V2(0, 31), V2(17, 27.5), V2(29.8, 11), V2(30.8, -2), V2(27.5, -15), V2(15, -23.5), V2(0, -25.5)], back: 1,
        edge: [V3(-180, -16, 1), V3(-140, -15, 1), V3(-108, -7, 1), V3(-92, 2, 1), V3(-74, 2, 1), V3(-54, 13, 1), V3(-20, 18.5, 1), V3(20, 18.5, 1), V3(54, 13, 1), V3(74, 2, 1), V3(92, 2, 1), V3(108, -7, 1), V3(140, -15, 1)]
    )
    static let sidePart = Hairdo(
        mass: [V2(0, 35.5), V2(20, 31), V2(31.5, 13), V2(32.5, -3), V2(28, -17), V2(16, -25), V2(0, -26.5)], back: 1,
        edge: [V3(-180, -19, 0.8), V3(-135, -19, 0.8), V3(-106, -10, 1), V3(-92, -1, 1), V3(-74, -4, 0.9), V3(-54, 10, 1), V3(-24, 16.5, 1), V3(8, 12, 0.8), V3(42, 15, 0.8), V3(60, 8, 1), V3(74, -4, 0.9), V3(92, -1, 1), V3(106, -10, 1), V3(135, -19, 0.8)],
        strands: [[V2(-28, 31), V2(4, 24), V2(42, 17)], [V2(-38, 28), V2(-8, 20), V2(12, 14)], [V2(170, 26), V2(164, 8), V2(168, -8)], [V2(-150, 24), V2(-146, 6), V2(-150, -8)]]
    )

    static let bun = Hairdo(
        mass: pulled, back: 1,
        edge: [V3(-180, -17, 1), V3(-140, -17, 1), V3(-106, -9, 1), V3(-90, 0, 1), V3(-76, -1, 1), V3(-48, 13.5, 1), V3(0, 19.5, 1), V3(48, 13.5, 1), V3(76, -1, 1), V3(90, 0, 1), V3(106, -9, 1), V3(140, -17, 1)],
        strands: [[V2(0, 32), V2(-26, 25), V2(-56, 14)], [V2(0, 32), V2(26, 25), V2(56, 14)], [V2(180, 30), V2(150, 14), V2(138, -10)], [V2(180, 30), V2(210, 14), V2(222, -10)]],
        knots: [(V3(0, 39, -5), 12)]
    )
    static let ponytail = Hairdo(
        mass: pulled, back: 1, edge: swept,
        strands: [[V2(0, 31), V2(0, 23), V2(-13, 17.5)], [V2(20, 30), V2(42, 20), V2(62, 9)], [V2(190, 24), V2(160, 18), V2(128, 18)], [V2(220, 6), V2(170, 4), V2(130, 12)]],
        tails: [Strand(path: [V3(25, 20, -13), V3(38, 17, -17), V3(44.5, 1, -17), V3(41, -18, -15), V3(36, -33, -13)], wide: [4, 7.5, 8.5, 7, 2.5], tie: .start)]
    )
    static let braids = Hairdo(
        mass: pulled, back: 1, edge: swept, ears: false,
        strands: [[V2(0, 32), V2(0, 24), V2(-13, 17.5)], [V2(20, 30), V2(42, 20), V2(62, 9)], [V2(180, 31), V2(180, 8), V2(180, -16)], [V2(-125, 22), V2(-112, 6), V2(-102, -8)], [V2(125, 22), V2(112, 6), V2(102, -8)]],
        tails: [-1, 1].map { s in Strand(path: [V3(s * 28, -9, -5), V3(s * 32, -18, -4), V3(s * 33.5, -33, -2), V3(s * 34, -49, 0)], wide: [6, 7.4, 7, 5], waves: 4, tie: .tip) }
    )

    /// A bob with a fringe, cut with a ruler.
    static let fringed = Hairdo(
        mass: [V2(0, 34.5), V2(21, 31), V2(33, 13), V2(36.6, -6), V2(36.4, -17), V2(31, -24), V2(0, -26)], back: 1.8,
        edge: [
            V3(-180, -23, 0), V3(-140, -23, 0), V3(-105, -22.5, 0), V3(-82, -21, 0), V3(-72, -20, 0.1), V3(-66, -8, 0.5), V3(-60, 2.5, 0.9), V3(-40, 4, 1), V3(-14, 5, 1), V3(14, 5, 1), V3(40, 4, 1), V3(60, 2.5, 0.9),
            V3(66, -8, 0.5), V3(72, -20, 0.1), V3(82, -21, 0), V3(105, -22.5, 0), V3(140, -23, 0),
        ],
        ears: false,
        strands: [[V2(-8, 30), V2(-13, 18), V2(-15, 7)], [V2(10, 30), V2(16, 18), V2(18, 7)], [V2(34, 28), V2(44, 16), V2(47, 6)], [V2(-34, 28), V2(-42, 16), V2(-45, 6)], [V2(120, 24), V2(118, 6), V2(120, -14)], [V2(-120, 24), V2(-118, 6), V2(-120, -14)], [V2(172, 26), V2(176, 6), V2(174, -14)]]
    )
    static let twoBuns = Hairdo(
        mass: pulled, back: 1, edge: swept,
        strands: [[V2(0, 32), V2(0, 25), V2(-13, 17.5)], [V2(8, 31), V2(38, 24), V2(62, 9)], [V2(180, 31), V2(180, 8), V2(180, -16)], [V2(-130, 24), V2(-112, 20), V2(-92, 16)], [V2(130, 24), V2(112, 20), V2(92, 16)]],
        knots: [(V3(-24, 29, -4), 11), (V3(24, 29, -4), 11)]
    )
    /// It took a whole film to braid.
    static let longBraid = Hairdo(
        mass: [V2(0, 34), V2(19, 30), V2(31, 12.5), V2(33, -3), V2(30.5, -17), V2(19, -26), V2(0, -28)], back: 1.4, edge: swept, ears: false,
        strands: [[V2(-20, 32), V2(14, 25), V2(46, 14)], [V2(-34, 29), V2(-8, 21), V2(8, 17.5)], [V2(-150, 24), V2(-190, 10), V2(-234, -8)], [V2(-120, 10), V2(-168, -4), V2(-230, -15)]],
        tails: [Strand(path: [V3(25, -14, 6), V3(29, -25, 15), V3(27, -40, 20), V3(25.6, -56, 21.4), V3(25, -71, 21.4)], wide: [7, 8, 7.8, 7, 5.2], waves: 6, tie: .tip)]
    )
    /// Held up by a band, and then it does what it wants.
    static let puff = Hairdo(
        mass: pulled, back: 1,
        edge: [V3(-180, -17, 1), V3(-140, -17, 1), V3(-106, -9, 1), V3(-90, 0, 1), V3(-76, -1, 1), V3(-48, 13.5, 1), V3(0, 19.5, 1), V3(48, 13.5, 1), V3(76, -1, 1), V3(90, 0, 1), V3(106, -9, 1), V3(140, -17, 1)],
        strands: [[V2(0, 32), V2(-26, 25), V2(-56, 14)], [V2(0, 32), V2(26, 25), V2(56, 14)], [V2(180, 30), V2(150, 14), V2(138, -10)], [V2(180, 30), V2(210, 14), V2(222, -10)]],
        cloud: (V3(0, 44, -5), 23)
    )
    static let pixie = Hairdo(
        mass: [V2(0, 33), V2(19, 29.5), V2(31.2, 13), V2(32.4, -2), V2(28.4, -15), V2(15, -23), V2(0, -24.5)], back: 1.4,
        edge: [
            V3(-180, -20, 1), V3(-160, -16, 1), V3(-140, -19, 1), V3(-120, -12, 1), V3(-102, -6, 1), V3(-90, 1, 1), V3(-80, -7, 0.9), V3(-72, -12, 0.9), V3(-65, -1, 1), V3(-50, 7, 1), V3(-30, 12, 1), V3(-12, 8, 0.9), V3(2, 12, 1),
            V3(18, 6, 0.9), V3(34, 10, 1), V3(50, 3, 0.9), V3(62, 5, 1), V3(70, -12, 0.9), V3(80, -7, 0.9), V3(90, 1, 1), V3(102, -6, 1), V3(120, -12, 1), V3(140, -19, 1), V3(160, -16, 1),
        ],
        locks: [Lock(round: -70, up: 74, height: 5), Lock(round: 100, up: 66, height: 5.5), Lock(round: 180, up: 50, height: 5)],
        strands: [[V2(-60, 28), V2(-20, 26), V2(14, 12)], [V2(-70, 24), V2(-34, 20), V2(-14, 11)], [V2(-50, 31), V2(16, 28), V2(44, 13)], [V2(165, 24), V2(162, 6), V2(160, -10)], [V2(-140, 22), V2(-138, 4), V2(-140, -12)]]
    )
    static let locs = Hairdo(
        mass: [V2(0, 35), V2(20, 31.5), V2(32.6, 14), V2(34.4, -4), V2(31, -18), V2(18, -26), V2(0, -28)], back: 1.8,
        edge: [V3(-180, -22, 0.4), V3(-140, -22, 0.4), V3(-106, -16, 0.5), V3(-90, -8, 0.6), V3(-76, -6, 0.8), V3(-62, 4, 1), V3(-46, 12, 1), V3(-16, 18, 1), V3(16, 17, 1), V3(46, 12, 1), V3(62, 4, 1), V3(76, -6, 0.8), V3(90, -8, 0.6), V3(106, -16, 0.5), V3(140, -22, 0.4)],
        ears: false,
        strands: stride(from: Float(-165), through: 165, by: 30).map { [V2($0 * 0.4, 33), V2($0 * 0.8, 24), V2($0, 8)] },
        tails: [(-78, -34, 0), (-114, -44, 1), (-150, -50, 0), (150, -50, 1), (114, -44, 0), (78, -34, 1)].map { (a: Float, low: Float, k: Int) in
            let x = sin(a.radians), z = cos(a.radians), up: Float = k == 0 ? -2 : -6
            return Strand(path: [V3(x * 30.5, up, z * 29 - 1.5), V3(x * 35, up - 12, z * 33 - 2), V3(x * 35.5, (up + low) / 2 - 6, z * 33.5 - 2), V3(x * 34.5, low, z * 32.5 - 2)], wide: [4.2, 4.6, 4.5, 3.6], waves: 3)
        }
    )
    /// Up, over, and it stays there.
    static let quiff = Hairdo(
        mass: [V2(0, 36), V2(19, 32), V2(30.6, 15), V2(31.4, 0), V2(27.6, -14), V2(15, -23), V2(0, -25)], back: 0.6,
        edge: [V3(-180, -16, 1), V3(-140, -15, 1), V3(-108, -7, 1), V3(-92, 2, 1), V3(-76, 0, 1), V3(-58, 12, 1), V3(-30, 19, 1), V3(0, 21, 1), V3(30, 18, 1), V3(58, 11, 1), V3(76, 0, 1), V3(92, 2, 1), V3(108, -7, 1), V3(140, -15, 1)],
        // A point that high is a horn from behind.
        locks: [Lock(round: 24, up: 70, height: 13, spread: 36, long: 1.7, isRolled: true), Lock(round: -50, up: 72, height: 9, spread: 28, long: 1.5), Lock(round: 84, up: 58, height: 7, spread: 20)],
        strands: [[V2(-40, 22), V2(-30, 30), V2(10, 35)], [V2(-12, 22), V2(0, 30), V2(40, 34)], [V2(18, 21), V2(30, 28), V2(70, 31)], [V2(170, 26), V2(164, 8), V2(168, -8)], [V2(-150, 24), V2(-146, 6), V2(-150, -8)]]
    )
    /// Braided round the head like a crown.
    static let crownBraid = Hairdo(
        mass: pulled, back: 1, edge: swept,
        strands: [[V2(0, 33), V2(0, 27), V2(0, 22)], [V2(60, 31), V2(60, 26), V2(62, 20)], [V2(-60, 31), V2(-60, 26), V2(-62, 20)], [V2(180, 2), V2(176, -8), V2(178, -16)], [V2(140, 0), V2(136, -8), V2(138, -14)], [V2(-140, 0), V2(-136, -8), V2(-138, -14)]],
        // Close enough to lie on each other, or it's a string of beads.
        garland: (18, 6.6, 18)
    )

    // MARK: What several of them share

    /// A parting in the middle, the face free, and hair beside it down to `low`.
    private static func parted(to low: Float) -> [V3] {
        [
            V3(-180, low + 0.5, 0), V3(-150, low, 0), V3(-120, low - 0.5, 0), V3(-98, low, 0), V3(-84, low + 3, 0), V3(-79, -15, 0.2), V3(-72, -7, 0.6), V3(-63, -6.5, 0.8), V3(-56, -1, 1), V3(-49, 3.5, 1),
            V3(-30, 11, 1), V3(-8, 19, 1), V3(8, 17.5, 1), V3(22.5, 14, 1), V3(48, 6, 1), V3(56, 0.5, 1), V3(63, -6.5, 0.8), V3(72, -7, 0.6), V3(79, -15, 0.2), V3(84, low + 3, 0), V3(98, low, 0),
            V3(120, low - 0.5, 0), V3(150, low, 0),
        ]
    }
    private static let combed = [[V2(-14, 31), V2(-24, 24), V2(-36, 16), V2(-45, 8)], [V2(14, 31), V2(30, 24), V2(44, 15), V2(54, 5)], [V2(110, 24), V2(112, 8), V2(108, -10)], [V2(152, 26), V2(146, 8), V2(148, -12)],
                                 [V2(-168, 26), V2(-176, 6), V2(-172, -16)], [V2(-125, 25), V2(-120, 6), V2(-124, -12)]]
    private static let curled = [(-70, 4), (-60, 9), (-46, 13), (-34, 10.5), (-24, 10), (-15, 13), (-6, 15), (3, 13), (12, 10.5), (22, 12), (31, 14), (42, 11), (54, 6), (70, 3)].map { V3($0.0, $0.1, 0.9) } as [V3]
    /// Pulled back tightly.
    private static let pulled = [V2(0, 33.5), V2(18, 29.5), V2(30.5, 12), V2(31.5, -3), V2(28, -17), V2(16, -24.5), V2(0, -26)]
    private static let swept = [V3(-180, -18, 1), V3(-140, -18, 1), V3(-106, -10, 1), V3(-90, -3, 1), V3(-76, -4, 1), V3(-52, 8, 1), V3(-40, 9, 1), V3(-16, 16, 1), V3(18, 17.5, 1), V3(52, 10, 1), V3(76, -4, 1), V3(90, -3, 1), V3(106, -10, 1), V3(140, -18, 1)]
}
