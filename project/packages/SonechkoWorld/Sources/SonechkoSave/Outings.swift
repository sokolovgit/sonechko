import HearthOuting

/// Her days out. Each place has a field of its own, so an old save finds new ones as if she had never been there.
public struct Outings: Codable, Equatable, Sendable {
    /// The old wall behind the school: the board as she left it, everything she brought home and the postcards.
    public var wall = Outing.State()
    /// Whether the caretaker's card has been taken out of the postbox.
    public var hasReadWallInvitation = false
    public init() {}
}
