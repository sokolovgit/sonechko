import Foundation
import HearthSound

/// Decides what the house plays next, like a good host: something that suits the room and the hour, nothing she heard a moment ago,
/// and quiet in between. It has no clock and makes no sound. Whoever asks says where she is and what time it is.
public struct Programme: Sendable {
    public enum Pace: String, Codable, CaseIterable, Sendable {
        case nowAndThen, often, always

        /// Seconds between two pieces.
        func rest(atBoard: Bool) -> ClosedRange<Double> {
            switch self {
            case .nowAndThen: atBoard ? 90...150 : 45...90
            case .often: atBoard ? 40...70 : 25...45
            case .always: 12...25
            }
        }
    }

    public struct Scene: Sendable {
        package let time: Date, hour: Int, chapter: Int, isAtBoard: Bool
        public init(time: Date, hour: Int, chapter: Int, isAtBoard: Bool) {
            self.time = time
            self.hour = hour
            self.chapter = chapter
            self.isAtBoard = isAtBoard
        }
        var isNight: Bool { hour >= 22 || hour < 7 }
        var isEvening: Bool { (19..<22).contains(hour) }
    }

    /// What was played and when, newest last. Kept between launches, so that no session starts like the one before.
    public struct Memory: Codable, Equatable, Sendable {
        struct Play: Codable, Equatable, Sendable {
            let name: String, at: Date
        }
        /// The last few.
        var plays: [Play] = []
        /// How often each recording was ever played.
        var counts: [String: Int] = [:]
        /// What the last few sessions began with.
        var openers: [String] = []
        public init() {}

        mutating func add(_ name: String, at time: Date) {
            plays = (plays + [Play(name: name, at: time)]).suffix(48)
            counts[name, default: 0] += 1
        }

        /// How often she has heard the tune she knows best in a recording, or twice the recording itself if it has none.
        /// The theme of the night changes so little that it wears out twice as fast.
        func wear(of one: Recording) -> Int {
            let times = one.tunes.filter { $0 != "hook" }.map { tune in
                Music.recordings.reduce(0) { $0 + ($1.theme == one.theme && $1.tunes.contains(tune) ? counts[$1.name, default: 0] : 0) }
            }.max() ?? counts[one.name, default: 0] * 2
            return one.place == .night ? times * 2 : times
        }
    }

    private static let absence = 900.0

    public var pace = Pace.nowAndThen
    public private(set) var memory: Memory
    private var dice: Noise
    /// The rest that's going on: how long it has lasted, where between short and long it should end, and whether it rains.
    private var rest: (passed: Double, length: Double, isRainy: Bool)?
    private var lastSound: RoomSound?
    private var isArriving = false

    public init(memory: Memory = Memory(), seed: UInt64) {
        self.memory = memory
        dice = Noise(seed)
    }

    private mutating func roll() -> Double { (dice.white() + 1) / 2 }

    public mutating func next(in scene: Scene) -> Turn {
        // Whoever was away for a while is greeted with music, as if the game had just been opened.
        if let last = memory.plays.last, scene.time.timeIntervalSince(last.at) > Self.absence { rest = nil }
        guard let now = rest else { return play(in: scene, opens: true) }
        let range = pace.rest(atBoard: scene.isAtBoard), left = range.lowerBound + (range.upperBound - range.lowerBound) * now.length - now.passed
        guard left > 0.5 else { return play(in: scene) }
        let quiet = 8 + 17 * roll()
        rest!.passed += min(quiet, left)
        return quiet < left ? .rest(quiet, then: smallSound(in: scene, now.isRainy).rawValue) : .rest(left, then: nil)
    }

    /// It has been quiet for long enough: a piece comes next.
    public mutating func endRest() { rest?.passed = .infinity }

    /// A new part of the story begins, and its own theme comes next to introduce itself.
    public mutating func arrive() {
        endRest()
        isArriving = true
    }

    // MARK: Pieces

    private mutating func play(in scene: Scene, opens: Bool = false) -> Turn {
        let own = isArriving ? Music.recordings.first { $0.place == .chapter(scene.chapter) } : nil, pick = own ?? choose(in: scene, opens: opens)
        isArriving = false
        memory.add(pick.name, at: scene.time)
        if opens { memory.openers = (memory.openers + [pick.name]).suffix(6) }
        rest = (0, roll(), roll() < 0.35)
        return .play(pick.name, volume: scene.isNight ? 0.7 : 1)
    }

    private mutating func choose(in scene: Scene, opens: Bool) -> Recording {
        let heard = memory.plays.reversed().map(\.name), theme = heard.first.map { String($0.dropLast(2)) }
        let today = Set(memory.plays.filter { abs(scene.time.timeIntervalSince($0.at)) < 3 * 3600 }.map(\.name))
        let open = Music.recordings.filter { suits($0, scene) > 0 }, fresh = open.filter { !today.contains($0.name) }, others = open.filter { $0.theme != theme }
        let wear = others.map(memory.wear), least = wear.min() ?? 0
        var best = others[0], most = -1.0
        for (one, wear) in zip(others, wear) {
            let sinceTheme = Double(heard.firstIndex { $0.hasPrefix(one.theme) } ?? 6), left = fresh.filter { $0.theme == one.theme }.count
            var score = suits(one, scene) * pow(0.5, Double(wear - least)) * min(1, sinceTheme / 6) * (0.7 + 0.6 * roll())
            // The same recording comes back only when there's nothing else left, and then the oldest one first.
            score *= today.contains(one.name) ? 1e-6 * Double(heard.firstIndex(of: one.name)!) : Double(left)
            // If most of what's left is one theme, it has to start now, or it would have to follow itself later.
            if left * 2 > fresh.count { score *= 1000 }
            // She knows a session by how it begins, so no two in a row begin alike.
            if opens, memory.openers.contains(one.name) { score *= 1e-3 }
            if opens, memory.openers.last?.hasPrefix(one.theme) == true { score *= 0.01 }
            if score > most { (best, most) = (one, score) }
        }
        return best
    }

    private func suits(_ one: Recording, _ scene: Scene) -> Double {
        var score: Double
        switch one.place {
        // By day it only helps out in the first chapter, while there's little else.
        case .night: score = scene.isNight ? 4 : scene.isEvening ? 0.3 : scene.chapter == 0 ? 0.06 : 0
        case .evening: score = scene.isEvening ? 3 : scene.isNight ? 2 : 1
        case .house: score = scene.isAtBoard ? 1.5 : 3
        case .board: score = scene.isAtBoard ? 3 : 1.5
        case let .chapter(i): score = i > scene.chapter ? 0 : i == scene.chapter ? 3 : 1.5
        }
        // After dark the themes of the day come back only in their slow forms.
        if scene.isNight || scene.isEvening, one.place != .night, one.place != .evening { score *= one.isSlow ? 0.5 : 0.15 }
        // At the board a high tune would get in the way of her own notes.
        if scene.isAtBoard, !one.staysLow { score *= 0.2 }
        return score
    }

    // MARK: Rests

    private mutating func smallSound(in scene: Scene, _ isRainy: Bool) -> RoomSound {
        let isSpring = [0, 4].contains(scene.chapter), isLight = (7..<20).contains(scene.hour)
        var choices: [RoomSound] = [.clock, .floorboard]
        if !scene.isNight { choices.append(.kettle) }
        if scene.chapter > 0 { choices.append(.cat) }
        if isRainy, isSpring || scene.chapter == 2 { choices += [.rain, .rain] } else if isLight, isSpring || scene.chapter == 1 { choices += [.bird, .bird] }
        choices.removeAll { $0 == lastSound }
        let sound = choices[Int(roll() * Double(choices.count)) % choices.count]
        lastSound = sound
        return sound
    }
}

/// What a quiet house sounds like.
public enum RoomSound: String, CaseIterable, Sendable {
    case clock = "room clock", bird = "room bird", rain = "room rain", kettle = "room kettle", floorboard = "room floorboard", cat = "room cat"
}
