import Foundation

/// Brings old saves up to date while they're still plain JSON, so nothing is lost when types change.
public enum Upgrade {
    public typealias JSON = [String: Any]
    public enum Failure: Error { case notASave, tooNew(Int) }

    /// What has to change in a save of each version to make it the next one.
    /// Version 3 has been on a phone since 20 December 2026, so anything that isn't just a new field needs a step from now on.
    static let steps: [Int: @Sendable (inout JSON) -> Void] = [
        // Version 2 only added fields.
        1: { _ in },
        2: { OldBoard.upgrade(&$0) },
    ]

    static func run(_ save: JSON, fresh: JSON) throws -> JSON {
        var save = save
        var version = save["version"] as? Int ?? 1
        guard version <= SaveFile.version else { throw Failure.tooNew(version) }
        while version < SaveFile.version {
            steps[version]?(&save)
            version += 1
        }
        save["version"] = version
        return fill(save, from: fresh)
    }

    /// Adds fields an old save doesn't have yet, with the values of a new game. Lists stay as they are.
    static func fill(_ old: JSON, from fresh: JSON) -> JSON {
        old.merging(fresh) { mine, new in
            if let mine = mine as? JSON, let new = new as? JSON { fill(mine, from: new) } else { mine }
        }
    }
}
