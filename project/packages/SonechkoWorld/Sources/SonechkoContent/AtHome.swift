import HearthCore

/// What becomes of a thing once somebody at home has it.
public enum Fate: Sendable, Equatable {
    /// It moves in and stays: on a shelf or a table, on the floor, or hanging.
    case top, floor, hang
    case worn, eaten
    /// Buttons and flour: part of something else by tomorrow.
    case used
    /// Too big for this house. The neighbours are delighted.
    case nextDoor

    public var movesIn: Bool { self == .top || self == .floor || self == .hang }
}

public enum AtHome {
    /// One letter for each level: t top, f floor, h hanging, w worn, e eaten, u used, n next door.
    private static let letters: [ChainID: String] = [
        "cloth": "ututffnnffhh",
        "wood": "uuuffnnnnnnf",
        "light": "uttthtfhfttt",
        "green": "utttthfffnnf",
        "clay": "uttttttttttf",
        "bake": "uueeeeeettet",
        "wool": "utwwwwffww",
        "toy": "utttttftff",
        "paper": "utttfnff",
        "curio": "ttttttnftt",
        "bloom": "utttfffffn",
        "party": "uhhhhftf",
        "berry": "eeete",
        // What comes home from the old wall
        "find": "tttttttttttt",
    ]

    public static func levels(of family: ChainID) -> Int { letters[family]?.count ?? 0 }

    public static func fate(_ item: ItemID) -> Fate {
        let parts = item.rawValue.split(separator: ".")
        guard parts.count == 2, let tier = Int(parts[1]), let row = letters[ChainID(String(parts[0]))], tier >= 1, tier <= row.count else { return .used }
        return switch row[row.index(row.startIndex, offsetBy: tier - 1)] {
        case "t": .top
        case "f": .floor
        case "h": .hang
        case "w": .worn
        case "e": .eaten
        case "n": .nextDoor
        default: .used
        }
    }

    /// How wide it is in a room, where a person is about 60 wide.
    public static func width(_ item: ItemID) -> Double {
        let special: [ItemID: Double] = [
            "cloth.2": 22, "cloth.5": 46, "cloth.6": 50, "cloth.11": 100, "cloth.12": 78, "cloth.9": 84, "cloth.10": 70, "wood.4": 44, "wood.5": 58, "wood.12": 120, "light.2": 24, "light.3": 28, "light.7": 66, "light.9": 84,
            "light.8": 62, "light.5": 44, "light.12": 40, "green.2": 24, "green.3": 26, "green.4": 30, "green.5": 36, "green.6": 46, "green.7": 66, "green.8": 72, "green.9": 70, "green.12": 120, "clay.2": 24, "clay.12": 92, "curio.1": 22, "curio.2": 24,
            "curio.3": 22, "toy.2": 24, "toy.4": 24, "toy.7": 72, "toy.8": 40, "toy.9": 76, "toy.10": 80, "paper.5": 52, "paper.7": 88, "paper.8": 84, "bloom.2": 22, "bloom.3": 26, "bloom.6": 68, "bloom.7": 104, "bloom.8": 92,
            "bloom.9": 86, "party.2": 70, "party.3": 34, "party.4": 78, "party.5": 78, "party.6": 60, "party.8": 88,
            "find.2": 38, "find.3": 34, "find.5": 40, "find.6": 34, "find.7": 26, "find.8": 38, "find.9": 40, "find.10": 42, "find.11": 36, "find.12": 34,
        ]
        if let w = special[item] { return w }
        return switch fate(item) { case .floor: 60; case .hang: 52; default: 32 }
    }
}
