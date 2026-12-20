import CoreGraphics
import CoreText
import Foundation
import HearthInk
import HearthPuppet
import SonechkoArt

/// The closed house as a phone shows it.
/// `words`: day, evening or night, a season, `roof=2.10` (shape and paint) for every part, `name=The_Lemon_House`, `screen=375x667`, `open` for a wide open door.
@MainActor func writeFront(stage: Int, _ words: [String], to path: String) {
    useGameLetters()
    var front = Front(), light = Daylight.day, season = [Season.spring, .summer, .autumn, .winter, .spring][stage], screen = CGSize(width: 402, height: 874)
    for word in words {
        let pair = word.split(separator: "=", maxSplits: 1).map(String.init), numbers = pair.last!.split(whereSeparator: { $0 == "." || $0 == "x" }).compactMap { Int($0) }
        switch pair[0] {
        case "day": light = .day
        case "evening": light = .evening
        case "night": light = .night
        case "spring": season = .spring
        case "summer": season = .summer
        case "autumn": season = .autumn
        case "winter": season = .winter
        case "name": front.rename(pair.last!.replacingOccurrences(of: "_", with: " "))
        case "screen": screen = CGSize(width: numbers[0], height: numbers[1])
        default: if let part = Front.Part(rawValue: pair[0]), numbers.count == 2 { front[part] = Front.Look(numbers[0] == 9 ? Front.Look.none : numbers[0], numbers[1]) }
        }
    }
    let plan = FrontPlan(stage: stage), view = plan.view(on: screen)
    let image = Raster.image(screen, scale: 3, grain: 0) { c in
        c.scaleBy(x: 1 / view.scale, y: 1 / view.scale)
        c.translateBy(x: screen.width / 2 * view.scale - view.centre.x, y: screen.height / 2 * view.scale - view.centre.y)
        drawFront(c, plan, front, season, light, isOpen: words.contains("open"), unit: 3 / view.scale)
    }
    save(image, to: path)
}

/// Puts the pieces together the way the app does.
@MainActor private func drawFront(_ c: CGContext, _ plan: FrontPlan, _ front: Front, _ season: Season, _ light: Daylight, isOpen: Bool, unit: CGFloat) {
    func put(_ s: Sprite, _ r: CGRect) { put(s.image(width: r.width, scale: unit), r) }
    func put(_ image: CGImage?, _ r: CGRect) {
        guard let image else { return }
        c.saveGState()
        c.translateBy(x: r.minX, y: r.maxY)
        c.scaleBy(x: 1, y: -1)
        c.draw(image, in: CGRect(origin: .zero, size: r.size))
        c.restoreGState()
    }
    let sky = plan.sky(light), d = 400 * sky.scale
    put(.outdoors(season, light), CGRect(x: -650, y: -1335, width: 2100, height: 2550))
    put(.front(.sky(light)), CGRect(x: sky.at.x - d / 2, y: sky.at.y - d / 2, width: d, height: d))
    put(.front(.yard(stage: plan.stage, season, light)), plan.yard)
    put(.house(front, stage: plan.stage, season, light), Place.houseFrame)
    if plan.stage == 4 {
        put(.garden(season, light, stage: 9), CGRect(origin: Place.origin(4), size: Place.size(4)))
        for f in Furnishing.all.filter({ $0.room == 4 }).sorted(by: { $0.y < $1.y }) { put(.furniture(f.project, f.offers[0], 0), CGRect(x: f.x - f.canvas.width / 2, y: 452 + f.y - f.canvas.height + f.bleed, width: f.canvas.width, height: f.canvas.height)) }
    }
    let inside = [Inside(wall: Wall.first(in: 0).paper.fabric.base, curtains: Cloth(.dots, 10)), Inside(wall: 0xE2E6C6), Inside(wall: 0xF6D5C8), Inside(wall: 0xDFD6DF)]
    put(.front(.wall(front, stage: plan.stage, season, light)), plan.frame)
    for (w, who) in zip(plan.windows, company(plan.stage)) {
        let g = w.glass
        func pane(_ layer: FrontArt.Layer) { put(.front(.pane(width: Int(g.width), height: Int(g.height), inside[w.room], light, layer)), w.pane) }
        pane(.room)
        for (i, one) in who.enumerated() {
            let seat = FrontPlan.stand(i, of: who.count, in: g), isCat = one is CatLife, u = seat.unit * (isCat ? FrontPlan.cat : 1)
            c.beginTransparencyLayer(auxiliaryInfo: nil)
            put(Portrait.image(one, box: CGRect(x: -seat.x / u, y: isCat ? 2 : FrontPlan.sill, width: g.width / u, height: g.height / u), width: g.width, scale: unit), g)
            if light != .day {
                c.setBlendMode(.sourceIn)
                c.setFillColor(FrontPlan.shadow(i).cg)
                c.fill(g)
            }
            c.endTransparencyLayer()
        }
        pane(.curtains)
    }
    for p in plan.pieces(front, season, light) where !(isOpen && p.part == .door) { put(.front(p.art), p.frame) }
    put(.front(.plate(front.name, width: Int(plan.plate.width), season, light)), plan.plate)
    let post = CGSize(width: 62, height: 93)
    if plan.stage < 4 { put(.ornament(.postbox(mail: false)), CGRect(x: plan.door.x + 90 - 31, y: 552 - 93, width: post.width, height: post.height)) }
}

/// Who lives there by then, one window after another.
private func company(_ stage: Int) -> [[Puppet]] {
    func person(_ look: PersonLook, _ act: PersonAct, _ heading: Float = 0) -> Puppet {
        let one = PersonLife(look)
        one.settle(at: .zero, heading: heading, act)
        for _ in 0..<40 { _ = one.live(1 / 60) }
        return one
    }
    let a = person(family[0].0, .wave), b = person(family[1].0, .tea, 14), gran = person(family[2].0, .idle, -12), child = person(PersonLook(build: .child, skin: 2, hair: 5, hairColor: 3, outfit: 2, color: 5), .cheer), cat = CatLife(CatLook())
    cat.settle(at: .zero, heading: -25)
    return switch stage {
    case 0: [[a, b]]
    case 1: [[a, b], [cat]]
    case 2: [[b, cat], [gran], [a]]
    default: [[b], [cat], [a, child], [], [gran]]
    }
}

/// Every shape of every part, in a few colours.
func frontSamples() -> [(String, CGSize, (CGContext) -> Void)] {
    useGameLetters()
    return Front.Part.allCases.flatMap { part in
        (part.isOptional ? [Front.Look.none] : []) .map { sheetEntry(.front(.sample(part, Front.Look($0, 3)))) }
            + part.shapes.indices.map { sheetEntry(.front(.sample(part, Front.Look($0, [19, 0, 22, 30, 17, 13][($0 + Front.Part.allCases.firstIndex(of: part)!) % 6])))) }
    } + [sheetEntry(.front(.icon(Front())))]
}

private func useGameLetters() {
    let font = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../../app/Sonechko/Resources/Fonts/ShantellSans.ttf").standardized
    CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
}
