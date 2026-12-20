import HearthCore

/// What's new at home, for a house that was there before the last big change. New houses find it out by themselves.
public enum News {
    /// Goes up by one with every page. Each page is shown once.
    public static let number = 1

    public struct Entry: Sendable {
        /// The item that stands for it.
        public let picture: ItemID
        public let title: String, text: String
    }

    public static let entries: [Entry] = [
        Entry(picture: "parcel.2", title: "Merge beside it", text: "Every merge warms what lies next to it. Warmth opens parcels and boxes."),
        Entry(picture: "wood.5", title: "Bit by bit", text: "Big wishes take their things one at a time. Bring them as soon as they're ready."),
        Entry(picture: "cloth.5", title: "It moves in", text: "The first of everything you give somebody finds a place in the house. Hold it to move it."),
        Entry(picture: "toy.3", title: "The brush", text: "Walls, floors, wood and cloth, in any colour. Paint the walls with your finger."),
        Entry(picture: "sew.5", title: "Workplaces grow", text: "Three little pieces, and a workbench gets better. They hide in big parcels."),
    ]
}
