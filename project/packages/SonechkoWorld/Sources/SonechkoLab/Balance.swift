import Foundation
import HearthSound
import SonechkoScore

/// How far each tune of a recording stands out from everybody else, measured where its notes begin.
public struct Balance {
    public struct Part {
        public let tune: String, lead: String
        /// In LU. Much less and the tune gets lost, much more and it's all she hears.
        public let above: Double
    }
    public let parts: [Part]

    public init(_ piece: Arrangement) {
        func loudness(of voice: Arrangement.Voice) -> Loudness {
            let mix = Music.play(piece) { $0.part == voice }
            mix.settle(light: piece.theme.light)
            return Loudness(mix.left, mix.right)
        }
        guard piece.sections.contains(where: { $0.tune != nil }) else { parts = []; return }
        let tune = loudness(of: .tune), others = loudness(of: .others), bars = piece.sheet.bars, beat = (bars[1] - bars[0]) / Double(piece.theme.metre.beats)
        parts = piece.sections.compactMap { section in
            guard let name = section.part.tune, let lead = section.part.lead else { return nil }
            // An upbeat comes a little before its first bar.
            let time = bars[section.bars.lowerBound] - beat..<bars[section.bars.upperBound] - 0.01
            let starts = piece.sounds.filter { $0.part == .tune && time.contains($0.at) }.map { tune.over($0.at, 0.4) - others.over($0.at, 0.4) }.sorted()
            return Part(tune: name, lead: lead.instrument.rawValue, above: starts[starts.count / 2])
        }
    }
}
