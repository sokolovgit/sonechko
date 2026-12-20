import Foundation
import HearthCore
import SonechkoContent

struct Settings: Codable, Equatable {
    var effects = 0.8
    var music = 0.5
    var haptics = 1.0
}

/// What the story has already shown.
struct Progress: Codable, Equatable {
    /// Chapters whose opening and newcomers are done.
    var opened = 0
    /// Chapters whose finale has been seen.
    var finales = 0
    var created: Set<PersonID> = []
    /// Projects that are paid for but haven't had their moment at home yet.
    var unrevealed: [ProjectID] = []
    var coachDone = false
    /// What was asked for at the hug counter and has been received in real life.
    var kept: [String: Int] = [:]
    /// The day each album picture was taken.
    var pictures: [Int: Date] = [:]
}

struct SaveFile: Codable {
    static let version = 1
    var version = SaveFile.version
    var state: GameState
    var family: Family
    var settings: Settings
    var progress: Progress

    private static var folder: URL { URL.applicationSupportDirectory.appending(path: "Sonechko") }
    private static var file: URL { folder.appending(path: "save.json") }
    private static var backup: URL { folder.appending(path: "save.backup.json") }

    static func load() -> SaveFile? { read(file) ?? read(backup) }

    private static func read(_ url: URL) -> SaveFile? {
        guard let data = try? Data(contentsOf: url), let save = try? JSONDecoder().decode(SaveFile.self, from: data), save.version == version,
              save.state.version == GameState.version else { return nil }
        return save
    }

    /// Writes next to the old save first, so a crash can never leave half a file.
    func write() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        let files = FileManager.default
        try? files.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        if files.fileExists(atPath: Self.file.path) {
            try? files.removeItem(at: Self.backup)
            try? files.copyItem(at: Self.file, to: Self.backup)
        }
        try? data.write(to: Self.file, options: .atomic)
    }

    static func erase() { try? FileManager.default.removeItem(at: folder) }
}

/// The ladybug's notes. Their text is personal, so it lives in a file that's never committed.
enum Notes {
    static let texts: [String] = {
        guard let url = Bundle.main.url(forResource: "notes", withExtension: "json"), let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return list
    }()

    static func text(_ chapter: Int) -> String { texts.indices.contains(chapter) && !texts[chapter].isEmpty ? texts[chapter] : Story.missingNote }
}
