import Foundation
import HearthFigure

/// Hair as data: how wide it stands round the head, where it ends, and what sticks out. Heights are from the middle of the head.
public struct Hairdo: Sendable {
    public struct Lock: Sendable {
        /// Where it grows: degrees round the head from the front, and up from the middle.
        var round: Float, up: Float
        var height: Float, spread: Float = 17
        /// How far it runs along the head.
        var long: Float = 1.8
    }
    public var name: String
    /// Half width and height, from the crown down.
    public var mass: [V2]
    public var depth: Float = 0.96
    public var back: Float = 1.5
    /// The border, once round from the back through the fringe: degrees round the head, height, and how tightly it lies on the head, 0 to 1.
    /// Hair covers everything above it.
    public var edge: [V3]
    public var locks: [Lock] = []
    /// Whether the ears can be seen.
    public var ears = true
    /// Fine lines from the crown down, in the same measures.
    public var strands: [[V2]]
    /// Balls of hair, like a bun: where, and how big.
    public var knots: [(at: V3, size: Float)] = []
    /// Hair that hangs and swings: where it starts, how it falls, and how thick it is.
    public var tails: [(path: [V3], wide: [Float])] = []
}

extension Hairdo {
    static func of(_ look: PersonLook) -> Hairdo { look.hair == 1 ? bob : tousled }

    static let bob = Hairdo(
        name: "Bob", mass: [V2(0, 34), V2(20, 30.5), V2(31.5, 13), V2(34.2, -7), V2(31.5, -22), V2(21, -28.5), V2(0, -30)],
        edge: [
            V3(-180, -26.5, 0), V3(-150, -27, 0), V3(-120, -27.5, 0), V3(-98, -27, 0), V3(-84, -24, 0), V3(-79, -15, 0.2), V3(-72, -7, 0.6), V3(-63, -6.5, 0.8), V3(-56, -1, 1), V3(-49, 3.5, 1),
            V3(-30, 11, 1), V3(-8, 19, 1), V3(8, 17.5, 1), V3(22.5, 14, 1), V3(48, 6, 1), V3(56, 0.5, 1), V3(63, -6.5, 0.8), V3(72, -7, 0.6), V3(79, -15, 0.2), V3(84, -24, 0), V3(98, -27, 0),
            V3(120, -27.5, 0), V3(150, -27, 0),
        ],
        ears: false,
        strands: [[V2(-14, 31), V2(-24, 24), V2(-36, 16), V2(-45, 8)], [V2(14, 31), V2(30, 24), V2(44, 15), V2(54, 5)], [V2(110, 24), V2(112, 8), V2(108, -10)], [V2(152, 26), V2(146, 8), V2(148, -12)],
                  [V2(-168, 26), V2(-176, 6), V2(-172, -16)], [V2(-125, 25), V2(-120, 6), V2(-124, -12)]]
    )

    static let tousled = Hairdo(
        name: "Tousled", mass: [V2(0, 31.5), V2(19, 28), V2(30.5, 11), V2(32.3, -4), V2(28, -18), V2(16, -25), V2(0, -26.5)], back: 1,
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
}
