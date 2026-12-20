import Foundation
import SonechkoContent

/// The ladybug's notes. Their text is personal, so it lives in a file that's never committed.
enum Notes {
    static let texts: [String] = {
        guard let url = Bundle.main.url(forResource: "notes", withExtension: "json"), let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return list
    }()

    static func text(_ chapter: Int) -> String { texts.indices.contains(chapter) && !texts[chapter].isEmpty ? texts[chapter] : Story.missingNote }
}
