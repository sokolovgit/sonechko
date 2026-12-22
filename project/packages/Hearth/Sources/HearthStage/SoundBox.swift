#if os(iOS)
import AVFoundation
import HearthSound

/// Plays short sounds from memory and music from files, mixed politely with whatever else is playing.
/// What the music does next is somebody else's decision. Merges and wishes play along with it.
public final class SoundBox {
    /// A recording that's playing, or the last one that did.
    private struct Piece {
        let name: String, file: AVAudioFile, sheet: LeadSheet, volume: Double
        /// Seconds that had been heard when it last stopped, and when it started again. Nil while it's silent.
        var heard = 0.0, since: ContinuousClock.Instant?
        var isOver = false
        var time: Double { heard + (since.map { $0.duration(to: .now) / .seconds(1) } ?? 0) }
    }

    private let engine = AVAudioEngine()
    private let format: AVAudioFormat
    private var voices: [AVAudioPlayerNode] = []
    private var nextVoice = 0
    private var buffers: [String: [AVAudioPCMBuffer]] = [:]
    private let music = AVAudioPlayerNode()
    private var piece: Piece?
    private var duet = Duet(seed: .random(in: 1...UInt64.max))
    /// Runs while a piece or a rest is going on.
    private var waiting: Task<Void, Never>?
    private var gliding: Task<Void, Never>?
    private var wanted = false
    private var leftAt: Date?
    /// She's listening to something of her own. Our music waits then, the sounds of the game don't.
    private var hasCompany = false

    /// Asked whenever a piece or a stretch of quiet is over.
    public var programme: (() -> Turn)?
    public var effectVolume = 0.8
    public var musicVolume = 0.5 {
        didSet {
            guard musicVolume != oldValue else { return }
            glide(over: 0.05)
            if musicVolume == 0 { hold() } else if oldValue == 0, wanted { goOn() }
        }
    }
    /// The music steps back while somebody talks or reads.
    public var isHushed = false { didSet { if isHushed != oldValue { glide(over: 0.4) } } }
    public var isSilent = false

    public init(sampleRate: Double = 44100) {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.attach(music)
        engine.connect(music, to: engine.mainMixerNode, format: AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2))
        for _ in 0..<14 {
            let voice = AVAudioPlayerNode()
            engine.attach(voice)
            engine.connect(voice, to: engine.mainMixerNode, format: format)
            voices.append(voice)
        }
        // Headphones that come or go stop the engine, and so does a phone call. The music goes on from where it was.
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.startAgain() }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let ended = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.ended.rawValue
            MainActor.assumeIsolated { if ended { self?.startAgain() } else { self?.hold() } }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.silenceSecondaryAudioHintNotification, object: nil, queue: .main) { [weak self] note in
            let begins = (note.userInfo?[AVAudioSessionSilenceSecondaryAudioHintTypeKey] as? UInt) == AVAudioSession.SilenceSecondaryAudioHintType.begin.rawValue
            MainActor.assumeIsolated {
                self?.hasCompany = begins
                if begins { self?.hold() } else { self?.goOn() }
            }
        }
    }

    /// Adds one take of a sound. With several takes, a random one plays each time.
    public func load(_ name: String, _ samples: [Float]) {
        guard !samples.isEmpty, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)) else { return }
        buffer.frameLength = buffer.frameCapacity
        samples.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
        buffers[name, default: []].append(buffer)
    }

    public func start() {
        guard !isSilent else { return }
        wanted = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: .mixWithOthers)
        try? session.setPreferredIOBufferDuration(0.005)
        try? session.setActive(true)
        hasCompany = session.secondaryAudioShouldBeSilencedHint
        if !engine.isRunning {
            hold()
            engine.prepare()
            guard (try? engine.start()) != nil else { return }
        }
        voices.forEach { $0.play() }
        // After a long time away, half a piece would make no sense.
        if let leftAt, leftAt.timeIntervalSinceNow < -900 { piece?.isOver = true }
        leftAt = nil
        goOn()
    }

    public func stop() {
        wanted = false
        leftAt = Date()
        hold()
        engine.pause()
    }

    private func startAgain() {
        hold()
        if wanted { start() }
    }

    // MARK: Short sounds

    public func play(_ cue: Cue) {
        switch cue {
        case let .merge(run, _): play(Duet.sound(duet.note(run: run, over: tones, tune: piece?.sheet.tune ?? []), sparkle: Duet.sparkle(run)))
        case .wish: if let hook = piece.flatMap({ phrase($0.sheet.hook) }) { play(hook, effectVolume) } else { play(cue.sound) }
        default: play(cue.sound)
        }
    }

    public func play(_ name: String, volume: Double = 1) {
        if let buffer = buffers[name]?.randomElement() { play(buffer, effectVolume * volume) }
    }

    private func play(_ buffer: AVAudioPCMBuffer, _ volume: Double, pan: Float = 0) {
        guard volume > 0, !isSilent else { return }
        // A coin may land after the app has gone. It mustn't bring everything back.
        if !engine.isRunning, wanted { start() }
        guard engine.isRunning else { return }
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.volume = Float(volume)
        voice.pan = pan
        voice.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !voice.isPlaying { voice.play() }
    }

    /// The chord that sounds right now. Nothing while the music rests.
    private var tones: [Int] { piece.map { $0.since == nil ? [] : $0.sheet.tones(at: $0.time) } ?? [] }

    /// Several notes as one sound, bent where they'd clash with the chord. The last one sparkles.
    private func phrase(_ notes: [LeadSheet.Note]) -> AVAudioPCMBuffer? {
        let tones = tones, parts = notes.compactMap { note in
            buffers[Duet.sound(Duet.clashes(note.pitch, with: tones) ? note.pitch - 1 : note.pitch, sparkle: note == notes.last ? 1 : 0)]?.first.map { (start: Int(note.at * format.sampleRate), buffer: $0) }
        }
        guard let length = parts.map({ $0.start + Int($0.buffer.frameLength) }).max(), let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(length)) else { return nil }
        out.frameLength = out.frameCapacity
        let x = out.floatChannelData![0]
        x.update(repeating: 0, count: length)
        for part in parts { for i in 0..<Int(part.buffer.frameLength) { x[part.start + i] += part.buffer.floatChannelData![0][i] * 0.95 } }
        for i in 0..<length { x[i] = Float(Synth.soft(Double(x[i]))) }
        return out
    }

    // MARK: Music

    /// What's playing, for whoever is curious.
    public var nowPlaying: String { piece.flatMap { $0.since == nil ? nil : "\($0.name), \(Int($0.time)) s" } ?? (waiting == nil ? "nothing" : "resting") }

    /// Whether a piece has begun and isn't over, even if it can't be heard right now.
    public var isPlaying: Bool { piece?.isOver == false }

    /// On to the next turn right away.
    public func skip() {
        hold()
        piece?.isOver = true
        goOn()
    }

    /// Lets go of whatever was going on, and asks for the next turn after some seconds of quiet.
    public func makeWay(for seconds: Double) {
        let fading = piece?.since == nil ? 0 : 1.5
        piece?.isOver = true
        guard waiting != nil else { return }
        waiting?.cancel()
        glide(over: fading)
        wait(fading) { [self] in
            hold()
            wait(seconds, then: advance)
        }
    }

    /// Continues whatever was going on. Does nothing while something is.
    private func goOn() {
        guard musicVolume > 0, engine.isRunning, waiting == nil, !hasCompany else { return }
        if let piece, !piece.isOver { resume() } else { advance() }
    }

    /// Stops the music and remembers where it was.
    private func hold() {
        waiting?.cancel()
        waiting = nil
        if let time = piece?.time {
            piece?.heard = time
            piece?.since = nil
        }
        music.stop()
    }

    /// The engine doesn't always say when a file has ended, but a clock does.
    private func wait(_ seconds: Double, then next: @escaping () -> Void) {
        waiting = Task {
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            waiting = nil
            next()
        }
    }

    private func advance() {
        guard !hasCompany, let turn = programme?() else { return }
        switch turn {
        case let .play(name, volume):
            guard let url = Bundle.main.url(forResource: name, withExtension: "m4a"), let file = try? AVAudioFile(forReading: url),
                  let data = try? Data(contentsOf: url.deletingPathExtension().appendingPathExtension("json")), let sheet = try? JSONDecoder().decode(LeadSheet.self, from: data)
            else { return wait(60, then: advance) }
            piece = Piece(name: name, file: file, sheet: sheet, volume: volume)
            resume()
        case let .rest(seconds, sound):
            wait(seconds) { [self] in
                if let sound, let buffer = buffers[sound]?.randomElement() { play(buffer, musicVolume * .random(in: 0.7...1.1), pan: .random(in: -0.7...0.7)) }
                advance()
            }
        }
    }

    /// Plays the piece from where it was. If the engine has just stopped, `start` will come back here.
    private func resume() {
        guard let piece, engine.isRunning else { return }
        let rate = piece.file.processingFormat.sampleRate, from = min(piece.file.length - 1, AVAudioFramePosition(piece.heard * rate)), left = piece.file.length - from
        music.scheduleSegment(piece.file, startingFrame: from, frameCount: AVAudioFrameCount(left), at: nil)
        // A new piece fades in by itself, one that was cut off needs help.
        gliding?.cancel()
        music.volume = from > 0 ? 0 : loudness
        if from > 0 { glide(over: 1.5) }
        music.play()
        self.piece?.since = .now
        wait(Double(left) / rate) { [self] in
            hold()
            self.piece?.isOver = true
            advance()
        }
    }

    private var loudness: Float { piece?.isOver == true ? 0 : Float(musicVolume * (piece?.volume ?? 1) * (isHushed ? 0.5 : 1)) }

    private func glide(over seconds: Double) {
        gliding?.cancel()
        let from = music.volume, to = loudness
        gliding = Task { [weak self] in
            for step in 1...20 {
                try? await Task.sleep(for: .seconds(seconds / 20))
                guard !Task.isCancelled else { return }
                self?.music.volume = from + (to - from) * Float(step) / 20
            }
        }
    }
}
#endif
