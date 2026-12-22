import HearthCore

/// A short mark of the board, the same on every phone and in every run. The phone writes one into the diary now and then,
/// and a replay that comes to a different one is no longer on the board she played on.
public enum Fingerprint {
    /// The name of the diary event that carries one.
    public static let event = "sum"
    /// Moves between two of them.
    public static let every = 20

    /// What's in every cell, the coins, the sunshine and the level.
    public static func of(_ state: GameState) -> String {
        var text = "\(state.coins) \(state.energy) \(state.level)"
        for cell in state.cells { text += " \(cell.cover.rawValue.prefix(1))\(cell.piece?.item.rawValue ?? "")" }
        let sum = fnv1a(text)
        return String(repeating: "0", count: 16 - String(sum, radix: 16).count) + String(sum, radix: 16)
    }

    /// FNV-1a with 64 bits. Swift's own hashes are seeded anew in every run, so they can't be compared.
    static func fnv1a(_ text: String) -> UInt64 {
        text.utf8.reduce(0xcbf2_9ce4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 }
    }
}
