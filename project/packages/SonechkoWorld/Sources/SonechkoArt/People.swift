import CoreGraphics
import Foundation
import HearthInk

/// How a family member looks. Every field is chosen by the player.
public struct PersonLook: Hashable, Codable, Sendable {
    public enum Build: String, Codable, Sendable { case adult, elder, child, baby }
    /// How broad somebody is.
    public enum Body: Int, Codable, Sendable, CaseIterable { case usual, slim, round, strong }
    /// Little things that make a face.
    public enum Extra: String, Codable, Sendable, CaseIterable { case freckles, spot, rosy, lashes, beard, moustache, earrings }
    public var build: Build
    public var skin: Int
    public var hair: Int
    public var hairColor: Int
    public var outfit: Int
    public var color: Int
    public var glasses: Bool
    public var body = Body.usual
    public var extras: Set<Extra> = []

    public init(build: Build = .adult, skin: Int = 1, hair: Int = 0, hairColor: Int = 1, outfit: Int = 0, color: Int = 0, glasses: Bool = false) {
        self.build = build
        self.skin = skin
        self.hair = hair
        self.hairColor = hairColor
        self.outfit = outfit
        self.color = color
        self.glasses = glasses
    }

    public static let skins: [Tone] = [0xFCE3CF, 0xF7D2B2, 0xE9B88F, 0xD09A70, 0xAE7957, 0x8B6049, 0xBF8963, 0x9D6D50]
    public static let hairs: [Tone] = [0x4B3B3B, 0x7A523F, 0xA96C45, 0xD58A4E, 0xEBC77F, 0xBDB7B5, 0xF3EEE6, 0xE3A0A8, 0x7FA9AE, 0x8E4638, 0xB5946F, 0xC2B7CB]
    public static let cloths: [Tone] = [0xDC8466, 0x7DB0AB, 0xEDBE66, 0xB0C397, 0xC0AACB, 0xE8A49C, 0x7F95AE, 0xFAF0DC]
    static let trousers: [Tone] = [0x7F95AE, 0xA67A55, 0xB9A18A, 0x8A7F88]
    public static let hairNames = ["Tousled", "Bob", "Long", "Bun", "Curls", "Ponytail", "Side part", "Braids", "Cropped", "Waves", "Fringe", "Two buns", "Long braid", "Puff", "Pixie", "Locs", "Quiff", "Crown braid"]
    public static let outfitNames = ["Jumper", "Dungarees", "Dress", "Cardigan", "Stripes", "Hoodie"]

    /// Looks made before something new could be chosen open with the usual.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        build = try c.decode(Build.self, forKey: .build)
        skin = try c.decode(Int.self, forKey: .skin)
        hair = try c.decode(Int.self, forKey: .hair)
        hairColor = try c.decode(Int.self, forKey: .hairColor)
        outfit = try c.decode(Int.self, forKey: .outfit)
        color = try c.decode(Int.self, forKey: .color)
        glasses = try c.decode(Bool.self, forKey: .glasses)
        body = try c.decodeIfPresent(Body.self, forKey: .body) ?? .usual
        extras = try c.decodeIfPresent(Set<Extra>.self, forKey: .extras) ?? []
    }

    var skinTone: Tone { Self.skins[skin % Self.skins.count] }
    /// Eyes and lines have to be darker on it.
    var isDark: Bool { skinTone.r * 0.3 + skinTone.g * 0.59 + skinTone.b * 0.11 < 0.6 }
    var hairTone: Tone { Self.hairs[hairColor % Self.hairs.count] }
    public var cloth: Tone { Self.cloths[color % Self.cloths.count] }
    var legs: Tone { Self.trousers[color % Self.trousers.count] }
    /// Their own colours as paints, for clothes that can be changed.
    public var topPaint: Int { Paint.top(self) }
    public var legsPaint: Int { Paint.legs(self) }
}

public enum Mood: String, Hashable, Codable, Sendable, CaseIterable { case calm, happy, love, surprised, sleepy, thinking, proud, oops }

public enum PersonAct: String, Hashable, Codable, Sendable, CaseIterable {
    case idle, walk, wave, cheer, sit, read, sleep, stir, knit, sweep, hammer, water, dance, tea, carry
    public var frames: Int {
        switch self { case .idle, .sit, .sleep, .read, .tea: 10; case .cheer, .hammer, .stir, .walk, .carry, .dance: 8; default: 8 }
    }
}

/// Where everything is in one drawn frame, relative to a figure standing on y = 0 with x = 0 in the middle.
private struct Pose {
    var bob: CGFloat = 0, lean: CGFloat = 0, tilt: CGFloat = 0, turn: CGFloat = 0
    var left = CGPoint(x: -27, y: -38), right = CGPoint(x: 27, y: -38)
    var footL = CGPoint(x: -10, y: 0), footR = CGPoint(x: 10, y: 0)
    var sitting = false
    var mood = Mood.calm
    var blink = false
}

extension Pen {
    /// Canvas 150 × 190. Feet at y = 180, middle at x = 75.
    func person(_ look: PersonLook, _ act: PersonAct, _ t: CGFloat) {
        if look.build == .baby { return baby(look, act, t) }
        let wave = sin(t * 2 * .pi), two = sin(t * 4 * .pi)
        let k: CGFloat = look.build == .child ? 0.72 : look.build == .elder ? 0.95 : 1
        if act == .sleep { return moved(75, 180, scale: k) { asleep(look, wave) } }
        var p = Pose()
        p.blink = t > 0.88
        p.bob = wave * 0.9
        switch act {
        case .idle: p.tilt = wave * 1.2
        case .walk, .carry:
            p.bob = -abs(wave) * 2.4
            p.footL = CGPoint(x: -10 + wave * 4, y: -max(0, wave) * 7)
            p.footR = CGPoint(x: 10 + wave * 4, y: -max(0, -wave) * 7)
            p.left = CGPoint(x: -26 - wave * 3, y: -38 - wave * 5)
            p.right = CGPoint(x: 26 - wave * 3, y: -38 + wave * 5)
            p.tilt = wave * 2
            p.turn = -0.5
            if act == .carry { p.left = CGPoint(x: -19, y: -42 + p.bob); p.right = CGPoint(x: 19, y: -42 + p.bob); p.mood = .proud }
        case .wave:
            p.right = CGPoint(x: 36 + wave * 5, y: -78 + abs(wave) * 2)
            p.mood = .happy
            p.tilt = 4
        case .cheer:
            let up = abs(wave)
            p.bob = -up * 9
            p.footL.y = -up * 8; p.footR.y = -up * 8
            p.left = CGPoint(x: -34, y: -84 - up * 8); p.right = CGPoint(x: 34, y: -84 - up * 8)
            p.mood = .love
        case .sit: p.sitting = true; p.left = CGPoint(x: -17, y: -27); p.right = CGPoint(x: 17, y: -27); p.tilt = wave * 1.6
        case .read: p.sitting = true; p.left = CGPoint(x: -14, y: -41); p.right = CGPoint(x: 14, y: -41); p.tilt = 3 + wave; p.mood = .sleepy
        case .tea:
            p.sitting = true
            let sip = max(0, sin(t * 2 * .pi - 0.6))
            p.left = CGPoint(x: -15, y: -28)
            p.right = CGPoint(x: 13 - sip * 4, y: -38 - sip * 14)
            p.mood = sip > 0.5 ? .sleepy : .happy
        case .knit: p.sitting = true; p.left = CGPoint(x: -12 + two * 2, y: -38 + wave * 2); p.right = CGPoint(x: 12 - two * 2, y: -38 - wave * 2); p.tilt = 4; p.mood = .calm
        case .stir: p.right = CGPoint(x: 14 + wave * 10, y: -46 + cos(t * 2 * .pi) * 4); p.left = CGPoint(x: -26, y: -40); p.tilt = wave * 3; p.lean = wave * 2; p.mood = .happy
        case .sweep: p.left = CGPoint(x: -6 + wave * 9, y: -52); p.right = CGPoint(x: 10 + wave * 9, y: -38); p.lean = wave * 5; p.tilt = -wave * 3
        case .hammer:
            let hit = t < 0.6 ? sin(t / 0.6 * .pi) : 0
            p.right = CGPoint(x: 32, y: -42 - hit * 34); p.left = CGPoint(x: -20, y: -38); p.lean = 3 - hit * 6; p.mood = hit < 0.1 ? .oops : .proud
        case .water: p.left = CGPoint(x: -18, y: -42); p.right = CGPoint(x: 30, y: -46 + wave * 2); p.lean = 4 + wave; p.tilt = 4; p.mood = .happy
        case .dance:
            p.bob = -abs(two) * 4
            p.lean = wave * 7
            p.left = CGPoint(x: -33, y: -56 - wave * 18); p.right = CGPoint(x: 33, y: -56 + wave * 18)
            p.footL.y = -max(0, wave) * 8; p.footR.y = -max(0, -wave) * 8
            p.tilt = wave * 6
            p.mood = .love
        case .sleep: break
        }
        moved(75, 180, scale: k) { figure(look, p, act, t) }
    }

    private func figure(_ look: PersonLook, _ p: Pose, _ act: PersonAct, _ t: CGFloat) {
        let hip: CGFloat = p.sitting ? -14 : -22
        let big: CGFloat = look.build == .child ? 1.16 : 1
        rotated(p.lean, 0, 0) {
            let chest = CGPoint(x: 0, y: hip - 36 + p.bob)
            let head = CGPoint(x: p.turn * 2, y: chest.y - 33 * big)
            hairBack(look, head, big, p)
            legs(look, p, hip)
            // The arm that isn't doing much goes behind the body.
            let behindLeft = act == .wave || act == .hammer || act == .water || act == .stir
            if behindLeft { arm(look, from: CGPoint(x: -17, y: chest.y + 4), to: CGPoint(x: p.left.x, y: p.left.y + p.bob), bend: -1) }
            body(look, p, hip)
            if act == .carry { box(0, -46 + p.bob) }
            if !behindLeft { arm(look, from: CGPoint(x: -17, y: chest.y + 4), to: CGPoint(x: p.left.x, y: p.left.y + p.bob), bend: -1) }
            prop(act, p, t)
            arm(look, from: CGPoint(x: 17, y: chest.y + 4), to: CGPoint(x: p.right.x, y: p.right.y + p.bob), bend: 1)
            rotated(p.tilt, head.x, head.y + 20) { self.head(look, head.x, head.y, big, p.mood, blink: p.blink, turn: p.turn) }
        }
    }

    private func box(_ x: CGFloat, _ y: CGFloat) {
        wood(self.box(x - 19, y - 17, 38, 27, 3), Hue.sand, grain: 1)
        line([(x - 19, y - 8), (x + 19, y - 8)], 0.7)
        shape(self.box(x - 5, y - 17, 10, 27, 0), Hue.oat, shade: 0, line: 0.5)
    }

    private func legs(_ look: PersonLook, _ p: Pose, _ hip: CGFloat) {
        let bare = look.outfit == 2, dress = look.outfit == 2
        let trousers: Tone = look.outfit == 1 ? look.cloth : [0x7F95AE, 0xA67A55, 0xB9A18A, 0x8A7F88][look.color % 4]
        for (foot, s) in [(p.footL, -1), (p.footR, 1)] as [(CGPoint, CGFloat)] {
            let top = CGPoint(x: s * 9, y: hip - 4 + p.bob)
            if p.sitting {
                tube([(s * 10, hip - 2 + p.bob), (s * 13, hip + 5), (s * 13, -6)], 13, bare ? look.skinTone : trousers, line: 0.9)
                shape(oval(s * 14, -3, 9, 5.5), Hue.walnut, shade: 0.12, line: 0.9)
            } else {
                tube([(top.x, top.y), (foot.x, foot.y - 5)], 13.5, bare ? look.skinTone : trousers, line: 0.9)
                shape(oval(foot.x + s * 1.5, foot.y - 3, 8.5, 5.2), dress ? Hue.brick : Hue.walnut, shade: 0.12, line: 0.9)
            }
        }
    }

    private func body(_ look: PersonLook, _ p: Pose, _ hip: CGFloat) {
        let top = hip - 46 + p.bob, b = hip + p.bob
        let c = look.cloth
        let torso = blob([(0, top), (15, top + 4), (22, top + 22), (23, b - 4), (14, b + 3), (-14, b + 3), (-23, b - 4), (-22, top + 22), (-15, top + 4)])
        switch look.outfit {
        case 1: // dungarees
            shape(torso, Hue.cream, shade: 0.12) { for y in stride(from: top + 8, to: b, by: 7) { paint(self.box(-26, y, 52, 2.6, 0), Hue.terracotta.alpha(0.55)) } }
            shape(blob([(-13, top + 20), (13, top + 20), (21, b - 10), (22, b + 2), (-22, b + 2), (-21, b - 10)], tension: 0.35), c, shade: 0.12)
            line([(-12, top + 21), (-14, top + 5)], 1.5, c.deep); line([(12, top + 21), (14, top + 5)], 1.5, c.deep)
            shape(self.box(-7, top + 27, 14, 10, 3), c.light, shade: 0, line: 0.6)
        case 2: // dress
            shape(blob([(0, top), (14, top + 4), (17, top + 20), (31, b + 8), (18, b + 12), (0, b + 13), (-18, b + 12), (-31, b + 8), (-17, top + 20), (-14, top + 4)]), c, shade: 0.13) {
                for (x, y) in [(-12, 30), (8, 24), (18, 42), (-20, 46), (-2, 44), (2, 12)] as [(CGFloat, CGFloat)] { dot(x, top + y, 1.9, Hue.cream.alpha(0.9)) }
            }
            line([(-16, top + 21), (0, top + 23), (16, top + 21)], 0.7)
        case 3: // cardigan
            shape(torso, Hue.cream, shade: 0)
            shape(blob([(-4, top + 1), (-15, top + 4), (-22, top + 22), (-23, b - 4), (-14, b + 4), (-4, b + 3), (-6, top + 24)], tension: 0.4), c, shade: 0.1)
            shape(blob([(4, top + 1), (15, top + 4), (22, top + 22), (23, b - 4), (14, b + 4), (4, b + 3), (6, top + 24)], tension: 0.4), c, shade: 0.16)
            for y in [30, 39] as [CGFloat] { dot(-7.5, top + y - 3, 1.5, c.deep) }
        case 4: // stripes
            shape(torso, Hue.cream, shade: 0.13) { for y in stride(from: top + 7, to: b + 4, by: 8) { paint(self.box(-26, y, 52, 3.8, 0), c) } }
        case 5: // hoodie
            shape(blob([(-17, top + 6), (0, top - 4), (17, top + 6), (10, top + 13), (-10, top + 13)]), c.shade, shade: 0)
            shape(torso, c, shade: 0.13)
            shape(blob([(-11, b - 15), (11, b - 15), (14, b - 4), (-14, b - 4)], tension: 0.35), c.light, shade: 0, line: 0.6)
            line([(-4, top + 5), (-5, top + 15)], 0.6, Hue.cream); line([(4, top + 5), (5, top + 14)], 0.6, Hue.cream)
        default: // jumper
            shape(torso, c, shade: 0.13) { for x in stride(from: CGFloat(-18), through: 18, by: 6) { line([(x, b - 3), (x, b + 3)], 0.4, c.deep) } }
            tube([(-8, top + 3), (0, top + 6), (8, top + 3)], 4.5, c.light, line: 0.6)
        }
        if look.outfit != 2 { _ = p }
    }

    private func arm(_ look: PersonLook, from a: CGPoint, to h: CGPoint, bend: CGFloat) {
        let mid = CGPoint(x: (a.x + h.x) / 2, y: (a.y + h.y) / 2), d = max(1, hypot(h.x - a.x, h.y - a.y))
        let slack = max(0, 30 - d) * 0.55 + 2.5
        let e = CGPoint(x: mid.x + bend * abs(h.y - a.y) / d * slack, y: mid.y + abs(h.x - a.x) / d * slack)
        let sleeve: Tone = switch look.outfit { case 1: Hue.cream; case 4: Hue.cream; default: look.cloth }
        shape(oval(h.x, h.y, 5.4, 5.2), look.skinTone, shade: 0.1, line: 0.85)
        let wrist = CGPoint(x: h.x + (e.x - h.x) * 0.24, y: h.y + (e.y - h.y) * 0.24)
        tube([(a.x, a.y), (e.x, e.y), (wrist.x, wrist.y)], 10.5, sleeve, line: 0.9)
    }

    private func prop(_ act: PersonAct, _ p: Pose, _ t: CGFloat) {
        let r = CGPoint(x: p.right.x, y: p.right.y + p.bob), l = CGPoint(x: p.left.x, y: p.left.y + p.bob)
        switch act {
        case .read:
            shape(blob([(-22, r.y - 12), (0, r.y - 7), (22, r.y - 12), (22, r.y + 9), (0, r.y + 14), (-22, r.y + 9)], tension: 0.25), Hue.terracotta, shade: 0.1)
            line([(0, r.y - 7), (0, r.y + 14)], 0.8)
        case .knit:
            cloth(blob([(-11, r.y + 2), (11, r.y + 2), (14, r.y + 20), (0, r.y + 24), (-14, r.y + 20)]), .sage, scale: 0.6)
            line([(l.x - 6, l.y + 7), (r.x + 4, r.y - 12)], 1, Hue.bark); line([(r.x + 6, r.y + 7), (l.x - 4, l.y - 12)], 1, Hue.bark)
        case .tea: shape(blob([(r.x - 7, r.y - 8), (r.x + 7, r.y - 8), (r.x + 5, r.y + 3), (r.x - 5, r.y + 3)], tension: 0.3), Hue.cream, shade: 0.15); line([(r.x - 2, r.y - 13), (r.x, r.y - 17 - sin(t * 6.28) * 2), (r.x - 1, r.y - 22)], 0.6, Hue.white)
        case .stir: line([(r.x, r.y - 8), (r.x - 2, r.y + 24)], 1.8, Hue.bark)
        case .sweep:
            line([(l.x - 3, l.y - 22), (r.x + 8, -6)], 1.9, Hue.bark)
            shape(blob([(r.x + 4, -12), (r.x + 13, -13), (r.x + 19, 0), (r.x - 1, 1)], tension: 0.3), Hue.honey, shade: 0.15)
        case .hammer:
            line([(r.x, r.y + 5), (r.x + 4, r.y - 19)], 1.8, Hue.bark)
            shape(self.box(r.x - 6, r.y - 26, 20, 9, 2), Hue.slate)
        case .water:
            shape(blob([(r.x - 4, r.y - 3), (r.x + 15, r.y - 3), (r.x + 16, r.y + 15), (r.x - 3, r.y + 15)], tension: 0.25), Hue.teal)
            line([(r.x + 15, r.y + 9), (r.x + 28, r.y - 2)], 2.2, Hue.teal.shade)
            for k in 0..<4 { let f = (t + CGFloat(k) / 4).truncatingRemainder(dividingBy: 1); dot(r.x + 29 + f * 5, r.y + f * 34, 1.5, Hue.sky.shade) }
        default: break
        }
    }

    private func asleep(_ look: PersonLook, _ wave: CGFloat) {
        // Lying on one side, head to the left. The bed's blanket is drawn over the body.
        let up = wave * 1.4
        shape(blob([(-20, -18 - up), (8, -27 - up), (44, -20 - up), (58, -6), (40, 2), (-16, 0)]), look.cloth, shade: 0.12)
        hairBack(look, CGPoint(x: -36, y: -22), 0.86, Pose())
        rotated(-74, -36, -22) { head(look, -36, -22, 0.86, .sleepy, blink: true, turn: 0) }
    }

    // MARK: Head

    private func hairBack(_ look: PersonLook, _ h: CGPoint, _ k: CGFloat, _ p: Pose) {
        let c = look.hairTone.shade
        func at(_ x: CGFloat, _ y: CGFloat) -> (CGFloat, CGFloat) { (h.x + x * k, h.y + y * k) }
        switch look.hair {
        case 1, 10: shape(blob([at(0, -33), at(29, -18), at(34, 8), at(29, 26), at(10, 27), at(-10, 27), at(-29, 26), at(-34, 8), at(-29, -18)]), c, shade: 0)
        case 2, 15: shape(blob([at(0, -33), at(29, -18), at(34, 16), at(34, 50), at(20, 58), at(0, 54), at(-20, 58), at(-34, 50), at(-34, 16), at(-29, -18)]), c, shade: 0)
        case 4: shape(blob((0..<14).map { i in let a = CGFloat(i) / 14 * 2 * .pi - .pi / 2; let r: CGFloat = i.isMultiple(of: 2) ? 40 : 35; return at(cos(a) * r, -3 + sin(a) * r * 0.95) }, tension: 0.9), c, shade: 0)
        case 5:
            shape(blob([at(20, -24), at(42, -18), at(48, 8), at(40, 34), at(34, 20), at(30, 0)]), c, shade: 0.12)
            shape(oval(at(27, -20).0, at(27, -20).1, 5 * k, 5 * k), look.cloth, shade: 0)
        case 7: for s in [-1, 1] as [CGFloat] { for i in 0..<4 { shape(oval(at(s * (31 + CGFloat(i)), 14 + CGFloat(i) * 11).0, at(0, 14 + CGFloat(i) * 11).1, 7 * k, 7.4 * k), c, shade: 0.12, line: 0.8) }; dot(at(s * 34, 55).0, at(0, 55).1, 3.4 * k, look.cloth) }
        case 9: shape(blob([at(0, -33), at(30, -18), at(38, 6), at(32, 22), at(40, 40), at(28, 54), at(10, 46), at(-10, 46), at(-28, 54), at(-40, 40), at(-32, 22), at(-38, 6), at(-30, -18)]), c, shade: 0)
        default: break
        }
    }

    /// Head centred on (x, y), about 60 wide.
    func head(_ look: PersonLook, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ mood: Mood, blink: Bool, turn: CGFloat) {
        let skin = look.skinTone, hair = look.hairTone, dark: Tone = look.isDark ? 0x33201D : Hue.ink.deep
        let pen: Tone? = look.isDark ? 0x4A2E27 : nil
        func at(_ dx: CGFloat, _ dy: CGFloat) -> (CGFloat, CGFloat) { (x + dx * k, y + dy * k) }
        func o(_ dx: CGFloat, _ dy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath { oval(x + dx * k, y + dy * k, rx * k, ry * k) }
        for s in [-1, 1] as [CGFloat] { shape(o(s * 29, 6, 5, 6), skin, shade: 0, line: 0.85) }
        shape(blob([at(0, -28), at(20, -23), at(29.5, -4), at(27, 14), at(14, 25), at(0, 27.5), at(-14, 25), at(-27, 14), at(-29.5, -4), at(-20, -23)]), skin, shade: 0.07)

        let f = turn * 4
        for s in [-1, 1] as [CGFloat] {
            paint(o(s * 18 + f, 13, 5.5, 3.2), Hue.rose.alpha(0.55))
            let ex = s * 11.5 + f, ey: CGFloat = 5
            switch (mood, blink) {
            case (.sleepy, _), (_, true): line([at(ex - 4, ey), at(ex, ey + 2.4), at(ex + 4, ey)], 0.95, pen)
            case (.love, _), (.happy, _): line([at(ex - 4.2, ey + 2), at(ex, ey - 2.4), at(ex + 4.2, ey + 2)], 1.05, pen)
            case (.surprised, _): shape(o(ex, ey, 3.4, 4), Hue.white, shade: 0, line: 0.6); paint(o(ex, ey, 1.8, 2.2), dark)
            case (.thinking, _): paint(o(ex + 1.6, ey - 1.5, 2.5, 3.1), dark)
            case (.oops, _): line([at(ex - 3.4, ey - 2 * s), at(ex + 3.4, ey + 2 * s)], 1, pen)
            default: paint(o(ex, ey, 2.6, 3.3), dark); dot(at(ex + 0.8, ey - 1.2).0, at(0, ey - 1.2).1, 0.9 * k, Hue.white)
            }
            let brow: CGFloat = mood == .surprised ? -10 : mood == .thinking && s > 0 ? -9.5 : -7
            line([at(ex - 3.6, ey + brow + 0.8), at(ex, ey + brow), at(ex + 3.6, ey + brow + 0.8)], 0.7, look.isDark ? dark : hair.deep)
        }
        switch mood {
        case .happy, .love, .proud: shape(blob([at(-5.5 + f, 13), at(5.5 + f, 13), at(3 + f, 18.5), at(-3 + f, 18.5)], tension: 0.6), Hue.brick, shade: 0, line: 0.7)
        case .surprised: shape(o(f, 16, 3, 3.6), Hue.brick, shade: 0, line: 0.6)
        case .oops: line([at(-5 + f, 17), at(-1.5 + f, 14.5), at(2 + f, 17), at(5 + f, 15)], 0.85, pen)
        case .thinking: line([at(-3 + f, 16), at(4 + f, 15)], 0.85, pen)
        default: line([at(-4.5 + f, 14), at(f, 16.6), at(4.5 + f, 14)], 0.85, pen)
        }
        hairFront(look, x, y, k, hair)
        if look.glasses {
            for s in [-1, 1] as [CGFloat] { outline(o(s * 11.5 + f, 5, 8.6, 7.8), 0.85, Hue.walnut) }
            line([at(-3 + f, 4), at(3 + f, 4)], 0.8, Hue.walnut)
        }
    }

    private func hairFront(_ look: PersonLook, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ c: Tone) {
        func at(_ dx: CGFloat, _ dy: CGFloat) -> (CGFloat, CGFloat) { (x + dx * k, y + dy * k) }
        func strands(_ list: [[(CGFloat, CGFloat)]]) { for s in list { line(s.map { at($0.0, $0.1) }, 0.5, c.deep.alpha(0.6)) } }
        switch look.hair {
        case 1, 2, 9, 10, 15: // parted fringe
            shape(blob([at(-30, 6), at(-32, -12), at(-18, -31), at(2, -34), at(22, -29), at(32, -10), at(30, 6), at(25, -6), at(12, -14), at(-4, -19), at(-16, -10), at(-25, -3)]), c, shade: 0.08)
            strands([[(-6, -30), (-14, -20), (-22, -8)], [(6, -30), (18, -20), (27, -6)]])
        case 3, 11, 13, 17: // bun
            shape(oval(at(0, -40).0, at(0, -40).1, 12 * k, 11 * k), c, shade: 0.14)
            shape(blob([at(-30, 2), at(-30, -14), at(-16, -30), at(0, -33), at(16, -30), at(30, -14), at(30, 2), at(22, -14), at(0, -20), at(-22, -14)]), c, shade: 0.08)
            strands([[(0, -32), (-12, -24), (-24, -12)], [(0, -32), (12, -24), (24, -12)]])
        case 4: // curls
            shape(blob([at(-32, 0), at(-34, -12), at(-27, -24), at(-16, -32), at(-4, -36), at(9, -35), at(21, -29), at(31, -19), at(34, -7), at(30, 2), at(24, -8), at(15, -13), at(6, -11), at(-3, -15), at(-12, -11), at(-21, -13), at(-26, -5)], tension: 0.85), c, shade: 0.1)
            for (a, b) in [(-18, -22), (-3, -26), (12, -24), (24, -14)] as [(CGFloat, CGFloat)] { line([at(a - 4, b + 2), at(a, b - 3), at(a + 4, b + 1), at(a, b + 4)], 0.5, c.deep.alpha(0.6)) }
        case 5, 7, 12: // swept back with a fringe
            shape(blob([at(-30, 4), at(-31, -12), at(-18, -30), at(0, -34), at(18, -30), at(31, -12), at(30, 4), at(24, -10), at(10, -18), at(-8, -16), at(-20, -8)]), c, shade: 0.08)
            strands([[(0, -32), (0, -22), (-6, -17)], [(10, -31), (20, -20), (27, -8)]])
        case 6, 16: // side part
            shape(blob([at(-31, 4), at(-32, -14), at(-18, -32), at(4, -36), at(24, -30), at(33, -10), at(30, 4), at(26, -8), at(20, -15), at(4, -12), at(-12, -17), at(-24, -10)]), c, shade: 0.08)
            strands([[(-14, -30), (2, -24), (20, -16)], [(-18, -28), (-4, -20), (6, -13)]])
        case 8, 14: // cropped
            shape(blob([at(-29, -2), at(-28, -15), at(-15, -28), at(0, -31), at(15, -28), at(28, -15), at(29, -2), at(24, -13), at(10, -19), at(-10, -19), at(-24, -13)]), c, shade: 0.06)
        default: // tousled
            shape(blob([at(-31, 4), at(-34, -10), at(-26, -22), at(-24, -32), at(-12, -30), at(-2, -39), at(8, -31), at(20, -34), at(24, -23), at(34, -14), at(31, 4), at(25, -7), at(17, -10), at(11, -5), at(3, -13), at(-6, -6), at(-13, -13), at(-22, -5)], tension: 0.6), c, shade: 0.08)
            strands([[(-2, -34), (-5, -24), (-12, -16)], [(8, -30), (13, -20), (14, -11)]])
        }
    }

    /// A portrait for dialogue and wish cards. Canvas 120 × 120.
    func portrait(_ look: PersonLook, _ mood: Mood, blink: Bool = false) {
        if look.build == .baby {
            moved(60, 66, scale: 1.32) { babyHead(look, 0, 0, mood, blink: blink) }
            return
        }
        // A bun needs headroom.
        moved(60, look.hair == 3 ? 70 : 63, scale: look.hair == 3 ? 1.2 : 1.36) {
            let h = CGPoint(x: 0, y: -3)
            hairBack(look, h, 1, Pose())
            moved(0, 96, scale: 1.5) { body(look, Pose(), -2) }
            head(look, h.x, h.y, look.build == .child ? 1.04 : 1, mood, blink: blink, turn: 0)
        }
    }

    // MARK: Baby

    private func babyHead(_ look: PersonLook, _ x: CGFloat, _ y: CGFloat, _ mood: Mood, blink: Bool) {
        var l = look
        l.glasses = false
        l.hair = 8
        let skin = look.skinTone
        for s in [-1, 1] as [CGFloat] { shape(oval(x + s * 27, y + 6, 5, 5.5), skin, shade: 0, line: 0.85) }
        shape(blob([(x, y - 26), (x + 20, y - 20), (x + 28, y), (x + 24, y + 17), (x, y + 25), (x - 24, y + 17), (x - 28, y), (x - 20, y - 20)]), skin, shade: 0.07)
        line([(x - 2, y - 24), (x - 5, y - 33), (x + 2, y - 36), (x + 4, y - 29), (x - 1, y - 28)], 1.5, look.hairTone)
        for s in [-1, 1] as [CGFloat] {
            paint(oval(x + s * 17, y + 12, 6, 3.6), Hue.rose.alpha(0.6))
            if blink || mood == .sleepy { line([(x + s * 11 - 4, y + 5), (x + s * 11, y + 7.4), (x + s * 11 + 4, y + 5)], 0.95) } else if mood == .happy || mood == .love { line([(x + s * 11 - 4, y + 7), (x + s * 11, y + 3), (x + s * 11 + 4, y + 7)], 1) } else { paint(oval(x + s * 11, y + 5.5, 2.8, 3.4), Hue.ink.deep) }
        }
        if mood == .sleepy { line([(x - 2.5, y + 15), (x, y + 16), (x + 2.5, y + 15)], 0.8) } else { shape(blob([(x - 5, y + 12), (x + 5, y + 12), (x + 2.6, y + 17.5), (x - 2.6, y + 17.5)], tension: 0.6), Hue.brick, shade: 0, line: 0.6) }
    }

    private func baby(_ look: PersonLook, _ act: PersonAct, _ t: CGFloat) {
        let wave = sin(t * 2 * .pi), c = look.cloth
        moved(75, 180, scale: 0.78) {
            switch act {
            case .walk, .carry: // crawling
                for (x, s) in [(-16, 1), (14, -1)] as [(CGFloat, CGFloat)] { tube([(x, -16), (x + wave * s * 5, -3)], 11, x < 0 ? look.skinTone : c, line: 0.9) }
                shape(blob([(-24, -20), (-8, -34), (20, -36), (32, -20), (22, -8), (-14, -8)]), c, shade: 0.13)
                babyHead(look, -26, -38 + abs(wave), .happy, blink: false)
            case .sleep:
                cloth(blob([(-20, -14 - wave), (10, -26 - wave * 1.3), (40, -16 - wave), (42, 0), (-22, 0)]), .honey, scale: 0.7)
                rotated(-12, -28, -18) { babyHead(look, -28, -20, .sleepy, blink: true) }
            default:
                let up = act == .cheer || act == .wave || act == .dance ? abs(wave) * 14 : 4 + wave * 2
                for s in [-1, 1] as [CGFloat] { tube([(s * 10, -8), (s * 24, -5)], 12, c, line: 0.9); shape(oval(s * 28, -5, 5.5, 5.5), look.skinTone, shade: 0.1, line: 0.8) }
                shape(blob([(0, -40), (16, -34), (21, -14), (14, -1), (-14, -1), (-21, -14), (-16, -34)]), c, shade: 0.13) { paint(oval(0, -14, 9, 9), c.light.alpha(0.7)) }
                for s in [-1, 1] as [CGFloat] { tube([(s * 14, -30), (s * 25, -28 - up * 0.6), (s * 27, -34 - up)], 9.5, c, line: 0.85); shape(oval(s * 27, -38 - up, 4.8, 4.8), look.skinTone, shade: 0.1, line: 0.8) }
                babyHead(look, 0, -62 + wave * 0.8, up > 8 ? .love : t > 0.88 ? .sleepy : .happy, blink: t > 0.9)
            }
        }
    }
}

extension PersonLook.Body {
    /// Clothes follow the body. Shoulders change less than the waist, and hems least of all.
    func widened(_ v: SIMD2<Float>) -> SIMD2<Float> {
        let waist = max(0, 1 - abs(v.y - 36) / 30), chest = max(0, 1 - abs(v.y - 58) / 16)
        let k: Float = switch self {
        case .usual: 0
        case .slim: -0.12 * waist - 0.05 * chest
        case .round: 0.2 * waist + 0.05 * chest
        case .strong: 0.05 * waist + 0.15 * chest
        }
        return SIMD2(v.x * (1 + k), v.y)
    }
}
