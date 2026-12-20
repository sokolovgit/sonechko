import AVFoundation
import CoreHaptics

/// Game code fires meanings; this decides what they sound and feel like.
/// Each event is fired by exactly one place: the layer that drives its animation.
enum FeedbackEvent {
    case pickUp, hoverMatch, drop, swap, refuse
    case spawn
    case merge(run: Int, tier: Int)
    case uncover
    case wishDone
    case furnitureLands, restyle, furnitureFinished, catHops, catPurrs
    case ladybugLands, luckyStart, luckyTick(secondsLeft: Int), luckyEnd
}

final class Feedback {
    private let tuning: Tuning
    private let haptics = Haptics()
    private let synth = Synth()

    init(tuning: Tuning) { self.tuning = tuning }

    func start() {
        haptics.start()
        synth.start()
    }

    func stop() {
        haptics.stop()
        synth.stop()
    }

    func fire(_ event: FeedbackEvent) {
        let v = tuning.v
        var event = event
        if case let .merge(_, tier) = event, !v.escalation { event = .merge(run: 1, tier: tier) }
        synth.play(event, volume: v.volume)
        haptics.play(event, strength: v.haptics, delay: v.hapticDelayMs / 1000)
    }
}

// MARK: - Haptics

private final class Haptics {
    private var engine: CHHapticEngine?
    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    func start() {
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

    func stop() {
        engine?.stop()
        engine = nil
    }

    func play(_ event: FeedbackEvent, strength: Double, delay: Double) {
        guard supported, strength > 0 else { return }
        start()
        guard let engine, let pattern = try? CHHapticPattern(events: events(event, strength), parameters: []),
              let player = try? engine.makePlayer(with: pattern) else { return }
        try? player.start(atTime: delay > 0 ? engine.currentTime + delay : CHHapticTimeImmediate)
    }

    private func events(_ event: FeedbackEvent, _ strength: Double) -> [CHHapticEvent] {
        func params(_ intensity: Double, _ sharpness: Double) -> [CHHapticEventParameter] {
            [.init(parameterID: .hapticIntensity, value: Float(min(1, intensity * strength))),
             .init(parameterID: .hapticSharpness, value: Float(min(1, sharpness)))]
        }
        func tap(_ t: Double, _ intensity: Double, _ sharpness: Double) -> CHHapticEvent {
            CHHapticEvent(eventType: .hapticTransient, parameters: params(intensity, sharpness), relativeTime: t)
        }
        func hum(_ t: Double, _ length: Double, _ intensity: Double, _ sharpness: Double) -> CHHapticEvent {
            CHHapticEvent(eventType: .hapticContinuous, parameters: params(intensity, sharpness), relativeTime: t, duration: length)
        }

        switch event {
        case .pickUp: return [tap(0, 0.4, 0.6)]
        case .hoverMatch: return [tap(0, 0.3, 0.9)]
        case .drop: return [tap(0, 0.45, 0.25)]
        case .swap: return [tap(0, 0.35, 0.4), tap(0.06, 0.35, 0.4)]
        case .refuse: return [tap(0, 0.5, 0.1), tap(0.08, 0.5, 0.1)]
        case .spawn: return [tap(0, 0.5, 0.75)]
        case let .merge(run, tier):
            let r = Double(min(run, 8) - 1)
            var out = [tap(0, 0.55 + r * 0.07 + Double(tier) * 0.01, 0.35 + r * 0.05)]
            if run >= 3 { out.append(tap(0.07, 0.35 + r * 0.06, 0.7)) }
            if run >= 4 { out.append(hum(0.02, 0.1 + r * 0.03, 0.25 + r * 0.06, 0.2)) }
            if run >= 6 { out += [tap(0.14, 0.8, 0.8), tap(0.21, 0.6, 0.9)] }
            return out
        case .uncover: return [hum(0, 0.07, 0.3, 0.1)]
        case .wishDone: return [tap(0, 0.6, 0.5), tap(0.1, 0.8, 0.6)]
        case .furnitureLands: return [tap(0, 1, 0.1), hum(0.01, 0.22, 0.7, 0.05), tap(0.2, 0.35, 0.2)]
        case .restyle: return [tap(0, 0.45, 0.8)]
        case .furnitureFinished:
            return [tap(0, 0.6, 0.4), tap(0.13, 0.75, 0.5), tap(0.26, 0.9, 0.6), hum(0.3, 0.5, 0.6, 0.3), tap(0.42, 1, 0.7)]
        case .catHops: return [tap(0, 0.5, 0.1), tap(0.07, 0.3, 0.1)]
        case .catPurrs:
            return (0..<75).map { i in
                let t = Double(i) * 0.038
                return tap(t, 0.24 + 0.16 * sin(t * 2 * .pi / 1.4), 0.05)
            }
        case .ladybugLands: return [tap(0, 0.4, 0.9), tap(0.09, 0.4, 0.9), tap(0.18, 0.55, 1)]
        case .luckyStart: return (0..<7).map { tap(Double($0) * 0.055, 0.35 + Double($0) * 0.1, 0.4 + Double($0) * 0.08) }
        case let .luckyTick(left):
            let urgent = left <= 5
            return [tap(0, urgent ? 0.7 : 0.4, 0.3), tap(0.13, urgent ? 0.5 : 0.25, 0.3)]
        case .luckyEnd: return [tap(0, 0.7, 0.3), tap(0.16, 0.45, 0.2)]
        }
    }
}

// MARK: - Sound, all synthesised

private final class Synth {
    private let rate = 44100.0
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var next = 0
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private lazy var format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
    private let scale = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28]

    func start() {
        if players.isEmpty {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
            for _ in 0..<12 {
                let player = AVAudioPlayerNode()
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: format)
                players.append(player)
            }
            prerender()
        }
        try? AVAudioSession.sharedInstance().setPreferredIOBufferDuration(0.005)
        try? AVAudioSession.sharedInstance().setActive(true)
        guard !engine.isRunning, (try? engine.start()) != nil else { return }
        players.forEach { $0.play() }
    }

    func stop() { engine.pause() }

    func play(_ event: FeedbackEvent, volume: Double) {
        guard volume > 0 else { return }
        if !engine.isRunning { start() }
        guard engine.isRunning, let buffer = buffers[name(event)] else { return }
        let player = players[next]
        next = (next + 1) % players.count
        player.volume = Float(volume)
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
    }

    private func name(_ event: FeedbackEvent) -> String {
        switch event {
        case .pickUp: "pickUp"
        case .hoverMatch: "hover"
        case .drop, .swap: "drop"
        case .refuse: "refuse"
        case .spawn: "spawn\(Int.random(in: 0..<3))"
        case let .merge(run, _): "merge\(min(run, scale.count))"
        case .uncover: "uncover"
        case .wishDone: "wish"
        case .furnitureLands: "land"
        case .restyle: "restyle"
        case .furnitureFinished: "finished"
        case .catHops: "hop"
        case .catPurrs: "purr"
        case .ladybugLands: "ladybug"
        case .luckyStart: "lucky"
        case let .luckyTick(left): left <= 5 ? "tickUrgent" : "tick"
        case .luckyEnd: "luckyEnd"
        }
    }

    private func hz(_ semitones: Int) -> Double { 523.25 * pow(2, Double(semitones) / 12) }

    private func kalimba(_ t: Double, _ f: Double, decay: Double = 5.5) -> Double {
        guard t >= 0 else { return 0 }
        let attack = min(1, t / 0.002)
        return attack * (sin(2 * .pi * f * t) * exp(-decay * t)
            + 0.32 * sin(2 * .pi * f * 2.76 * t) * exp(-16 * t)
            + 0.12 * sin(2 * .pi * f * 5.4 * t) * exp(-38 * t))
    }

    private func render(_ name: String, _ seconds: Double, _ f: (Double) -> Double) {
        let count = AVAudioFrameCount(seconds * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count), let out = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = count
        for i in 0..<Int(count) {
            let t = Double(i) / rate
            out[i] = Float(max(-1, min(1, f(t) * min(1, (seconds - t) / 0.01))))
        }
        buffers[name] = buffer
    }

    private func arpeggio(_ name: String, _ notes: [Int], gap: Double, tail: Double, gain: Double, decay: Double = 4) {
        render(name, Double(notes.count) * gap + tail) { t in
            var sum = 0.0
            for (i, note) in notes.enumerated() {
                sum += self.kalimba(t - Double(i) * gap, self.hz(note), decay: decay)
            }
            return sum * gain
        }
    }

    private func prerender() {
        for run in 1...scale.count {
            let f = hz(scale[run - 1])
            render("merge\(run)", 0.75) { t in
                var x = self.kalimba(t, f) * 0.5
                if run >= 3 { x += self.kalimba(t - 0.07, f * 2, decay: 8) * 0.14 }
                if run >= 5 { x += self.kalimba(t, f * 1.5, decay: 5) * 0.2 }
                if run >= 6 { x += self.kalimba(t - 0.14, f * 3, decay: 9) * 0.12 }
                return x * (1 + Double(min(run, 8)) * 0.03)
            }
        }
        for (i, base) in [330.0, 370, 415].enumerated() {
            render("spawn\(i)", 0.1) { t in
                sin(2 * .pi * (base * t + 2400 * t * t)) * exp(-38 * t) * 0.45
            }
        }
        render("pickUp", 0.03) { sin(2 * .pi * 1500 * $0) * exp(-190 * $0) * 0.16 }
        render("hover", 0.07) { sin(2 * .pi * 1250 * $0) * exp(-70 * $0) * 0.13 }
        render("drop", 0.12) { sin(2 * .pi * (210 * $0 - 350 * $0 * $0)) * exp(-34 * $0) * 0.5 }
        render("refuse", 0.24) { t in
            let first: Double = sin(2 * .pi * 196 * t) * exp(-26 * t)
            let second: Double = t > 0.09 ? sin(2 * .pi * 175 * t) * exp(-26 * (t - 0.09)) : 0
            return (first + second) * 0.4
        }
        var smooth = 0.0
        render("uncover", 0.2) { t in
            smooth += 0.16 * (Double.random(in: -1...1) - smooth)
            return smooth * sin(.pi * min(1, t / 0.2)) * 0.75
        }
        render("land", 0.4) { t in
            let body: Double = sin(2 * .pi * (150 * t - 130 * t * t)) * exp(-11 * t)
            let knock: Double = Double.random(in: -1...1) * exp(-65 * t)
            return body * 0.85 + knock * 0.22
        }
        render("hop", 0.14) { sin(2 * .pi * (260 * $0 + 700 * $0 * $0)) * exp(-26 * $0) * 0.28 }
        var rumble = 0.0
        render("purr", 2.8) { t in
            rumble += 0.07 * (Double.random(in: -1...1) - rumble)
            let pulse = 0.5 + 0.5 * sin(2 * .pi * 26 * t)
            let breath = 0.6 + 0.4 * sin(2 * .pi * t / 1.4)
            return rumble * pulse * breath * min(1, t / 0.2) * min(1, (2.8 - t) / 0.5) * 1.6
        }
        render("restyle", 0.25) { self.kalimba($0, self.hz(7), decay: 14) * 0.28 }
        render("tick", 0.06) { sin(2 * .pi * 980 * $0) * exp(-80 * $0) * 0.2 }
        render("tickUrgent", 0.08) { sin(2 * .pi * 1310 * $0) * exp(-60 * $0) * 0.34 }
        arpeggio("wish", [4, 7, 12], gap: 0.085, tail: 0.7, gain: 0.34)
        arpeggio("ladybug", [19, 24, 28], gap: 0.09, tail: 0.5, gain: 0.2, decay: 7)
        arpeggio("lucky", [0, 4, 7, 12, 16, 19, 24], gap: 0.055, tail: 0.9, gain: 0.28)
        arpeggio("luckyEnd", [12, 7], gap: 0.16, tail: 0.6, gain: 0.3)
        arpeggio("finished", [0, 4, 7, 12, 7, 12, 16, 19], gap: 0.13, tail: 1.5, gain: 0.3, decay: 2.8)
    }
}
