/// Something the board can do once the right piece stands at home. Each one is a sentence a player can remember.
public enum Trick: Codable, Sendable, Hashable {
    /// An emptied parcel leaves this box. When it's warm the cat climbs in, sleeps, and leaves a twin for something lonely.
    case catBox(ItemID)
    /// When it's warm, a tap sends it along its row, and every pair of twins there merges one level higher than usual.
    case train(ItemID)
    /// Things of this family from this level on hand the warmth they get to their other neighbours.
    case passesOn(ChainID, from: Int)
    /// When it's warm it strikes, and that warms every other ring.
    case strikes(ItemID)
}

/// The numbers behind warmth.
enum Warmth {
    /// What waking up gives to each neighbour.
    static let waking = 3
    static let catBox = 12, train = 25, clock = 25, strike = 10
    /// Nothing gets above this level by a present from the cat, or by the train.
    static let highestTwin = 6, highestByTrain = 7
    static let napMerges = 20
    /// Parcels from this size on leave a box that's big enough for a cat.
    static let boxFrom = 2
}
