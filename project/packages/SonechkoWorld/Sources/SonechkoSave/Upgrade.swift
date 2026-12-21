import Foundation

/// Brings old saves up to date while they're still plain JSON, so nothing is lost when types change.
public enum Upgrade {
    public typealias JSON = [String: Any]
    public enum Failure: Error { case notASave, tooNew(Int), fromBefore(Int) }

    /// After the first playtest the game began again from the first box. Houses from before this version stay closed.
    static let first = 4

    /// What has to change in a save of each version to make it the next one. New fields need no step.
    static let steps: [Int: @Sendable (inout JSON) -> Void] = [:]

    static func run(_ save: JSON, fresh: JSON) throws -> JSON {
        var save = save
        var version = save["version"] as? Int ?? 1
        guard version <= SaveFile.version else { throw Failure.tooNew(version) }
        guard version >= first else { throw Failure.fromBefore(version) }
        while version < SaveFile.version {
            steps[version]?(&save)
            version += 1
        }
        save["version"] = version
        return postcards(in: evenings(in: fill(save, from: fresh), from: fresh), from: fresh)
    }

    /// Every evening in the album keeps a house and a family of its own. They get the same new fields.
    private static func evenings(in save: JSON, from fresh: JSON) -> JSON {
        guard var progress = save["progress"] as? JSON, let evenings = progress["evenings"] as? JSON else { return save }
        let evening = fresh.filter { ["house", "family"].contains($0.key) }
        progress["evenings"] = evenings.mapValues { ($0 as? JSON).map { fill($0, from: evening) } ?? $0 }
        return save.merging(["progress": progress]) { $1 }
    }

    /// So does everybody on the postcards from the old wall.
    private static func postcards(in save: JSON, from fresh: JSON) -> JSON {
        guard var outings = save["outings"] as? JSON, let pictures = outings["wallPictures"] as? [Any], let family = fresh["family"] as? JSON else { return save }
        outings["wallPictures"] = pictures.map { picture -> Any in
            guard var picture = picture as? JSON, let theirs = picture["family"] as? JSON else { return picture }
            picture["family"] = fill(theirs, from: family)
            return picture
        }
        return save.merging(["outings": outings]) { $1 }
    }

    /// Adds fields an old save doesn't have yet, with the values of a new game. Lists stay as they are.
    static func fill(_ old: JSON, from fresh: JSON) -> JSON {
        old.merging(fresh) { mine, new in
            if let mine = mine as? JSON, let new = new as? JSON { fill(mine, from: new) } else { mine }
        }
    }
}
