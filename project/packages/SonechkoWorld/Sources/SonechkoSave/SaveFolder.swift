import Foundation

/// Where saves live on the device. It never throws away a file it can't read.
public struct SaveFolder: Sendable {
    public enum Found: Sendable {
        case nothing
        case save(SaveFile)
        /// There was a save, but it couldn't be opened. It was put aside under this name.
        case putAside(URL)
        /// A house from before the game began again. It's put aside too, and a new one starts.
        case fromBefore(URL)
    }

    let folder: URL
    private var file: URL { folder.appending(path: "save.json") }
    private var backup: URL { folder.appending(path: "save.backup.json") }

    public init(_ folder: URL) { self.folder = folder }

    public func load(now: Date = Date()) -> Found {
        var isOld = false, unread: URL?
        for url in [file, backup] {
            guard let data = try? Data(contentsOf: url) else { continue }
            do {
                let save = try SaveFile(data: data)
                keepOriginal(data, now)
                // The backup opened, but whatever the main file was stays here too.
                if let unread { try? FileManager.default.copyItem(at: unread, to: folder.appending(path: "\(isOld ? "first-house" : "unreadable")-\(Self.stamp(now)).json")) }
                return .save(save)
            } catch Upgrade.Failure.fromBefore { isOld = true; unread = unread ?? url } catch { unread = unread ?? url }
        }
        guard FileManager.default.fileExists(atPath: file.path) || FileManager.default.fileExists(atPath: backup.path) else { return .nothing }
        let safe = folder.appending(path: "\(isOld ? "first-house" : "unreadable")-\(Self.stamp(now)).json")
        try? FileManager.default.copyItem(at: FileManager.default.fileExists(atPath: file.path) ? file : backup, to: safe)
        return isOld ? .fromBefore(safe) : .putAside(safe)
    }

    /// The first time a save from an older version is opened, a copy of the original stays here.
    private func keepOriginal(_ data: Data, _ now: Date) {
        let version = ((try? JSONSerialization.jsonObject(with: data)) as? Upgrade.JSON)?["version"] as? Int ?? 1
        guard version < SaveFile.version else { return }
        try? data.write(to: folder.appending(path: "before-update-v\(version)-\(Self.stamp(now)).json"), options: .atomic)
    }

    /// Keeps the previous save as a backup, then writes the new one in one go, so a crash can't leave half a file.
    public func write(_ save: SaveFile) {
        guard let data = try? save.data() else { return }
        let files = FileManager.default
        try? files.createDirectory(at: folder, withIntermediateDirectories: true)
        if let old = try? Data(contentsOf: file), (try? SaveFile(data: old)) != nil {
            try? old.write(to: backup, options: .atomic)
        }
        try? data.write(to: file, options: .atomic)
    }

    /// Another house moves in. The one that was here stays in a file of its own.
    public func swap(for save: SaveFile, now: Date = Date()) {
        if FileManager.default.fileExists(atPath: file.path) { try? FileManager.default.copyItem(at: file, to: folder.appending(path: "swapped-\(Self.stamp(now)).json")) }
        write(save)
    }

    /// Starting over still keeps one copy of the game that was given up.
    public func erase(now: Date = Date()) {
        let files = FileManager.default
        if files.fileExists(atPath: file.path) { try? files.copyItem(at: file, to: folder.appending(path: "started-over-\(Self.stamp(now)).json")) }
        try? files.removeItem(at: file)
        try? files.removeItem(at: backup)
    }

    private static func stamp(_ date: Date) -> String {
        date.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false).timeSeparator(.omitted).dateSeparator(.omitted))
    }
}
