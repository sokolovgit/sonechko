import Foundation
import Observation

struct TuningValues: Codable, Equatable {
    // Rules
    var maxEnergy = 100.0
    var secondsPerEnergy = 60.0
    var wishRefund = 0.3
    var mixedDrops = 0.25
    var tier2Chance = 0.15
    var rows = 9.0
    var luckySeconds = 60.0
    var mergesPerLadybug = 25.0

    // Feel
    var runWindow = 1.6
    var escalation = true
    var hints = true
    var haptics = 1.0
    var hapticDelayMs = 0.0
    var volume = 0.8
    var speed = 1.0
    var particles = 1.0
    var lift = 26.0
    var magnet = 0.75
}

@Observable
final class Tuning {
    private static let key = "tuning"

    var v: TuningValues {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(v), forKey: Self.key) }
    }

    init() {
        v = UserDefaults.standard.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(TuningValues.self, from: $0) } ?? TuningValues()
    }

    var json: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(v)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}
