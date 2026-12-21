/// Moments worth feeling and hearing. Game code names the moment; Haptics and SoundBox decide what it's like.
/// Each cue is fired by exactly one place: whatever drives its animation.
public enum Cue: Hashable, Sendable {
    // Board
    case pickUp, hover, drop, swap, refuse, full, cold, spawn, uncover, unwrap
    case merge(run: Int, tier: Int)
    case feed, grow, ready, snip, bubble, pop, star, store, sell, parcel, undo, warm
    case nap, strike, train, learn
    case ladybug, freeTaps, freeTapsEnd
    // At a dig
    case earth, find, rub
    // Rewards
    case coin, energy, xp, gift, wish, supper, levelUp, discover
    // Home
    case hammer, land, restyle, brush, finished, chapter, heart, hop, purr, page, step, door
    // Screens
    case tap, open, close

    /// Name of the sound to play.
    public var sound: String {
        switch self {
        case .pickUp: "pickUp"
        case .hover: "hover"
        case .drop, .swap, .store: "drop"
        case .refuse: "refuse"
        case .full, .cold: "full"
        case .spawn: "spawn"
        case .uncover: "uncover"
        case .unwrap, .page: "paper"
        case .merge: "merge 12" // SoundBox finds the note that fits the music.
        case .feed: "feed"
        case .grow: "grow"
        case .ready: "ready"
        case .snip: "snip"
        case .bubble: "bubble"
        case .pop: "pop"
        case .undo: "undo"
        case .star, .xp: "star"
        case .sell, .coin: "coin"
        case .parcel, .gift: "gift"
        case .warm: "warm"
        case .nap: "purr"
        case .strike: "strike"
        case .train: "train"
        case .learn: "learn"
        case .ladybug: "ladybug"
        case .freeTaps: "lucky"
        case .freeTapsEnd: "luckyEnd"
        case .earth: "earth"
        case .find: "find"
        case .rub: "rub"
        case .supper: "supper"
        case .energy: "energy"
        case .wish: "wish"
        case .levelUp: "levelUp"
        case .discover: "discover"
        case .hammer: "hammer"
        case .land: "land"
        case .restyle: "restyle"
        case .brush: "brush"
        case .finished: "finished"
        case .chapter: "chapter"
        case .heart: "heart"
        case .hop: "hop"
        case .purr: "purr"
        case .step: "step"
        case .door: "door"
        case .tap: "tap"
        case .open: "open"
        case .close: "close"
        }
    }
}
