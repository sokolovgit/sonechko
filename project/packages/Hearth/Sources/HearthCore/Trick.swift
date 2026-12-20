/// Something the board can do once the right piece stands at home. Each one is a sentence a player can remember.
public enum Trick: Codable, Sendable, Hashable {
    /// By day one column lies in the sun, and merges there give double warmth. After dark, lamps reach all eight cells around them.
    case sunnyColumn
    /// Things of this family from this level on hand the warmth they get to their other neighbours.
    case passesOn(ChainID, from: Int)
    /// The cat comes to sleep on one of these and leaves a twin for something lonely.
    case catNap(ChainID, from: Int)
    /// Gets a level by itself when it's warm, beside this producer.
    case rises(ChainID, beside: ChainID)
    /// Gets a level by itself when it's warm, in the sun or beside a lamp.
    case growsInLight(ChainID)
    /// Can be dropped on any ring to warm it.
    case fuel(ChainID)
    /// When it's warm it strikes, and that warms every other ring.
    case strikes(ItemID)
    /// When they're warm, a butterfly comes and raises a neighbour.
    case butterflies(ChainID, from: Int)
    /// Tap it: it drives along its row, and every pair of twins there merges one level higher than usual.
    case train(ItemID, becomes: ItemID)
}

/// The numbers behind the tricks.
enum Warmth {
    /// What waking up gives to each neighbour.
    static let waking = 3
    /// Rings of things that gain a level, per level they have.
    static let perLevel = 5
    static let nap = 12, clock = 25, strike = 10, flowers = 30
    /// Nothing gets above this level by itself.
    static let highest = 6
    static let trainHighest = 7
    static let napMerges = 20, napPause = 60
    static let day = 7..<19
}
