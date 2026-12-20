/// Moments worth feeling and hearing. Game code names the moment; Haptics and SoundBox decide what it's like.
/// Each cue is fired by exactly one place: whatever drives its animation.
public enum Cue: Hashable, Sendable {
    // Board
    case pickUp, hover, drop, swap, refuse, spawn, uncover, unwrap
    case merge(run: Int, tier: Int)
    case feed, grow, drain, ready, snip, bubble, pop, star, store, sell, parcel, undo
    case ladybug, luckyStart, luckyTick(secondsLeft: Int), luckyEnd
    // Rewards
    case coin, gem, energy, xp, gift, wish, levelUp, discover
    // Home
    case hammer, land, restyle, finished, chapter, heart, hop, purr, page, step
    // Screens
    case tap, open, close

    /// Name of the sound to play.
    public var sound: String {
        switch self {
        case .pickUp: "pickUp"
        case .hover: "hover"
        case .drop, .swap, .store: "drop"
        case .refuse: "refuse"
        case .spawn: "spawn"
        case .uncover: "uncover"
        case .unwrap, .page: "paper"
        case .merge: "merge 12" // SoundBox finds the note that fits the music.
        case .feed: "feed"
        case .grow: "grow"
        case .drain: "drain"
        case .ready: "ready"
        case .snip: "snip"
        case .bubble: "bubble"
        case .pop: "pop"
        case .undo: "undo"
        case .star, .xp: "star"
        case .sell, .coin: "coin"
        case .parcel, .gift: "gift"
        case .ladybug: "ladybug"
        case .luckyStart: "lucky"
        case let .luckyTick(left): left <= 5 ? "tickUrgent" : "tick"
        case .luckyEnd: "luckyEnd"
        case .gem: "gem"
        case .energy: "energy"
        case .wish: "wish"
        case .levelUp: "levelUp"
        case .discover: "discover"
        case .hammer: "hammer"
        case .land: "land"
        case .restyle: "restyle"
        case .finished: "finished"
        case .chapter: "chapter"
        case .heart: "heart"
        case .hop: "hop"
        case .purr: "purr"
        case .step: "step"
        case .tap: "tap"
        case .open: "open"
        case .close: "close"
        }
    }
}
