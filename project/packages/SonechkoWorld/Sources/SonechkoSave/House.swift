import HearthCore

/// How her house looks. All of it is hers to change, and none of it matters to the rules.
public struct House: Codable, Equatable, Sendable {
    /// The style of each piece of furniture.
    public var styles: [ProjectID: Int] = [:]
    /// Wallpaper and floor of each room, by the chapter that built it.
    public var walls: [ChapterID: Int] = [:]
    public var floors: [ChapterID: Int] = [:]
    public init() {}
}
