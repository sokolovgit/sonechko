import Foundation
import HearthCore
@testable import SonechkoSave
import Testing

/// A real game from each version that was ever on a phone, with the names changed. Add one for every release that changes saves.
private func old(_ version: Int) throws -> Data {
    try Data(contentsOf: #require(Bundle.module.url(forResource: "v\(version)", withExtension: "json", subdirectory: "Saves")))
}

private func inEmptyFolder(_ body: (URL) throws -> Void) rethrows {
    let folder = URL.temporaryDirectory.appending(path: "saves-\(UUID())")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(folder)
}

@Suite struct OldSaves {
    @Test func theFirstPlaytestStillOpens() throws {
        let save = try SaveFile(data: old(1))
        #expect(save.state.level == 9)
        #expect(save.state.placed.count == 10)
        #expect(save.state.coins == 1574)
        #expect(save.state.stats.merges == 862)
        #expect(save.family.names[.cat] == "Biscuit")
        #expect(save.progress.created == [.a, .b, .cat])
        #expect(save.music == .init())
        #expect(save.version == SaveFile.version)
    }

    @Test func missingFieldsGetTheirDefaults() throws {
        var json = try #require(JSONSerialization.jsonObject(with: SaveFile.fresh().data()) as? Upgrade.JSON)
        json["settings"] = ["music": 0.2]
        var state = try #require(json["state"] as? Upgrade.JSON)
        state["storage"] = nil
        state["stats"] = ["merges": 5]
        json["state"] = state
        let save = try SaveFile(data: JSONSerialization.data(withJSONObject: json))
        #expect(save.settings.music == 0.2)
        #expect(save.settings.haptics == GameSettings().haptics)
        #expect(save.settings.pace == .nowAndThen)
        #expect(save.state.stats.merges == 5)
        #expect(save.state.stats.taps == 0)
        #expect(!save.state.storage.isEmpty)
    }

    @Test func savingAndOpeningChangesNothing() throws {
        let save = try SaveFile(data: old(1))
        #expect(try SaveFile(data: save.data()) == save)
    }
}

@Suite struct Folder {
    @Test func theFirstUpdateKeepsACopyOfTheOriginal() throws {
        try inEmptyFolder { url in
            try old(1).write(to: url.appending(path: "save.json"))
            guard case let .save(save) = SaveFolder(url).load() else { Issue.record("The save didn't open"); return }
            SaveFolder(url).write(save)
            let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
            #expect(names.contains { $0.hasPrefix("before-update-v1-") })
            guard case .save = SaveFolder(url).load() else { Issue.record("The updated save didn't open"); return }
        }
    }

    @Test func aDamagedSaveFallsBackToTheBackup() throws {
        try inEmptyFolder { url in
            try Data("half a fi".utf8).write(to: url.appending(path: "save.json"))
            try old(1).write(to: url.appending(path: "save.backup.json"))
            guard case let .save(save) = SaveFolder(url).load() else { Issue.record("The backup didn't open"); return }
            #expect(save.state.level == 9)
        }
    }

    @Test func anUnreadableSaveIsNeverOverwritten() throws {
        try inEmptyFolder { url in
            let broken = Data("not a save".utf8), folder = SaveFolder(url)
            try broken.write(to: url.appending(path: "save.json"))
            guard case let .putAside(copy) = folder.load() else { Issue.record("It should have been put aside"); return }
            folder.write(.fresh())
            folder.write(.fresh())
            #expect(try Data(contentsOf: copy) == broken)
        }
    }

    @Test func aBrokenFileNeverReplacesAGoodBackup() throws {
        try inEmptyFolder { url in
            let folder = SaveFolder(url)
            try old(1).write(to: url.appending(path: "save.backup.json"))
            try Data("oops".utf8).write(to: url.appending(path: "save.json"))
            folder.write(.fresh())
            #expect(try SaveFile(data: Data(contentsOf: url.appending(path: "save.backup.json"))).state.level == 9)
        }
    }
}
