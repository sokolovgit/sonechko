import CoreGraphics

/// A place where something she made can stand or hang.
public struct Perch: Hashable, Sendable, Identifiable {
    public enum Kind: Sendable { case top, floor, hang }
    /// The piece and a number, or the room and a number.
    public let id: String
    public let room: Int
    /// The piece it belongs to. It's there as soon as that piece is, and slides along with it.
    public let project: String?
    /// Which of the piece's own little props steps aside for it.
    public let prop: Int?
    /// Where the thing's feet are, in room coordinates. Hanging things start here and hang down.
    public let x: CGFloat, y: CGFloat
    /// How wide a thing may be here.
    public let width: CGFloat
    public let kind: Kind

    public static let all: [Perch] = {
        var list: [Perch] = []
        func on(_ project: String, _ spots: [(CGFloat, CGFloat, CGFloat)], props: [Int?] = []) {
            let room = Furnishing.byProject[project]!.room
            for (i, s) in spots.enumerated() { list.append(Perch(id: "\(project).\(i)", room: room, project: project, prop: props.indices.contains(i) ? props[i] : nil, x: s.0, y: s.1, width: s.2, kind: .top)) }
        }
        func room(_ room: Int, _ kind: Kind, _ spots: [(CGFloat, CGFloat, CGFloat)]) {
            for s in spots { list.append(Perch(id: "room\(room).\(list.count { $0.room == room && $0.project == nil })", room: room, project: nil, prop: nil, x: s.0, y: s.1, width: s.2, kind: kind)) }
        }
        // The one room
        on("shelf", [(35, 139, 40), (79, 139, 30), (104, 139, 28)], props: [0, 1, 2])
        on("stove", [(339, 209, 42)], props: [0])
        on("table", [(331, 344, 30)], props: [0])
        room(0, .top, [(188, 164, 32), (224, 164, 32)])
        room(0, .floor, [(34, 410, 56), (112, 412, 52)])
        room(0, .hang, [(300, 14, 46), (96, 14, 46)])
        // The kitchen
        on("sink", [(125, 232, 34)], props: [0])
        on("cooker", [(229, 223, 36)], props: [0])
        on("dresser", [(277, 147, 34), (315, 147, 34), (278, 235, 25), (310, 235, 25)], props: [nil, nil, 2, 3])
        on("larder", [(366, 115, 38)])
        on("ktable", [(205, 345, 46), (245, 345, 36)], props: [0, 1])
        on("teacorner", [(374, 358, 30)], props: [0])
        room(1, .hang, [(330, 14, 44), (174, 14, 40)])
        // The nursery
        room(2, .top, [(302, 157, 32), (342, 157, 32)])
        on("changing", [(176, 226, 32), (206, 227, 28), (235, 226, 28)], props: [0, nil, 2])
        on("toyshelf", [(310, 192, 38), (362, 192, 36), (299, 247, 28), (333, 247, 28), (367, 247, 28)], props: [0, 1, 2, 3, 4])
        room(2, .floor, [(272, 352, 48)])
        room(2, .hang, [(246, 14, 44)])
        // The attic
        on("hearth", [(282, 223, 26), (307, 223, 30), (331, 223, 26)], props: [0, 1, 2])
        on("bookcase", [(349, 219, 28), (381, 219, 28)], props: [0, 1])
        on("desk", [(101, 354, 30)], props: [0])
        room(3, .floor, [(296, 404, 46)])
        room(3, .hang, [(112, 22, 46)])
        // The garden
        room(4, .floor, [(38, 300, 60), (254, 330, 60), (592, 176, 60), (748, 372, 66), (398, 226, 54)])
        room(4, .hang, [(704, 128, 46)])
        return list
    }()

    public static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}
