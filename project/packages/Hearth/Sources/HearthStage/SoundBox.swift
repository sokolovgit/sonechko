#if os(iOS)
import AVFoundation

/// Plays short sounds from memory and music from files, mixed politely with whatever else is playing.
public final class SoundBox {
    private let engine = AVAudioEngine()
    private let format: AVAudioFormat
    private var voices: [AVAudioPlayerNode] = []
    private var nextVoice = 0
    private var buffers: [String: [AVAudioPCMBuffer]] = [:]
    private let music = AVAudioPlayerNode()
    private var playlist: [URL] = []
    private var track: URL?
    private var ticket = 0
    private var wanted = false

    public var effectVolume = 0.8
    public var musicVolume = 0.5 { didSet { music.volume = Float(musicVolume) } }
    public var isSilent = false

    public init(sampleRate: Double = 44100) {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.attach(music)
        for _ in 0..<14 {
            let voice = AVAudioPlayerNode()
            engine.attach(voice)
            engine.connect(voice, to: engine.mainMixerNode, format: format)
            voices.append(voice)
        }
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if self?.wanted == true { self?.start() } }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let ended = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.ended.rawValue
            MainActor.assumeIsolated { if ended, self?.wanted == true { self?.start() } }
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
        if !engine.isRunning {
            engine.prepare()
            guard (try? engine.start()) != nil else { return }
        }
        voices.forEach { $0.play() }
        if track == nil, !playlist.isEmpty { playNext() } else if track != nil { music.play() }
    }

    public func stop() {
        wanted = false
        engine.pause()
    }

    public func play(_ cue: Cue) { play(cue.sound) }

    public func play(_ name: String, volume: Double = 1) {
        guard effectVolume > 0, !isSilent, let buffer = buffers[name]?.randomElement() else { return }
        if !engine.isRunning { start() }
        guard engine.isRunning else { return }
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.volume = Float(effectVolume * volume)
        voice.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !voice.isPlaying { voice.play() }
    }

    // MARK: Music

    /// Plays these files one after another, forever. Nothing changes if they're already playing.
    public func playMusic(_ files: [URL]) {
        guard files != playlist else { return }
        playlist = files
        track = nil
        ticket += 1
        music.stop()
        if engine.isRunning { playNext() }
    }

    private func playNext() {
        guard !playlist.isEmpty, !isSilent else { return }
        let next = track.flatMap { playlist.firstIndex(of: $0) }.map { playlist[($0 + 1) % playlist.count] } ?? playlist[0]
        guard let file = try? AVAudioFile(forReading: next) else { return }
        track = next
        ticket += 1
        let mine = ticket
        engine.connect(music, to: engine.mainMixerNode, format: file.processingFormat)
        music.volume = Float(musicVolume)
        music.scheduleFile(file, at: nil, completionCallbackType: .dataPlayedBack) { @Sendable [weak self] _ in
            Task { @MainActor in
                // A little quiet between pieces, so the music never wears thin.
                try? await Task.sleep(for: .seconds(18))
                if let self, self.ticket == mine { self.playNext() }
            }
        }
        music.play()
    }
}
#endif
