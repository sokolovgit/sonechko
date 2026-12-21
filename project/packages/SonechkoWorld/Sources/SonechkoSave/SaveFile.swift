import Foundation
import HearthCore
import SonechkoContent
import SonechkoScore

public struct GameSettings: Codable, Equatable, Sendable {
    public var effects = 0.8
    public var music = 0.5
    /// How often there's music.
    public var pace = Programme.Pace.nowAndThen
    public var haptics = 1.0
    /// Whether the play diary is kept, and whether the button for writing notes into it shows. Both start switched off from 1.0.0.
    public var diary = true
    public var pencil = true
    public init() {}
}

/// What the story has already shown.
public struct StoryProgress: Codable, Equatable, Sendable {
    /// Chapters whose opening and newcomers are done.
    public var opened = 0
    /// Chapters whose finale has been seen.
    public var finales = 0
    public var created: Set<PersonID> = []
    /// Projects that are paid for but haven't had their moment at home yet.
    public var unrevealed: [ProjectID] = []
    public var coachDone = false
    /// Somebody has asked what the house is called.
    public var plate = false
    /// The room she was in last. The front door leads back there.
    public var room: Int?
    /// What was asked for at the hug counter and has been received in real life.
    public var kept: [String: Int] = [:]
    /// The day each album picture was taken.
    public var pictures: [Int: Date] = [:]
    /// Each evening at the end of a chapter, as it was.
    public var evenings: [Int: Evening] = [:]
    /// The ladybug's notes she has read, by chapter.
    public var notes: Set<Int> = []
    /// When she last picked a habit for somebody. One an evening is enough.
    public var habitPicked: Date?
    /// The dish that's on the table at home, until everybody has sat down to it.
    public var supper: Int?
    /// How often each little scene at home has been played. New ones come first.
    public var scenes: [String: Int] = [:]
    /// A hand has shown how new paper is painted on, which it does once.
    public var paintHintShown = false
    /// The last things she did at home, oldest first.
    public var memories: [Memory] = []
    /// The board's tricks whose lesson she has seen. Nothing means a save from before they were kept, where everything it knows counts as seen.
    public var lessons: Set<Trick>?
    /// What somebody at home would like changed about the house itself, if anything.
    public var houseWish: HouseRequest?
    /// Every wall, floor and drawing she has changed, as "wall.0". Nobody asks for those first.
    public var houseDone: Set<String> = []
    /// How often somebody has asked for something for the house, by chapter.
    public var houseOffers: [Int: Int] = [:]
    /// How many pieces stood in the house when somebody last asked.
    public var houseAskedAt = 0
    public init() {}
}

extension StoryProgress {
    /// Everybody who should live here by this chapter and hasn't been made yet, because the app closed while they were arriving.
    public func waiting(upTo chapter: Int) -> [PersonID] {
        var seen = Set<PersonID>()
        return Story.chapters.prefix(chapter + 1).flatMap(\.arrives).filter { seen.insert($0).inserted && !created.contains($0) }
    }

    /// Lessons that were cut short.
    public func unseen(_ tricks: [Trick]) -> [Trick] { tricks.filter { !(lessons ?? Set(tricks)).contains($0) } }
}

/// A room with everybody in it, kept the way it was that day.
public struct Evening: Codable, Equatable, Sendable {
    public var house: House
    public var family: Family
    public init(house: House, family: Family) {
        self.house = house
        self.family = family
    }
}

/// Everything that's remembered between sessions.
public struct SaveFile: Codable, Equatable, Sendable {
    /// Raise it when old saves need more than missing fields filled in, and add the step to `Upgrade.steps`.
    public static let version = 4

    public var version = SaveFile.version
    public var state: GameState
    public var family: Family
    public var house: House
    public var outings: Outings
    public var settings: GameSettings
    public var progress: StoryProgress
    /// What she has heard, so that the music doesn't repeat itself.
    public var music: Programme.Memory

    public init(state: GameState, family: Family = Family(), house: House = House(), outings: Outings = Outings(), settings: GameSettings = GameSettings(), progress: StoryProgress = StoryProgress(), music: Programme.Memory = Programme.Memory()) {
        self.state = state
        self.family = family
        self.house = house
        self.outings = outings
        self.settings = settings
        self.progress = progress
        self.music = music
    }

    public static func fresh(seed: UInt64 = 1, now: Date = Date()) -> SaveFile {
        SaveFile(state: Engine(book: World.book, seed: seed, now: now).state)
    }

    public func data() throws -> Data { try JSONEncoder().encode(self) }

    /// Opens a save from any earlier version.
    public init(data: Data) throws {
        guard let old = try JSONSerialization.jsonObject(with: data) as? Upgrade.JSON, old["state"] is Upgrade.JSON else { throw Upgrade.Failure.notASave }
        let fresh = try JSONSerialization.jsonObject(with: Self.fresh().data()) as? Upgrade.JSON ?? [:]
        self = try JSONDecoder().decode(SaveFile.self, from: JSONSerialization.data(withJSONObject: Upgrade.run(old, fresh: fresh)))
        // Recipes and families can change between versions too.
        var engine = Engine(book: World.book, state: state)
        engine.catchUp()
        state = engine.state
    }
}
