import CoreGraphics
import Foundation
import HearthInk

/// Everything the old wall needs besides the things on its board.
public enum WallArt: Hashable, Sendable {
    /// Cut into the lawn, around a board of that many cells.
    case pit(columns: Int, rows: Int, Season)
    /// A cell with one to five layers of earth. Crumbs: 0 none, 1 beside a find, 2 right over one. Through a hole in the last layer something can peek out.
    case earth(Int, variant: Int, crumbs: Int, hole: Bool)
    /// `find.3` or `tin.2` the way it lies in the earth, 100 to a cell.
    case find(String, FindLook)
    /// The same on a shelf at home, on a square canvas.
    case keepsake(String, FindLook)
    /// Behind the school, after so many finished pits. The postcard shows the middle of it.
    case place(Int, Season), postcard(Int, Season)
    case signpost(waiting: Bool), invitation
    case mark(Mark)
    case clod(Int), worm

    public enum Mark: Sendable { case done, now, later }

    var canvas: CGSize {
        switch self {
        case let .pit(c, r, _): CGSize(width: CGFloat(c) * 50 + Soil.rim * 2, height: CGFloat(r) * 50 + Soil.rim * 2)
        case .earth: Soil.canvas
        case let .find(id, _): Relic[id]?.size ?? CGSize(width: 100, height: 100)
        case .keepsake, .mark, .clod, .worm: CGSize(width: 100, height: 100)
        case .place: Place.wallSize
        case .postcard: CGSize(width: 402, height: 268)
        case .signpost: CGSize(width: 100, height: 140)
        case .invitation: CGSize(width: 300, height: 170)
        }
    }
    var isFlat: Bool { false }

    /// How wide the pit and a cell of earth are drawn when a cell is 1 wide, and how far the middle of the earth lies above the middle of its cell.
    public static let pitMargin = Soil.rim / 50 * 2
    public static let earthSize = CGSize(width: Soil.canvas.width / 100, height: Soil.canvas.height / 100)
    public static let earthRise = (Soil.top - Soil.bottom) / 200
    public static let earthVariants = 24
    public static var earthTones: [Tone] { Soil.tones }
    /// Whether somebody lives on top of this earth.
    public static func hasWorm(_ layers: Int, variant: Int) -> Bool { Soil.hasWorm(layers, variant) }
}

extension Pen {
    func wall(_ art: WallArt) {
        switch art {
        case let .pit(columns, rows, season): pit(columns: columns, rows: rows, lawn: Place.lawn(season, .day))
        case let .earth(layers, variant, crumbs, hole): earth(layers, variant: variant, crumbs: crumbs, hole: hole)
        case let .find(id, look): find(id, look)
        case let .keepsake(id, look): keepsake(id, look)
        case let .place(step, season): behindTheSchool(step, season)
        case let .postcard(step, season): postcardView(step, season)
        case let .signpost(waiting): signpost(waiting: waiting)
        case .invitation: invitation()
        case let .mark(state): pitMark(state)
        case let .clod(i): clod(i)
        case .worm: surprisedWorm()
        }
    }

    func wallThing(_ family: String, _ tier: Int) {
        switch family {
        case "tool": toolItem(tier)
        case "sherd": sherdItem(tier)
        case "roll": toolRoll()
        case "sieve": sieve()
        default: keepsake("\(family).\(tier)", .mended(nil))
        }
    }
}
