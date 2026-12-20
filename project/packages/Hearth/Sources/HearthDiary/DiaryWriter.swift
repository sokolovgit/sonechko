import Foundation
import HearthCore

/// Writes sessions into a folder, one file each, one line per entry. The oldest files go when the folder is full.
public actor DiaryWriter {
    private let folder: URL
    private let limit: Int
    private let encoder = JSONEncoder()
    private var file: FileHandle?
    private var waiting = Data()

    public init(folder: URL, limit: Int = 20_000_000) {
        self.folder = folder
        self.limit = limit
    }

    public func open(_ opening: Opening) {
        close()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        makeRoom()
        let stamp = opening.time.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true).dateSeparator(.omitted).timeSeparator(.omitted))
        let url = folder.appending(path: "session-\(stamp).jsonl")
        guard FileManager.default.createFile(atPath: url.path, contents: nil), let handle = try? FileHandle(forWritingTo: url) else { return }
        file = handle
        append(opening)
        flush()
    }

    public func write(_ entry: Entry) {
        guard file != nil else { return }
        append(entry)
        // A note is worth keeping even if the game stops a moment later.
        if case .note = entry.what { flush() } else if waiting.count > 4000 { flush() }
    }

    public func keep(_ picture: Data, named name: String) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? picture.write(to: folder.appending(path: name), options: .atomic)
    }

    public func flush() {
        guard let file, !waiting.isEmpty else { return }
        try? file.write(contentsOf: waiting)
        waiting.removeAll(keepingCapacity: true)
    }

    public func close() {
        flush()
        try? file?.close()
        file = nil
    }

    public func erase() {
        close()
        try? FileManager.default.removeItem(at: folder)
    }

    private func append(_ value: some Encodable) {
        guard let line = try? encoder.encode(value) else { return }
        waiting.append(line)
        waiting.append(UInt8(ascii: "\n"))
    }

    private func makeRoom() {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .contentModificationDateKey]
        guard let urls = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys)) else { return }
        let files = urls.compactMap { url -> (URL, Int, Date)? in
            guard let v = try? url.resourceValues(forKeys: keys), let size = v.fileSize, let date = v.contentModificationDate else { return nil }
            return (url, size, date)
        }.sorted { $0.2 > $1.2 }
        var total = 0
        for (url, size, _) in files {
            total += size
            if total > limit { try? FileManager.default.removeItem(at: url) }
        }
    }
}
