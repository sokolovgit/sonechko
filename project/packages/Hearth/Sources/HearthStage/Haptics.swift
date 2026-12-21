#if os(iOS)
import CoreHaptics

/// Plays the vibration for each cue. Bigger and rarer moments get longer, fuller patterns.
public final class Haptics {
    private var engine: CHHapticEngine?
    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    public var strength = 1.0

    public init() {}

    public func start() {
        guard supported, engine == nil, let engine = try? CHHapticEngine() else { return }
        engine.playsHapticsOnly = true
        engine.isAutoShutdownEnabled = false
        engine.stoppedHandler = { @Sendable [weak self] _ in Task { @MainActor in self?.engine = nil } }
        engine.resetHandler = { @Sendable [weak self] in Task { @MainActor in self?.engine = nil } }
        do {
            try engine.start()
            self.engine = engine
        } catch {}
    }

    public func stop() {
        engine?.stop()
        engine = nil
    }

    public func play(_ cue: Cue) {
        guard supported, strength > 0 else { return }
        start()
        let beats = Self.pattern(cue)
        guard !beats.isEmpty, let engine, let pattern = try? CHHapticPattern(events: beats.map { $0.event(strength) }, parameters: []),
              let player = try? engine.makePlayer(with: pattern) else { return }
        try? player.start(atTime: CHHapticTimeImmediate)
    }

    /// One tap, or a hum when it has a length.
    struct Beat {
        let at: Double, intensity: Double, sharpness: Double
        var length = 0.0
        func event(_ strength: Double) -> CHHapticEvent {
            let parameters: [CHHapticEventParameter] = [
                .init(parameterID: .hapticIntensity, value: Float(min(1, intensity * strength))),
                .init(parameterID: .hapticSharpness, value: Float(min(1, sharpness))),
            ]
            return length > 0
                ? CHHapticEvent(eventType: .hapticContinuous, parameters: parameters, relativeTime: at, duration: length)
                : CHHapticEvent(eventType: .hapticTransient, parameters: parameters, relativeTime: at)
        }
    }

    static func pattern(_ cue: Cue) -> [Beat] {
        func tap(_ t: Double, _ i: Double, _ s: Double) -> Beat { Beat(at: t, intensity: i, sharpness: s) }
        func hum(_ t: Double, _ length: Double, _ i: Double, _ s: Double) -> Beat { Beat(at: t, intensity: i, sharpness: s, length: length) }

        switch cue {
        case .pickUp: return [tap(0, 0.4, 0.6)]
        case .hover: return [tap(0, 0.3, 0.9)]
        case .drop, .store: return [tap(0, 0.45, 0.25)]
        case .swap: return [tap(0, 0.35, 0.4), tap(0.06, 0.35, 0.4)]
        case .refuse: return [tap(0, 0.5, 0.1), tap(0.08, 0.5, 0.1)]
        case .full, .cold: return [tap(0, 0.25, 0.3)]
        case .spawn: return [tap(0, 0.5, 0.75)]
        case let .merge(run, tier):
            let r = Double(min(run, 8) - 1)
            var out = [tap(0, 0.55 + r * 0.07 + Double(tier) * 0.01, 0.35 + r * 0.05)]
            if tier >= 5 { out.append(hum(0.01, 0.05 + Double(tier - 4) * 0.03, 0.4 + Double(tier - 4) * 0.06, 0.15)) }
            if run >= 3 { out.append(tap(0.07, 0.35 + r * 0.06, 0.7)) }
            if run >= 4 { out.append(hum(0.02, 0.1 + r * 0.03, 0.25 + r * 0.06, 0.2)) }
            if run >= 6 { out += [tap(0.14, 0.8, 0.8), tap(0.21, 0.6, 0.9)] }
            return out
        case .uncover: return [hum(0, 0.07, 0.3, 0.1)]
        case .unwrap: return [tap(0, 0.3, 0.9), tap(0.05, 0.4, 0.8), tap(0.11, 0.5, 0.5)]
        case .feed: return [tap(0, 0.45, 0.2), tap(0.07, 0.3, 0.2)]
        case .grow: return [hum(0, 0.28, 0.5, 0.2), tap(0.16, 0.7, 0.5), tap(0.28, 1, 0.5), tap(0.4, 0.6, 0.8)]
        case .ready: return [tap(0, 0.35, 0.6), tap(0.1, 0.5, 0.7)]
        case .snip: return [tap(0, 0.7, 1), tap(0.09, 0.5, 1)]
        case .bubble: return [hum(0, 0.12, 0.2, 0.6)]
        case .pop: return [tap(0, 0.65, 1)]
        case .undo: return [tap(0, 0.35, 0.5), tap(0.07, 0.45, 0.2)]
        case .star, .xp: return [tap(0, 0.3, 0.9), tap(0.06, 0.3, 1)]
        case .sell, .coin: return [tap(0, 0.35, 1), tap(0.05, 0.3, 1)]
        case .energy: return [tap(0, 0.4, 0.8)]
        case .warm: return [tap(0, 0.22, 0.5)]
        case .nap: return (0..<20).map { tap(Double($0) * 0.038, 0.2 + 0.12 * sin(Double($0) * 0.17), 0.05) }
        case .strike: return (0..<3).flatMap { i in [tap(Double(i) * 0.34, 0.8, 0.25), hum(Double(i) * 0.34 + 0.02, 0.22, 0.35, 0.1)] }
        case .train: return (0..<8).map { tap(Double($0) * 0.11, $0.isMultiple(of: 2) ? 0.5 : 0.3, 0.3) }
        case .learn: return [tap(0, 0.4, 0.5), tap(0.12, 0.55, 0.6), hum(0.2, 0.35, 0.35, 0.3)]
        case .supper: return [tap(0, 0.5, 0.7), tap(0.09, 0.4, 0.8), tap(0.2, 0.7, 0.4), hum(0.22, 0.3, 0.4, 0.2)]
        case .parcel, .gift: return [tap(0, 0.5, 0.4), tap(0.09, 0.65, 0.5), tap(0.18, 0.8, 0.6)]
        case .discover: return [tap(0, 0.35, 0.8), tap(0.1, 0.5, 0.9)]
        case .wish: return [tap(0, 0.6, 0.5), tap(0.1, 0.8, 0.6)]
        case .levelUp: return [tap(0, 0.5, 0.4), tap(0.11, 0.65, 0.5), tap(0.22, 0.8, 0.6), hum(0.24, 0.6, 0.55, 0.3), tap(0.36, 1, 0.6)]
        case .hammer: return [tap(0, 0.8, 0.35)]
        case .land: return [tap(0, 1, 0.1), hum(0.01, 0.22, 0.7, 0.05), tap(0.2, 0.35, 0.2)]
        case .restyle: return [tap(0, 0.45, 0.8)]
        case .brush: return [tap(0, 0.16, 0.2)]
        case .finished: return [tap(0, 0.6, 0.4), tap(0.13, 0.75, 0.5), tap(0.26, 0.9, 0.6), hum(0.3, 0.5, 0.6, 0.3), tap(0.42, 1, 0.7)]
        case .chapter:
            return (0..<9).map { tap(Double($0) * 0.12, 0.4 + Double($0) * 0.07, 0.3 + Double($0) * 0.05) } + [hum(1.05, 0.9, 0.7, 0.2), tap(1.08, 1, 0.6), tap(1.5, 0.7, 0.6)]
        case .heart: return [tap(0, 0.5, 0.15), tap(0.13, 0.35, 0.15)]
        case .hop: return [tap(0, 0.5, 0.1), tap(0.07, 0.3, 0.1)]
        case .purr:
            return (0..<75).map { i in
                let t = Double(i) * 0.038
                return tap(t, 0.24 + 0.16 * sin(t * 2 * .pi / 1.4), 0.05)
            }
        case .ladybug: return [tap(0, 0.4, 0.9), tap(0.09, 0.4, 0.9), tap(0.18, 0.55, 1)]
        case .freeTaps: return (0..<7).map { tap(Double($0) * 0.055, 0.35 + Double($0) * 0.1, 0.4 + Double($0) * 0.08) }
        case .freeTapsEnd: return [tap(0, 0.7, 0.3), tap(0.16, 0.45, 0.2)]
        case .earth: return [tap(0, 0.5, 0.1), hum(0.01, 0.1, 0.32, 0.05), tap(0.06, 0.26, 0.35), tap(0.11, 0.18, 0.5)]
        case .find: return [hum(0, 0.26, 0.4, 0.1), tap(0.26, 0.9, 0.35), tap(0.4, 0.45, 0.8), tap(0.52, 0.3, 0.9)]
        case .rub: return [tap(0, 0.2, 0.4)]
        case .tap, .close: return [tap(0, 0.3, 0.5)]
        case .open: return [tap(0, 0.4, 0.4)]
        case .page: return [tap(0, 0.2, 0.8)]
        case .step: return []
        case .door: return [tap(0, 0.7, 0.6), tap(0.07, 0.5, 0.2), hum(0.34, 0.7, 0.25, 0.1)]
        }
    }
}
#endif
