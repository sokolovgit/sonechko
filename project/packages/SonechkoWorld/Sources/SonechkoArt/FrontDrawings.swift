import CoreGraphics
import CoreText
import Foundation
import HearthInk

extension Pen {
    func front(_ art: FrontArt) {
        switch art {
        case let .wall(front, stage, season, light, inside): weight = 2.4; frontWall(front, FrontPlan(stage: stage), season, light, inside)
        case let .door(look, light): weight = 2.2; moved(8, 8) { frontDoor(look, light) }
        case let .shutter(look, w, h, left, light): weight = 2; moved(left ? 0 : CGFloat(w), 0, flip: !left) { shutter(look, CGRect(x: 6, y: 6, width: CGFloat(w) - 12, height: CGFloat(h) - 12)) }; dusk(light, CGFloat(h))
        case let .box(look, w, season, light): weight = 1.8; flowerBox(look, CGFloat(w), season); dusk(light, 84, 0.75)
        case let .lamp(look, season, light): weight = 2; frontLamp(look, season, light)
        case let .plate(name, w, season, light): weight = 2; namePlate(name, CGFloat(w), season, light)
        case let .pane(w, h, inside, who, light, frame): weight = 2.2; pane(CGFloat(w), CGFloat(h), inside, who, light, CGFloat(frame) / CGFloat(FrontArt.frames))
        case let .yard(stage, season, light): weight = 2.6; yard(stage, season, light)
        case let .sky(light): weight = 2.6; heavens(light)
        case .spill: spill()
        case let .edge(h): weight = 2.4; wood(box(1, 0, 14, CGFloat(h), 1), 0xB98A62, grain: 2, vertical: true)
        case let .sample(part, look): weight = 2; sample(part, look)
        case let .icon(front): weight = 3; littleHouse(front)
        }
    }

    // MARK: Light

    /// Evening or night falls on everything drawn so far and on nothing else, so it never has an edge of its own.
    func dusk(_ light: Daylight, _ height: CGFloat, _ k: Double = 1) {
        guard light != .day else { return }
        let (top, bottom) = light == .night ? (Tone(0x36428A, 0.5 * k), Tone(0x2F3A80, 0.57 * k)) : (Tone(0xE8946A, 0.2 * k), Tone(0x8B5A78, 0.27 * k))
        c.saveGState()
        c.setBlendMode(.sourceAtop)
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [top.cg, bottom.cg] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: height), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }

    /// Only the outline of a drawing, filled with one colour.
    private func shadowed(_ tone: Tone, _ draw: () -> Void) {
        c.saveGState()
        c.setAlpha(tone.a)
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        draw()
        c.setBlendMode(.sourceIn)
        c.setFillColor(tone.alpha(1).cg)
        c.fill(c.boundingBoxOfClipPath)
        c.endTransparencyLayer()
        c.restoreGState()
    }

    private func heavens(_ light: Daylight) {
        if light == .night {
            glow(200, 200, 200, 0xDCE0FF, 0.3)
            moonShape(200, 200, 62)
        } else {
            glow(200, 200, 200, light == .evening ? 0xFFC36E : Hue.sunshine, 0.6)
            sun(200, 200, 46)
        }
    }

    /// As wide as the door at the top, softer and wider further down the path.
    private func spill() {
        for k in 0..<7 {
            let d = CGFloat(k) * 5
            wash(blob([(72 + d * 0.5, 0), (128 - d * 0.5, 0), (196 - d * 1.6, 150 - d), (100, 152 - d), (4 + d * 1.6, 150 - d)], tension: 0.3), Tone(0xFFD98A, 0.2), Tone(0xFFD98A, 0))
        }
    }

    // MARK: Around the rooms

    /// Everything around the rooms: roof, chimneys, the edges of the walls and the stone step. Draws in `Place.houseFrame`.
    func house(_ front: Front, stage: Int, _ season: Season, _ light: Daylight) {
        let f = Place.houseFrame, winter = season == .winter, stone: Tone = 0xCDBFAE, plan = FrontPlan(stage: stage)
        moved(-f.minX, -f.minY) {
            func chimney(_ x: CGFloat, _ y: CGFloat) {
                shape(box(x, y - 96, 46, 110, 2), Hue.brick) { for r in 0..<9 { line([(x, y - 96 + CGFloat(r) * 13), (x + 46, y - 96 + CGFloat(r) * 13)], 0.5, Hue.ink.alpha(0.5)) } }
                shape(box(x - 6, y - 104, 58, 14, 3), winter ? Hue.white : Hue.brick.light)
            }
            func walls(_ y: CGFloat, _ w: CGFloat) { wood(box(-18, y - 4, w + 36, 446, 3), front[.walls].tone, grain: 0) }
            func roof(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ rise: CGFloat) { self.roof(front[.roof], x0, x1, y, rise, snowy: winter) }

            walls(0, stage > 0 ? 800 : 400)
            switch stage {
            case 0: chimney(290, -122); roof(0, 400, 0, 138)
            case 1: chimney(700, -122); roof(0, 800, 0, 138)
            case 2: chimney(700, -122); roof(400, 800, 0, 138); chimney(300, -560); walls(-420, 400); roof(0, 400, -420, 158)
            default: chimney(700, -560); walls(-420, 800); roof(0, 800, -420, 158)
            }
            let eye: CGFloat = stage > 2 ? 400 : 200
            if stage > 1 { shape(oval(eye, -490, 30, 30), Hue.white); roundWindow(eye, -490, lit: false) }
            // The stone step the house stands on, and a smaller one for the door.
            let right: CGFloat = stage > 0 ? 826 : 426, x = plan.door.x
            shape(box(-26, 420, right + 26, 34, 4), stone) { for x in stride(from: CGFloat(-20), to: right, by: 46) { line([(x, 420), (x + 3, 436)], 0.6); line([(x + 22, 436), (x + 20, 454)], 0.6) }; line([(-26, 437), (right, 436)], 0.6) }
            shape(box(x - 78, 438, 156, 26, 5), stone.light) { line([(x - 20, 438), (x - 23, 464)], 0.5); line([(x + 34, 438), (x + 36, 464)], 0.5) }
            shape(box(x - 42, 423, 84, 12, 3), Hue.bark.mixed(Hue.walnut, 0.4), shade: 0, line: 0.8) { for k in 0..<9 { line([(x - 38 + CGFloat(k) * 9.5, 424), (x - 38 + CGFloat(k) * 9.5, 434)], 0.4, Hue.cream.alpha(0.6)) } }
            if winter { clipped(box(-26, 416, right + 26, 30, 4)) { snow(-60, x - 84, 424, 10); snow(x + 84, right + 60, 424, 10) } }
            moved(f.minX, f.minY) { dusk(light, f.height) }
            if stage > 1, light != .day { glow(eye, -490, 90, 0xFFC66B, 0.5); roundWindow(eye, -490, lit: true) }
        }
    }

    private func roundWindow(_ x: CGFloat, _ y: CGFloat, lit: Bool) {
        shape(oval(x, y, 21, 21), lit ? 0xFFE39A : 0xC9DEE2, shade: 0, line: 0.8)
        line([(x, y - 21), (x, y + 21)], 1)
        line([(x - 21, y), (x + 21, y)], 1)
    }

    private func roof(_ look: Front.Look, _ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ rise: CGFloat, snowy: Bool) {
        let thatch = look.shape == 2, t = straw(look), top = y - rise, middle = y - rise * 0.45
        let left: [(CGFloat, CGFloat)] = thatch ? [(x0 - 46, y + 14), (x0 - 22, middle), (x0 + 24, top - 2), (x0 + 60, top - 8)] : [(x0 - 44, y + 10), (x0 + 36, top)]
        let right: [(CGFloat, CGFloat)] = left.reversed().map { (x0 + x1 - $0.0, $0.1) }
        let p = thatch ? blob(left + right, tension: 0.4) : poly(left + right)
        covering(p, look) { if snowy { snow(x0 - 40, x1 + 40, top + 14, 44) } }
        if thatch {
            // Straw hangs over the edge, and a plaited ridge holds it down.
            for x in stride(from: x0 - 40, to: x1 + 42, by: 6) { line([(x, y + 6), (x + sin(x) * 3, y + 19 + cos(x * 2) * 4)], 0.9, t.deep.alpha(0.75)) }
            let teeth = stride(from: x0 + 20, through: x1 - 18, by: 15).enumerated().map { i, x in (x, top + (i.isMultiple(of: 2) ? 22 : 8)) }
            shape(poly([(x1 - 18, top - 13), (x0 + 20, top - 13)] + teeth), snowy ? Hue.white : t.mixed(t.light, 0.55), shade: 0.1)
            for x in stride(from: x0 + 44, to: x1 - 30, by: 64) { for s in [-1, 1] as [CGFloat] { tube([(x - s * 9, top - 22), (x + s * 12, top + 14)], 4.5, Hue.bark, line: 0.7) } }
        } else {
            wood(box(x0 - 48, y + 2, x1 - x0 + 96, 15, 3), Hue.white, grain: 0)
            tube([(x0 + 30, top), (x1 - 30, top)], 13, snowy ? Hue.white : t.shade)
        }
    }

    /// Straw keeps some of its own colour whatever it's painted with.
    private func straw(_ look: Front.Look) -> Tone { look.shape == 2 ? look.tone.mixed(Hue.honey, 0.45) : look.tone }

    /// Tiles, shingles, straw or slates inside a path.
    private func covering(_ p: CGPath, _ look: Front.Look, _ k: CGFloat = 1, _ over: () -> Void = {}) {
        let b = p.boundingBoxOfPath
        shape(p, straw(look), shade: 0.06) {
            moved(b.minX, b.minY, scale: k) { tiles(look, b.width / k, b.height / k) }
            over()
        }
    }

    private func tiles(_ look: Front.Look, _ w: CGFloat, _ h: CGFloat) {
        let t = straw(look), pale = t.light.mixed(t, 0.5), dark = t.shade.mixed(t, 0.5)
        func one(_ p: CGPath, _ i: Int, _ other: Int) { shape(p, i == 0 ? pale : i == other ? dark : t, shade: 0, line: 0.5) }
        switch look.shape {
        case 1:
            for row in 0...Int(h / 18) {
                let y = CGFloat(row) * 18
                var x = -CGFloat(row * 11 % 17), i = row * 5
                while x < w {
                    let wide = CGFloat(14 + i * 7 % 4 * 4), low = y + 16 + CGFloat(i * 3 % 4) * 1.6
                    one(poly([(x, y - 4), (x + wide, y - 4), (x + wide, low), (x, low + 1)]), i * 5 % 7, 3)
                    x += wide
                    i += 1
                }
            }
        case 2:
            for i in 0..<Int(w * h / 110) {
                let x = CGFloat((i * 137 + 29) % Int(w)), y = CGFloat((i * 89 + i / 7 * 13 + 11) % Int(h)), long = CGFloat(14 + i % 3 * 5)
                line([(x, y), (x + (x / w - 0.5) * 14, y + long)], 0.5, i.isMultiple(of: 3) ? t.light : t.deep.alpha(0.42))
            }
            for j in 1...3 {
                let y = h * CGFloat(j) / 3.6
                line((0...Int(w / 34) + 1).map { (CGFloat($0) * 34, $0.isMultiple(of: 2) ? y + 3 : y - 3) }, 0.7, t.deep.alpha(0.6))
            }
        case 3:
            for row in 0...Int(h / 17) {
                let y = CGFloat(row) * 17
                for i in 0...Int(w / 26) + 1 {
                    let x = CGFloat(i) * 26 - (row.isMultiple(of: 2) ? 0 : 13)
                    one(poly([(x, y - 4), (x + 26, y - 4), (x + 26, y + 9), (x + 13, y + 21), (x, y + 9)]), row % 4 == 1 ? 0 : (i + row) % 5 + 1, 1)
                }
            }
        default:
            for row in 0...Int(h / 19) {
                let y = CGFloat(row) * 19
                for i in 0...Int(w / 30) + 1 {
                    let x = CGFloat(i) * 30 - (row.isMultiple(of: 2) ? 16 : 1)
                    one(blob([(x, y - 3), (x + 30, y - 3), (x + 29, y + 14), (x + 15, y + 21), (x + 1, y + 14)], tension: 0.4), (i + row * 3) % 5, -1)
                }
            }
        }
    }

    /// Snow with a soft, uneven lower edge.
    private func snow(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ deep: CGFloat) {
        let n = max(2, Int((x1 - x0) / (deep * 1.7 + 12))), step = (x1 - x0) / CGFloat(n), top = y - deep * 0.7
        var edge: [(CGFloat, CGFloat)] = [(x0, top), (x0, y)]
        for i in 1..<n { edge.append((x0 + CGFloat(i) * step, y + deep * [0.95, 0.5, 1.1, 0.4, 0.85][i % 5])) }
        paint(blob(edge + [(x1, y), (x1, top)], tension: 0.8), Hue.white)
    }

    // MARK: The wall

    private func frontWall(_ front: Front, _ plan: FrontPlan, _ season: Season, _ light: Daylight, _ inside: [Inside]) {
        let wall = front[.walls], f = plan.frame, x = plan.door.x, hw = plan.porch, winter = season == .winter, lit = light != .day
        let opening = doorPath(front[.door].shape, plan.doorFrame.minX, plan.doorFrame.minY), eaves = plan.eaves
        moved(-f.minX, -f.minY) {
            shape(plan.outline, wall.tone, shade: 0.015) {
                walling(f, wall, band: front[.shutters].shape == Front.Look.none ? wall.tone.deep : front[.shutters].tone, plan)
                for e in eaves { wash(box(e.minX, e.minY, e.width, 34, 0), Hue.walnut.alpha(0.34), Hue.walnut.alpha(0)) }
                if plan.stage > 1 { wash(box(-18, 1, plan.walls[0].width, 14, 0), Hue.walnut.alpha(0.26), Hue.walnut.alpha(0)) }
            }
            // White boards along the edges and between the floors.
            wood(box(-18, eaves[0].minY, 16, 420 - eaves[0].minY, 1), Hue.white, grain: 0)
            for (i, e) in eaves.enumerated() { wood(box(e.maxX - 16, e.minY, 16, (i + 1 < eaves.count ? 0 : 420) - e.minY, 1), Hue.white, grain: 0) }
            if plan.stage > 1 { wood(box(-18, -17, eaves[0].width, 18, 2), Hue.white, grain: 0) }
            // The front hangs on these.
            for y in (plan.stage > 1 ? [-352, -70] : []) + [66, 352] as [CGFloat] { shape(box(-20, y, 13, 27, 2), Hue.brass, shade: 0.12, line: 0.8); for d in [7, 20] as [CGFloat] { dot(-13.5, y + d, 1.7, Hue.brass.deep) } }

            for w in plan.windows {
                let g = w.glass
                shape(box(g.minX - 9, g.minY - 9, g.width + 18, g.height + 18, 4), Hue.white, shade: 0)
                wood(box(g.minX - 16, g.minY - 19, g.width + 32, 11, 2), Hue.white, grain: 0)
                wood(box(g.minX - 17, g.maxY + 8, g.width + 34, 10, 2), Hue.white, grain: 0)
                if winter { snow(g.minX - 15, g.maxX + 15, g.minY - 18, 7) }
            }
            foot(plan, season)

            // The door's frame and the little roof over it.
            shape(doorPath(front[.door].shape, plan.doorFrame.minX, plan.doorFrame.minY, frame: 12), Hue.white, shade: 0)
            for s in [-1, 1] as [CGFloat] {
                wood(box(x + s * (hw - 12) - 4.5, 150, 9, 52, 2), Hue.white, grain: 0)
                tube([(x + s * (hw - 14), 196), (x + s * (hw - 24), 170), (x + s * (hw - 40), 158)], 5, Hue.white, line: 0.7)
            }
            let canopy = [(x - hw, 148), (x - hw + 36, 98), (x + hw - 36, 98), (x + hw, 148)] as [(CGFloat, CGFloat)]
            covering(front[.roof].shape == 2 ? blob(canopy, tension: 0.35) : poly(canopy), front[.roof], 0.64) { if winter { snow(x - hw + 14, x + hw - 14, 106, 22) } }
            wood(box(x - hw - 5, 143, hw * 2 + 10, 12, 3), Hue.white, grain: 0)

            moved(f.minX, f.minY) { dusk(light, f.height) }
            if lit {
                for w in plan.windows { glow(w.glass.midX, w.glass.midY, 60 + w.glass.width * 0.8, 0xFFC66B, 0.5) }
                for at in plan.lamps { glow(at.x, at.y, 104, 0xFFD27A, 0.62) }
            }
            for w in plan.windows {
                let g = w.glass
                moved(g.minX, g.minY) { pane(g.width, g.height, inside.indices.contains(w.room) ? inside[w.room] : Inside(), [], light, 0) }
            }
            // The hall behind the door: a lamp somewhere, a floor, somebody's coat.
            clipped(opening) {
                wash(opening, lit ? 0xFFEDB8 : 0xF8E6C4, lit ? 0xF1B564 : 0xDDB585)
                paint(poly([(x - 60, 424), (x + 60, 424), (x + 40, 388), (x - 40, 388)]), lit ? 0xD99A5C : Hue.wood)
                line([(x - 28, 262), (x + 34, 262)], 1.4, Hue.bark)
                shape(blob([(x + 14, 264), (x + 4, 280), (x - 2, 340), (x + 32, 340), (x + 27, 280)], tension: 0.5), Hue.sea, shade: 0.12)
                shape(blob([(x - 28, 264), (x - 32, 274), (x - 24, 318), (x - 15, 314), (x - 18, 272)], tension: 0.6), Hue.terracotta, shade: 0.1)
                glow(x, 236, 96, 0xFFF3CF, lit ? 0.8 : 0.45)
            }
            outline(opening)
        }
    }

    /// Two of the doors are round at the top. The frame is the same path, wider on three sides.
    private func doorPath(_ kind: Int, _ x: CGFloat, _ y: CGFloat, frame f: CGFloat = 0) -> CGPath {
        let w = FrontPlan.doorSize.width + f * 2, h = FrontPlan.doorSize.height + f, x = x - f, y = y - f
        guard kind == 0 || kind == 3 else { return box(x, y, w, h, f > 0 ? 4 : 2) }
        return path { p in
            p.move(to: CGPoint(x: x, y: y + h))
            p.addLine(to: CGPoint(x: x, y: y + 38 + f))
            p.addQuadCurve(to: CGPoint(x: x + w, y: y + 38 + f), control: CGPoint(x: x + w / 2, y: y - 38 - f))
            p.addLine(to: CGPoint(x: x + w, y: y + h))
            p.closeSubpath()
        }
    }

    /// Boards, plaster or brick. `band` is the painted strip that keeps the rain off white walls.
    private func walling(_ r: CGRect, _ look: Front.Look, band: Tone, _ plan: FrontPlan? = nil) {
        let t = look.tone, width = Int(r.width)
        switch look.shape {
        case 1, 3:
            for i in 0..<Int(r.width * r.height / 9000) {
                let x = r.minX + CGFloat((i * 197 + 41) % width), y = r.minY + CGFloat((i * 131 + i / 5 * 29 + 23) % Int(r.height)), d = CGFloat(20 + i * 7 % 4 * 9)
                paint(blob([(x - d, y), (x - d * 0.3, y - d * 0.5), (x + d, y - d * 0.2), (x + d * 0.5, y + d * 0.5), (x - d * 0.5, y + d * 0.45)], tension: 0.9), (i.isMultiple(of: 2) ? t.light : t.shade).alpha(i.isMultiple(of: 2) ? 0.4 : 0.13))
                if i % 4 == 1 { line([(x, y), (x + 6, y + 8), (x + 3, y + 15)], 0.4, t.deep.alpha(0.5)) }
            }
            paint(box(r.minX, r.maxY - 46 - 44, r.width, 46, 0), band)
            line([(r.minX, r.maxY - 90), (r.midX, r.maxY - 89), (r.maxX, r.maxY - 90)], 0.7)
            if look.shape == 3, let plan {
                for w in plan.windows { garland(w.glass.midX, w.glass.minY - 36, min(1, w.glass.width / 130)) }
                garland(plan.door.x, 62, 1.15)
            }
        case 2:
            paint(box(r.minX, r.minY, r.width, r.height, 0), t.light.mixed(Hue.cream, 0.5))
            for (row, y) in stride(from: r.minY, to: r.maxY, by: 15).enumerated() {
                for (i, x) in stride(from: r.minX - (row.isMultiple(of: 2) ? 0 : 18), to: r.maxX, by: 36).enumerated() {
                    let k = (i * 7 + row * 5) % 9
                    paint(box(x + 1.2, y + 1.2, 33.6, 12.6, 1.5), k == 0 ? t.light.mixed(t, 0.4) : k == 4 ? t.deep.mixed(t, 0.6) : k == 7 ? t.shade.mixed(t, 0.5) : t)
                }
            }
        default:
            for (i, y) in stride(from: r.minY, to: r.maxY, by: 23).enumerated() {
                if i % 5 == 2 || i % 7 == 3 { paint(box(r.minX, y, r.width, 23, 0), t.mixed(i.isMultiple(of: 2) ? t.light : t.shade, 0.3)) }
                line([(r.minX, y), (r.midX, y + 1), (r.maxX, y)], 0.55, t.deep.alpha(0.7))
                for k in 0..<2 { let x = r.minX + CGFloat((i * 173 + k * 397) % width); line([(x, y), (x, y + 23)], 0.45, t.deep.alpha(0.55)) }
            }
        }
    }

    /// A flower with a curling branch to each side, the way some village houses are painted.
    private func garland(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        for s in [-1, 1] as [CGFloat] {
            moved(x, y, scale: k * 0.82, flip: s < 0) {
                line([(8, 4), (34, -10), (62, -2), (88, 12), (104, 4), (98, -8)], 1.1, Hue.moss)
                for (a, b, turn, t) in [(26, -6, -62, Hue.leaf), (44, -8, 48, Hue.moss), (60, -2, -38, Hue.sea), (76, 6, 62, Hue.leaf), (90, 12, -24, Hue.moss)] as [(CGFloat, CGFloat, CGFloat, Tone)] { leafAt(a, b, turn, 17, t) }
                for (a, b) in [(50, 14), (57, 18), (64, 15)] as [(CGFloat, CGFloat)] { dot(a, b, 3.4, Hue.brick) }
                flower(98, -8, 11, Hue.honey, petals: 6, heart: Hue.brick)
            }
        }
        flower(x, y, 21 * k, Hue.terracotta, petals: 8)
    }

    /// What grows at the foot of the wall, and two pots beside the door.
    private func foot(_ plan: FrontPlan, _ season: Season) {
        let wide = plan.stage > 0, x = plan.door.x
        let green: Tone = switch season { case .spring: 0xA9C684; case .summer: Hue.moss; case .autumn: 0xD39A55; case .winter: 0x93A890 }
        clipped(box(-18, 300, wide ? 836 : 436, 121, 0)) {
            let beds: [ClosedRange<CGFloat>] = wide ? [14...262, 538...786] : [14...176]
            for (b, bed) in beds.enumerated() {
                for (i, at) in stride(from: bed.lowerBound, through: bed.upperBound, by: 41).enumerated() {
                    let k = [0.62, 0.5, 0.7, 0.54][(i + b) % 4] as CGFloat
                    if season == .summer, i.isMultiple(of: 2) { hollyhock(at + 20, 418, 92 - CGFloat((i + b) * 13 % 24), [Hue.rose, Hue.raspberry, Hue.cream][(i / 2 + b) % 3]) }
                    bush(at, 412, k, green) {
                        switch season {
                        case .winter: snow(at - 34 * k, at + 34 * k, 412 - 24 * k, 12)
                        case .autumn: for (dx, dy) in [(-14, -8), (8, -16), (20, 0)] as [(CGFloat, CGFloat)] { dot(at + dx * k * 1.4, 408 + dy * k, 3.4, Hue.brick) }
                        default: for (dx, dy, t) in [(-16, -6, Hue.white), (4, -18, Hue.rose), (22, -4, Hue.white)] as [(CGFloat, CGFloat, Tone)] { flower(at + dx * k * 1.3, 406 + dy * k, 5.5, t, petals: 5) }
                        }
                    }
                }
            }
        }
        for px in wide ? [x - 92, x + 92] : [x + 88] {
            if season == .winter {
                for (j, w) in [26, 20, 13].enumerated() { let y = 392 - CGFloat(j) * 15; shape(poly([(px - CGFloat(w), y), (px, y - 26), (px + CGFloat(w), y)]), Hue.forest, shade: 0.12) { snow(px - 12, px + 12, y - 20, 9) } }
            } else {
                bush(px, 372, 0.56, season == .autumn ? 0xD98B4E : Hue.leaf) { for (dx, dy) in [(-12, -6), (2, -15), (13, -3), (-2, 5)] as [(CGFloat, CGFloat)] { season == .summer ? flower(px + dx, 372 + dy, 6, Hue.white, petals: 5) : dot(px + dx, 372 + dy, 3, season == .spring ? Hue.blush : Hue.brick) } }
            }
            pot(px, 421, 36, 34)
        }
    }

    /// Tall flowers that lean against a wall, the biggest at the bottom.
    private func hollyhock(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, _ t: Tone) {
        line([(x, y), (x + 2, y - h * 0.5), (x - 1, y - h)], 1.5, Hue.moss)
        for k in 0..<4 { leafAt(x, y - 8 - CGFloat(k) * 12, k.isMultiple(of: 2) ? -24 : 204, 17, Hue.moss) }
        for k in 0..<5 { let f = CGFloat(k) / 4; flower(x + (k.isMultiple(of: 2) ? 5 : -5) * (1 - f * 0.6), y - h * (0.42 + f * 0.58), 11 - f * 5, t, petals: 5, heart: Hue.honey) }
    }

    // MARK: Windows

    /// What shows in a window: the room, whoever stands there, curtains, glass and bars. At night there are only shadows.
    private func pane(_ w: CGFloat, _ h: CGFloat, _ room: Inside, _ who: [Homebody], _ light: Daylight, _ t: CGFloat) {
        let lit = light != .day, glass = box(0, 0, w, h, 2)
        clipped(glass) {
            if lit { wash(glass, Tone(0xFFEFBE).mixed(room.wall, 0.14), Tone(0xF7BF6E).mixed(room.wall, 0.12)) } else { wash(glass, room.wall.mixed(0x5E6F7C, 0.46), room.wall.mixed(0x75706A, 0.28)) }
            crowd(who, w, h, t, shadows: lit)
            // Another pen from here on, or the lines would jump whenever the family moves.
            let still = Pen(c, ink: ink, weight: weight, wander: wander, seed: 31)
            if let cloth = room.curtains { still.curtains(cloth.fabric, w, h, lit: lit) }
            if !lit {
                still.wash(glass, Tone(0xD5EBF1, 0.5), Tone(0xD5EBF1, 0.04))
                for (x, d) in [(0.1, 0.16), (0.32, 0.06)] as [(CGFloat, CGFloat)] { still.paint(still.poly([(w * x, h), (w * (x + d), h), (w * (x + d) + h * 0.5, 0), (w * x + h * 0.5, 0)]), Hue.white.alpha(0.16)) }
            }
            still.wash(still.box(0, 0, w, 12, 0), Hue.walnut.alpha(lit ? 0.16 : 0.34), Hue.walnut.alpha(0))
        }
        let still = Pen(c, ink: ink, weight: weight, wander: wander, seed: 32), bar = light == .night ? Hue.white.mixed(0x36428A, 0.42) : light == .evening ? Hue.white.mixed(0xE8946A, 0.2) : Hue.white
        if w > 110 { still.tube([(w / 2, -2), (w / 2, h + 2)], 6.5, bar, line: 0.6) }
        still.tube([(-2, h * 0.27), (w + 2, h * 0.27)], 5, bar, line: 0.6)
        still.outline(glass, 0.9)
    }

    /// Grown-ups stand on the floor behind the sill. Cats and babies sit on it.
    private func crowd(_ who: [Homebody], _ w: CGFloat, _ h: CGFloat, _ t: CGFloat, shadows: Bool) {
        let s = min(h / 134, w / (who.count == 1 ? 84 : w < 130 ? 152 : 128)), places: [CGFloat] = who.count == 1 ? [w > 110 ? 0.34 : 0.5] : who.count == 2 ? [0.27, 0.73] : [0.22, 0.78, 0.5]
        for (i, body) in who.prefix(3).enumerated() {
            let x = w * places[i], at = (t + CGFloat(i) * 0.37).truncatingRemainder(dividingBy: 1)
            func draw() {
                switch body {
                case let .person(look, act): moved(x - 75 * s, h + (look.build == .baby ? 4 : 25 * s) - 180 * s, scale: s) { person(look, act, at) }
                case let .cat(look, act): moved(x - 60 * s * 0.92, h + 2 - 100 * s * 0.92, scale: s * 0.92) { cat(look, act, at) }
                }
            }
            // Shadows that overlap get darker, so two heads stay two heads.
            if shadows { shadowed(Tone(0x87492B, 0.56), draw) } else { draw() }
        }
    }

    /// Tied back by day, drawn when the lamps are on.
    private func curtains(_ f: Fabric, _ w: CGFloat, _ h: CGFloat, lit: Bool) {
        for right in [false, true] {
            let m: (CGFloat) -> CGFloat = { right ? w - $0 : $0 }
            if lit {
                // Narrow windows have no bar in the middle that would hide a gap.
                let middle = w * 0.5 + (w > 110 ? 0 : 7), p = blob([(m(-4), -4), (m(middle - 3), -4), (m(middle - 7), h * 0.5), (m(middle - 2), h + 6), (m(-4), h + 6)], tension: 0.3), tone = f.base.mixed(0xFFE3A0, 0.45)
                paint(p, tone.alpha(0.34))
                clipped(p) {
                    c.saveGState()
                    c.setAlpha(0.3)
                    c.beginTransparencyLayer(auxiliaryInfo: nil)
                    weave(p.boundingBoxOfPath, f, scale: 1.7)
                    c.endTransparencyLayer()
                    c.restoreGState()
                }
                for k in 1..<5 { let x = w * 0.5 * CGFloat(k) / 5; line([(m(x), 0), (m(x + 3), h * 0.5), (m(x - 1), h)], 0.8, tone.deep.alpha(0.3)) }
                line([(m(middle - 3), 0), (m(middle - 7), h * 0.5), (m(middle - 2), h)], 0.7, tone.deep.alpha(0.6))
            } else {
                cloth(blob([(m(-5), -5), (m(w * 0.27), -5), (m(w * 0.2), h * 0.36), (m(w * 0.08), h * 0.62), (m(w * 0.12), h + 6), (m(-5), h + 6)], tension: 0.5), f, scale: 1.4, shade: 0.1, line: 0.8)
                for k in [0.1, 0.18] as [CGFloat] { line([(m(w * k), 0), (m(w * k * 0.8), h * 0.34), (m(w * 0.06), h * 0.6)], 0.5, f.base.deep.alpha(0.7)) }
            }
        }
    }

    // MARK: The pieces that hang on it

    /// The leaf alone, hinges on the left. (0, 0) is its top left corner.
    private func frontDoor(_ look: Front.Look, _ light: Daylight) {
        let w = FrontPlan.doorSize.width, h = FrontPlan.doorSize.height, t = look.tone, lit = light != .day
        func panel(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat) { shape(box(x, y, a, b, 4), t.light.mixed(t, 0.55), shade: 0.08, line: 0.7) }
        var glass: [CGPath] = [], bars: [[(CGFloat, CGFloat)]] = []
        shape(doorPath(look.shape, 0, 0), t, shade: 0.05)
        switch look.shape {
        case 1:
            for (x, a) in [(14, 36), (58, 36)] as [(CGFloat, CGFloat)] { glass.append(box(x, 16, a, 50, 3)); panel(x, 78, a, 48); panel(x, 138, a, 58) }
        case 2:
            glass = [box(16, 16, w - 32, 70, 3)]; bars = [[(w / 2, 16), (w / 2, 86)], [(16, 50), (w - 16, 50)]]
            line([(0, 104), (w, 105)], 1.4); wood(box(-3, 107, w + 6, 11, 3), t.light.mixed(t, 0.3), grain: 0)
            panel(14, 128, w - 28, 70); line([(16, 196), (w - 16, 130)], 1.1, t.deep); line([(16, 130), (w - 16, 196)], 1.1, t.deep)
        case 3:
            for x in stride(from: w / 5, to: w - 4, by: w / 5) { line([(x, 8), (x + 0.6, h - 2)], 0.7, t.deep) }
            for y in [52, 158] as [CGFloat] { shape(blob([(0, y - 5), (w * 0.62, y - 4), (w * 0.72, y), (w * 0.62, y + 4), (0, y + 5)], tension: 0.3), Hue.iron, shade: 0.1, line: 0.8); for x in [12, 40, 64] as [CGFloat] { dot(x, y, 1.8, Hue.slate.light) } }
            glass = [blob([(w / 2, 108), (w / 2 - 17, 90), (w / 2 - 15, 76), (w / 2 - 6, 74), (w / 2, 82), (w / 2 + 6, 74), (w / 2 + 15, 76), (w / 2 + 17, 90)], tension: 0.7)]
        case 4:
            for row in 0..<4 { for x in [13, 57] as [CGFloat] { glass.append(box(x, 14 + CGFloat(row) * 38, 38, 32, 2)) } }
            panel(13, 168, w - 26, 34)
        default:
            glass = [oval(w / 2, 64, 26, 26)]; bars = [[(w / 2, 38), (w / 2, 90)], [(w / 2 - 26, 64), (w / 2 + 26, 64)]]
            for x in [14, 58] as [CGFloat] { panel(x, 106, 36, 92) }
        }
        dusk(light, h)
        for g in glass {
            wash(g, lit ? 0xFFEFBE : 0xBFDCE2, lit ? 0xF7BF6E : 0xE4EDE0)
            outline(g, 1)
        }
        for b in bars { line(b, 1.1) }
        let knob: CGFloat = look.shape == 2 ? 140 : 124
        shape(oval(w - 15, knob, 6.5, 6.5), Hue.brass, shade: 0.2)
        dot(w - 17, knob - 2, 1.6, Hue.white)
    }

    /// The left one of a pair.
    private func shutter(_ look: Front.Look, _ r: CGRect) {
        let t = look.tone
        shape(box(r.minX, r.minY, r.width, r.height, 3), t, shade: 0.1) {
            switch look.shape {
            case 0:
                let side = min(6, r.width * 0.14)
                for y in [8, r.height * 0.52] {
                    let part = CGRect(x: r.minX + side, y: r.minY + y, width: r.width - side * 2, height: r.height * 0.42)
                    paint(box(part.minX, part.minY, part.width, part.height, 2), t.shade)
                    for y in stride(from: part.minY + 2, to: part.maxY - 4, by: 9) { shape(box(part.minX, y, part.width, 6.5, 2), t.light.mixed(t, 0.4), shade: 0, line: 0.45) }
                }
            default:
                for k in 1..<3 { let x = r.minX + r.width * CGFloat(k) / 3; line([(x, r.minY), (x, r.maxY)], 0.6, t.deep) }
            }
        }
        let x = r.midX
        switch look.shape {
        case 1:
            tube([(r.minX + 6, r.maxY - r.height * 0.18), (r.maxX - 6, r.minY + r.height * 0.18)], 6, t.light.mixed(t, 0.5), line: 0.6)
            for y in [0.14, 0.86] as [CGFloat] { wood(box(r.minX + 2, r.minY + r.height * y - 5, r.width - 4, 10, 2), t.light.mixed(t, 0.5), grain: 0) }
        case 2:
            for y in [0.1, 0.9] as [CGFloat] { wood(box(r.minX + 2, r.minY + r.height * y - 4, r.width - 4, 8, 2), t.light.mixed(t, 0.5), grain: 0) }
            // Painted on rather than cut out when the wood is dark.
            let y = r.minY + r.height * 0.32, k = r.width / 40, heart = t.r + t.g + t.b < 1.35 ? t.light.mixed(Hue.cream, 0.5) : t.deep.mixed(Hue.walnut, 0.4)
            shape(blob([(x, y + 13 * k), (x - 13 * k, y), (x - 11 * k, y - 10 * k), (x - 4 * k, y - 11 * k), (x, y - 5 * k), (x + 4 * k, y - 11 * k), (x + 11 * k, y - 10 * k), (x + 13 * k, y)], tension: 0.7), heart, shade: 0, line: 0.7)
        case 3:
            outline(box(r.minX + 5, r.minY + 6, r.width - 10, r.height - 12, 3), 0.6, t.light)
            line([(x, r.maxY - 16), (x + 3, r.midY), (x, r.minY + 30)], 1, Hue.moss)
            for (k, y) in [0.72, 0.6, 0.46].enumerated() { leafAt(x, r.minY + r.height * y, k.isMultiple(of: 2) ? -38 : 218, 13, Hue.leaf) }
            flower(x, r.minY + r.height * 0.24, 10, Hue.honey, petals: 6, heart: Hue.brick)
            flower(x + 1, r.minY + r.height * 0.84, 8, Hue.cream, petals: 6)
        default: break
        }
    }

    /// Plants up to y = 50, the box below. Canvas `w` × 84.
    private func flowerBox(_ look: Front.Look, _ w: CGFloat, _ season: Season) {
        let n = max(3, Int((w - 40) / 20)), step = (w - 44) / CGFloat(n - 1)
        for x in [w * 0.2, w * 0.8] { wood(poly([(x - 4, 70), (x + 4, 70), (x + 4, 82), (x - 2, 82)]), Hue.white, grain: 0) }
        for i in 0..<n {
            let x = 22 + CGFloat(i) * step, up = CGFloat(i * 5 % 3) * 5
            switch look.shape {
            case 1:
                line([(x, 54), (x + 1, 26 + up)], 1, Hue.moss); leafAt(x, 50, i.isMultiple(of: 2) ? -50 : -130, 13)
                flower(x, 25 + up, 11, Hue.white, petals: 9)
            case 2:
                line([(x, 54), (x, 30 + up)], 1, Hue.moss)
                for a in [-30, -80, -150] as [CGFloat] { leafAt(x, 52, a, 14, Hue.moss) }
                let t: Tone = i.isMultiple(of: 2) ? 0xE39440 : 0xC96A35, y = 27 + up
                shape(blob((0..<14).map { k in let a = CGFloat(k) / 14 * 2 * .pi, r: CGFloat = k.isMultiple(of: 2) ? 11.5 : 9.5; return (x + cos(a) * r, y + sin(a) * r * 0.92) }, tension: 0.9), t, shade: 0.12, line: 0.7)
                shape(blob((0..<10).map { k in let a = CGFloat(k) / 10 * 2 * .pi, r: CGFloat = k.isMultiple(of: 2) ? 6 : 4.4; return (x + cos(a) * r, y + sin(a) * r) }, tension: 0.9), Hue.honey, shade: 0, line: 0.45)
            case 3:
                for d in [-5, 0, 6] as [CGFloat] {
                    let top = 14 + up + abs(d) * 1.2
                    line([(x + d * 0.5, 54), (x + d, top + 16)], 0.8, Hue.sage.shade)
                    for k in 0..<5 { paint(oval(x + d + (k.isMultiple(of: 2) ? 1.2 : -1.2), top + CGFloat(k) * 4.4, 2.9, 3), k.isMultiple(of: 2) ? Hue.lilac.mixed(Hue.plum, 0.35) : Hue.lilac) }
                }
                leafAt(x, 53, -70, 12, Hue.sage)
            case 4:
                for a in [-150, -90, -30] as [CGFloat] { leafAt(x, 44, a, 17, i.isMultiple(of: 2) ? Hue.leaf : Hue.moss) }
                if i.isMultiple(of: 2) { flower(x, 30 + up, 6.5, Hue.white, petals: 5) }
            default:
                for (dx, dy) in [(-8, 0), (8, 1), (0, -6)] as [(CGFloat, CGFloat)] { shape(oval(x + dx, 47 + dy, 9, 8), i.isMultiple(of: 2) ? Hue.leaf : Hue.moss, shade: 0.12, line: 0.6) }
                let t = i.isMultiple(of: 3) ? Hue.rose : i % 3 == 1 ? Hue.terracotta : Hue.raspberry
                line([(x, 46), (x, 28 + up)], 0.8, Hue.moss)
                for (dx, dy) in [(-6, 3), (6, 3), (-4, -4), (5, -4), (0, 0)] as [(CGFloat, CGFloat)] { shape(oval(x + dx, 24 + up + dy, 5, 4.8), t, shade: 0, line: 0.5) }
            }
        }
        wood(box(10, 50, w - 20, 24, 4), look.tone, grain: 1)
        if look.shape == 4 { for i in stride(from: 0, to: n, by: 1) { let x = 28 + CGFloat(i) * step * 0.94, y = 58 + CGFloat(i * 3 % 4) * 4; line([(x, 46), (x + 2, y - 6)], 0.7, Hue.moss); berry(x + 2, y, 6) } }
        if season == .winter { snow(12, w * 0.4, 50, 8); snow(w * 0.56, w - 12, 50, 7) }
    }

    /// Its light is at the middle of the canvas, 68 × 88.
    private func frontLamp(_ look: Front.Look, _ season: Season, _ light: Daylight) {
        let t = look.tone, lit = light != .day, glass: Tone = lit ? 0xFFE79C : 0xEFF1E4
        func fade() {
            if season == .winter, look.shape != 1 { snow(16, 52, look.shape == 2 ? 24 : 18, 5) }
            dusk(light, 88)
        }
        switch look.shape {
        case 1:
            shape(oval(34, 80, 11, 5), t, shade: 0.1); tube([(34, 80), (34, 66)], 6, t, line: 0.8)
            shape(box(24, 60, 20, 7, 3), t, shade: 0.1); fade()
            shape(oval(34, 42, 20, 20), glass, shade: lit ? 0 : 0.1)
            paint(oval(27, 35, 4, 6), Hue.white.alpha(0.9))
        case 2:
            line([(34, 2), (34, 16)], 1); fade()
            let paper = lit ? t.mixed(0xFFDC7A, 0.62) : t
            shape(poly((0..<14).map { i in let a = CGFloat(i) * .pi / 7 - .pi / 2, r: CGFloat = i.isMultiple(of: 2) ? 30 : 14; return (34 + cos(a) * r, 46 + sin(a) * r) }), paper, shade: lit ? 0 : 0.08)
            for i in 0..<7 { let a = CGFloat(i) * 2 * .pi / 7 - .pi / 2; line([(34, 46), (34 + cos(a) * 29, 46 + sin(a) * 29)], 0.5, paper.deep.alpha(0.8)) }
        default:
            line([(34, 2), (34, 14)], 1.6, t); shape(oval(34, 12, 4, 4), t, shade: 0)
            shape(poly([(13, 28), (25, 16), (43, 16), (55, 28)]), t, shade: 0.08)
            shape(box(17, 64, 34, 8, 2), t, shade: 0.1); fade()
            shape(poly([(19, 28), (49, 28), (46, 64), (22, 64)]), glass, shade: 0)
            if lit { flame(34, 50, 0.85) } else { shape(box(30, 50, 8, 14, 1), Hue.cream, shade: 0.1, line: 0.6) }
            line([(34, 28), (34, 42)], 0.5); line([(27, 28), (28, 64)], 0.7); line([(41, 28), (40, 64)], 0.7)
        }
    }

    /// As wide as the name needs it to be. Without a name it's small and waits.
    private func namePlate(_ name: String, _ w: CGFloat, _ season: Season, _ light: Daylight) {
        let size = lettering(name, 30, within: w - 40), board = max(112, size.width + 40), x = (w - board) / 2
        for k in [x + 18, x + board - 18] { line([(k, 0), (k, 8)], 1, Hue.iron) }
        shape(box(x + 2, 5, board - 4, 39, 9), Hue.white, shade: 0.06)
        outline(box(x + 7, 10, board - 14, 29, 5), 0.5, Hue.brass.shade)
        for k in [x + 13, x + board - 13] { dot(k, 24.5, 2.1, Hue.brass.shade) }
        if season == .winter { snow(x + 10, x + board - 10, 6, 5) }
        dusk(light, 48, 0.5)
        draw(size.line, w / 2, 24.5 + size.height * 0.35, Hue.ink)
    }

    private struct Lettering { let line: CTLine, width: CGFloat, height: CGFloat }

    /// Words in the game's own letters, smaller if they wouldn't fit.
    private func lettering(_ text: String, _ size: CGFloat, within limit: CGFloat) -> Lettering {
        func set(_ size: CGFloat) -> Lettering {
            let heavy = CTFontDescriptorCreateWithAttributes([kCTFontVariationAttribute: [2_003_265_652: 760]] as CFDictionary) // 'wght'
            let font = CTFontCreateCopyWithAttributes(CTFontCreateWithName("ShantellSans-Light" as CFString, size, nil), size, nil, heavy)
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.init(kCTFontAttributeName as String): font, .init(kCTForegroundColorFromContextAttributeName as String): true]))
            return Lettering(line: line, width: CTLineGetTypographicBounds(line, nil, nil, nil), height: size)
        }
        let full = set(size)
        return full.width <= limit ? full : set(size * limit / full.width)
    }

    private func draw(_ line: CTLine, _ x: CGFloat, _ y: CGFloat, _ tone: Tone) {
        c.saveGState()
        c.setFillColor(tone.cg)
        c.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        c.textPosition = CGPoint(x: x - CTLineGetTypographicBounds(line, nil, nil, nil) / 2, y: y)
        CTLineDraw(line, c)
        c.restoreGState()
    }

    // MARK: The yard

    private func yard(_ stage: Int, _ season: Season, _ light: Daylight) {
        let f = FrontArt.yardFrame, x = FrontPlan(stage: stage).door.x, right: CGFloat = stage > 0 ? 800 : 400, lawn = Place.lawn(season, .day)
        moved(-f.minX, -f.minY) {
            // The house stands between old trees. Their trunks are behind it.
            for (tx, ty, k) in [(8, 120, 1), (right - 4, 96, 1.1)] + (stage == 1 ? [(176, -150, 1.15), (566, -128, 1)] : stage == 2 ? [(640, -126, 1.1)] : []) as [(CGFloat, CGFloat, CGFloat)] {
                if season == .winter { fir(tx, ty + 330, 560 * k) } else { crown(tx, ty, k, season) }
            }
            if stage < 4 {
                let path: Tone = season == .winter ? 0xE2DED5 : 0xE5CFA8
                shape(blob([(x - 46, 456), (x + 46, 456), (x + 52, 540), (x + 92, 660), (x + 160, 800), (x + 206, 980), (x + 226, 1330), (x + 20, 1330), (x + 26, 1010), (x - 14, 820), (x - 52, 660), (x - 56, 540)], tension: 0.6), path, shade: 0, line: 0.5)
                for (dx, y, r) in [(0, 496, 23), (-3, 548, 24), (10, 602, 26), (32, 664, 28), (62, 736, 30), (94, 816, 33), (112, 904, 35), (122, 1000, 38), (126, 1104, 40), (124, 1214, 42)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x + dx, y, r, r * 0.42), season == .winter ? 0xF3F0EA : 0xF1E2C2) }
                for i in 0..<70 {
                    let tx = -280 + CGFloat((i * 223 + 61) % 1360), ty = 480 + CGFloat((i * 137 + 29) % 640)
                    if abs(tx - x - (ty - 480) * 0.2) < 96 { continue }
                    for d in [-7, 0, 8] as [CGFloat] { line([(tx + d, ty), (tx + d * 1.5, ty - 18)], 0.5, lawn.deep.alpha(0.55)) }
                    if season == .spring || season == .summer, i.isMultiple(of: 3) { flower(tx + 26, ty - 6, 11, [Hue.white, Hue.blush, Hue.sunshine][i / 3 % 3], petals: 5) }
                    if season == .autumn, i.isMultiple(of: 2) { leafAt(tx + 22, ty, CGFloat(i * 40), 21, i.isMultiple(of: 4) ? 0xC9743F : 0xE3B45C) }
                }
            }
            moved(f.minX, f.minY) { dusk(light, f.height) }
            // Lamplight on the ground in front of the door.
            if light != .day {
                c.saveGState()
                c.translateBy(x: 0, y: 490)
                c.scaleBy(x: 1, y: 0.42)
                glow(x, 0, 230, 0xFFCF7E, light == .night ? 0.6 : 0.4)
                c.restoreGState()
            }
        }
    }

    /// The top of a big tree.
    private func crown(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ season: Season) {
        let leaf: Tone = switch season { case .spring: 0xB5CE8C; case .summer: 0x8FAB73; default: 0xDB9A55 }
        moved(x, y, scale: k) {
            for (i, at) in [(-96, 6), (92, -2), (-52, -50), (50, -58), (0, -84), (-48, 34), (52, 38), (0, -8)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat)]> {
                bush(at.0, at.1, [1.7, 1.75, 1.8, 1.85, 1.6, 1.6, 1.65, 1.9][i], i.isMultiple(of: 3) ? leaf.mixed(leaf.light, 0.35) : leaf) {
                    guard season != .autumn else { return }
                    for (dx, dy) in [(-30, -14), (12, -30), (28, 10), (-8, 14)] as [(CGFloat, CGFloat)] { season == .spring ? flower(at.0 + dx, at.1 + dy, 7, Hue.blush, petals: 5) : berry(at.0 + dx, at.1 + dy, 4.5) }
                }
            }
        }
    }

    private func fir(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat) {
        for k in 0..<5 {
            let f = CGFloat(k) / 5, low = y - h * 0.12 - h * 0.16 * CGFloat(k), w = h * 0.3 * (1 - f * 0.8)
            let edge = (0...6).map { i in (x + w - CGFloat(i) / 3 * w, low + (i.isMultiple(of: 2) ? 8 : -6)) }
            shape(poly([(x - w * 0.16, low - h * 0.24), (x + w * 0.16, low - h * 0.24)] + edge), k.isMultiple(of: 2) ? 0x6F8F78 : 0x7C9B83, shade: 0.06)
            snow(x - w * 0.8, x + w * 0.8, low - 12, 16)
        }
    }

    // MARK: For the panel

    private func sample(_ part: Front.Part, _ look: Front.Look) {
        let card = box(5, 14, 90, 98, 13)
        func window(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            shape(box(x - 4, y - 4, w + 8, h + 8, 3), Hue.white, shade: 0); wash(box(x, y, w, h, 1), 0xBFDCE2, 0xE4EDE0); outline(box(x, y, w, h, 1), 0.7)
            line([(x + w / 2, y), (x + w / 2, y + h)], 1.2, Hue.white); line([(x, y + h * 0.3), (x + w, y + h * 0.3)], 1.2, Hue.white)
        }
        switch part {
        case .roof: covering(card, look)
        case .walls:
            shape(card, look.tone, shade: 0.04) {
                walling(CGRect(x: 5, y: 14, width: 90, height: 188), look, band: look.tone.deep)
                if look.shape == 3 { garland(50, 60, 0.66) }
                if look.shape == 1 || look.shape == 3 { paint(box(5, 94, 90, 20, 0), look.tone.deep); line([(5, 94), (95, 94)], 0.7) }
            }
        case .door: moved(5.6, 4, scale: 0.55) { frontDoor(look, .day) }
        case .shutters:
            window(35, 18, 30, 88)
            guard look.shape != Front.Look.none else { return }
            for flip in [false, true] { moved(flip ? 100 : 0, 0, flip: flip) { shutter(look, CGRect(x: 2, y: 13, width: 27, height: 98)) } }
        case .boxes:
            window(22, 18, 56, 66)
            if look.shape != Front.Look.none { moved(0, 58, scale: 0.74) { flowerBox(look, 135, .summer) } }
        case .lamp:
            // Lit, because that's when it matters. In a layer, so dusk falls on nothing else.
            c.beginTransparencyLayer(auxiliaryInfo: nil)
            moved(6, 6, scale: 1.3) { frontLamp(look, .summer, .evening) }
            c.endTransparencyLayer()
            glow(50, 64, 50, 0xFFD27A, 0.5)
        }
    }

    /// Her own house, small enough for a button.
    private func littleHouse(_ front: Front) {
        shape(box(62, 12, 13, 26, 2), Hue.brick)
        shape(box(18, 44, 64, 45, 4), front[.walls].tone)
        for x in [25, 62] as [CGFloat] { shape(box(x, 56, 13, 14, 2), 0xFFE39A, shade: 0, line: 0.8) }
        shape(poly([(6, 48), (26, 18), (74, 18), (94, 48)]), straw(front[.roof]), shade: 0.1)
        shape(blob([(42, 89), (42, 68), (50, 60), (58, 68), (58, 89)], tension: 0.5), front[.door].tone)
    }
}

private extension Hue { static let raspberry: Tone = 0xC8717A }
