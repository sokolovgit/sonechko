import HearthCore
import HearthDiary
import QuartzCore
import UIKit

/// Keeps the play diary: what was done and when. Names and other typed text are never written down, except in remarks.
/// The whole idea is in docs/design/play-diary.md.
final class Diary {
    static let folder = URL.applicationSupportDirectory.appending(path: "Sonechko/Diary")

    private enum Job: Sendable { case open(Opening), write(Entry), picture(Data, String), flush, close }
    private let jobs: AsyncStream<Job>.Continuation
    private var isOpen = false
    private var left: Date?
    private var moves = 0
    private let pulse = Pulse()
    /// Which screen a stutter happened on.
    var place: () -> String = { "" }

    var isOn = false { didSet { if !isOn, oldValue { stop() } } }

    init() {
        let (stream, continuation) = AsyncStream.makeStream(of: Job.self)
        jobs = continuation
        let writer = DiaryWriter(folder: Self.folder)
        Task.detached(priority: .utility) {
            for await job in stream {
                switch job {
                case let .open(opening): await writer.open(opening)
                case let .write(entry): await writer.write(entry)
                case let .picture(data, name): await writer.keep(data, named: name)
                case .flush: await writer.flush()
                case .close: await writer.close()
                }
            }
        }
        pulse.late = { [weak self] seconds in
            guard let self else { return }
            event("stutter", "\(Int(seconds * 1000)) \(place())")
        }
    }

    /// Starts a session from the game as it is now. After a short absence the last one goes on. Says whether a new one began.
    @discardableResult
    func begin(_ state: GameState, at now: Date, anew: Bool = true) -> Bool {
        guard isOn else { return false }
        defer { left = nil }
        pulse.start()
        if !anew, isOpen, let left, now.timeIntervalSince(left) < 60 {
            event("back", at: now)
            return false
        }
        if isOpen, left == nil { event(Session.goodbye, "another game", at: now) }
        jobs.yield(.open(Opening(game: Self.version, phone: Self.phone, time: now, state: state)))
        isOpen = true
        return true
    }

    /// Now and then it adds a fingerprint of the board the move left, so a replay can tell when it's no longer on the same one.
    func move(_ action: HearthCore.Action, at now: Date, leaving state: GameState) {
        guard isOpen else { return }
        write(Entry(now, .move(action)))
        moves += 1
        if moves.isMultiple(of: Fingerprint.every) { event(Fingerprint.event, Fingerprint.of(state), at: now) }
    }
    func event(_ name: String, _ detail: String? = nil, at now: Date = Date()) { write(Entry(now, .event(name, detail))) }

    func remark(_ text: String, picture: UIImage?, at now: Date) {
        let name = "note-\(Int(now.timeIntervalSince1970)).jpg", data = picture?.jpegData(compressionQuality: 0.6)
        if let data { jobs.yield(.picture(data, name)) }
        write(Entry(now, .note(text, picture: data == nil ? nil : name)))
    }

    func pause(at now: Date) {
        pulse.stop()
        guard isOpen else { return }
        event(Session.goodbye, at: now)
        left = now
        flush()
    }

    func flush() { jobs.yield(.flush) }

    private func stop() {
        pulse.stop()
        event(Session.goodbye, "switched off")
        jobs.yield(.close)
        isOpen = false
    }

    private func write(_ entry: Entry) { if isOpen { jobs.yield(.write(entry)) } }

    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"

    private static var phone: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }

    /// All sessions and pictures in one file that can be shared.
    static func archive() throws -> URL {
        let out = URL.temporaryDirectory.appending(path: "Sonechko diary.zip")
        var trouble: NSError?, copying: (any Error)?
        NSFileCoordinator().coordinate(readingItemAt: folder, options: .forUploading, error: &trouble) { zip in
            do {
                try? FileManager.default.removeItem(at: out)
                try FileManager.default.copyItem(at: zip, to: out)
            } catch { copying = error }
        }
        if let problem = trouble ?? copying { throw problem }
        return out
    }
}

/// Notices when the screen freezes for longer than anyone would call smooth.
private final class Pulse: NSObject {
    var late: (TimeInterval) -> Void = { _ in }
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var quietUntil: CFTimeInterval = 0

    func start() {
        guard link == nil else { return }
        last = 0
        link = CADisplayLink(target: self, selector: #selector(beat))
        link?.add(to: .main, forMode: .common)
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func beat(_ link: CADisplayLink) {
        defer { last = link.timestamp }
        guard last > 0, link.timestamp - last > 0.1, link.timestamp > quietUntil else { return }
        quietUntil = link.timestamp + 3
        late(link.timestamp - last)
    }
}
