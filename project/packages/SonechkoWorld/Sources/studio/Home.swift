import CoreGraphics
import Foundation
import HearthInk
import ImageIO
import SonechkoArt
import SonechkoContent
import UniformTypeIdentifiers

let family: [(PersonLook, CGFloat)] = [
    (PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1), 1), (PersonLook(skin: 2, hair: 0, hairColor: 0, outfit: 0, color: 2), 1),
    (PersonLook(build: .elder, skin: 1, hair: 3, hairColor: 5, outfit: 3, color: 4, glasses: true), 1), (PersonLook(build: .baby, skin: 2, hairColor: 2, color: 0), 1),
]

/// Composes rooms the way the app does, to check the layout without running it.
func writeHome(_ what: String, done: Int, style: Int, withThings: Bool = false, to path: String) {
    func place(_ c: CGContext, _ s: Sprite, _ x: CGFloat, _ y: CGFloat, scale: CGFloat = 1) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.scaleBy(x: scale, y: scale)
        // In the app every picture is an image of its own. Here a layer keeps its light off the others.
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        s.draw(in: c)
        c.endTransparencyLayer()
        c.restoreGState()
    }
    func yard(_ c: CGContext, _ stage: Int, _ season: Season, _ light: Daylight) {
        let plan = FrontPlan(stage: stage), sky = plan.sky(light)
        place(c, .front(.sky(light)), sky.at.x - 200 * sky.scale, sky.at.y - 200 * sky.scale, scale: sky.scale)
        place(c, .front(.yard(stage: stage, season, light)), plan.yard.minX, plan.yard.minY)
    }
    func furnished(_ c: CGContext, _ r: Int, people: Bool = true) {
        let season = Season.winter, light = Daylight.day
        let order = Array(World.book.chapters[r].projects.prefix(done)).map(\.id.rawValue)
        if r == 4 { place(c, .garden(season, light, stage: done), 0, 0) } else { place(c, .room(r, r == 2 && done > 0 ? Wall(Furnishing.byProject["wallpaper"]!.offers[style]) : .first(in: r), .first, season, light), 0, 0) }
        if r < 4, done < 9 { place(c, .shabby(r, stage: done), 0, 0) }
        var things: [(CGFloat, Int, (CGContext) -> Void)] = []
        var who = 0
        for f in Furnishing.all where f.room == r && order.contains(f.project) && f.project != "wallpaper" {
            let z = f.layer == .wall ? -2000 + f.y : f.layer == .floor ? -1000 : f.layer == .hanging ? 2000 : f.y
            let bare = withThings ? Perch.all.filter { $0.project == f.project }.compactMap(\.prop).reduce(0) { $0 | 1 << $1 } : 0
            things.append((z, 0, { place($0, .furniture(f.project, f.offers[style], 0, bare: bare), f.x - f.canvas.width / 2, f.y - f.canvas.height + f.bleed) }))
            if people, who < family.count - 1, let seat = f.seats.first, let act = seat.act {
                let (look, k) = family[who], size: CGFloat = 0.74 * k
                things.append((z + (seat.inFront ? 1 : -1), 0, { place($0, .person(look, act, 1), seat.x - 75 * size, seat.y - 180 * size, scale: size) }))
                if act == .sleep, Furnishing.covers.contains(f.project) { things.append((z + 1.5, 0, { place($0, .furniture(f.project + "+", f.offers[style], 0), f.x - f.canvas.width / 2, f.y - f.canvas.height + f.bleed) })) }
                if who == 0, f.seats.count > 1, let cat = f.seats[1].catAct { things.append((z + 2, 0, { place($0, .cat(CatLook(), cat, 1), f.seats[1].x - 32, f.seats[1].y - 54, scale: 0.55) })) }
                who += 1
            }
        }
        if withThings {
            // Every place in use, to see whether things really stand on their shelves.
            let goods = World.book.goods.flatMap { World.book.chains[$0]!.items }
            for (i, perch) in Perch.all.enumerated() where perch.room == r && (perch.project.map(order.contains) ?? true) {
                let fits = goods.filter { AtHome.fate($0) == (perch.kind == .top ? .top : perch.kind == .floor ? .floor : .hang) && AtHome.width($0) <= perch.width * 1.15 }
                guard let item = fits.isEmpty ? nil : fits[(i * 7) % fits.count] else { continue }
                let w = min(perch.width, AtHome.width(item)), owner = perch.project.flatMap { Furnishing.byProject[$0] }
                let z = perch.kind == .hang ? 2001 : owner.map { $0.layer == .wall ? -1500 + perch.x * 0.001 : $0.y + 0.5 } ?? (perch.kind == .top ? -1600 : perch.y)
                things.append((z, 0, { place($0, .item(item.rawValue), perch.x - w / 2, perch.kind == .hang ? perch.y : perch.y - w * 0.94, scale: w / 100) }))
            }
        }
        for t in things.sorted(by: { $0.0 < $1.0 }) { t.2(c) }
    }
    let image: CGImage?
    if what == "all" {
        let f = CGRect(x: -300, y: -820, width: 1400, height: 1760)
        image = Raster.image(f.size, scale: 0.9) { c in
            place(c, .outdoors(.winter, .day), 0, 30)
            c.translateBy(x: -f.minX, y: -f.minY)
            yard(c, 4, .winter, .day)
            place(c, .house(Front(), stage: 4, .winter, .day), Place.houseFrame.minX, Place.houseFrame.minY)
            for r in 0..<5 { let o = Place.origin(r); c.saveGState(); c.translateBy(x: o.x, y: o.y); furnished(c, r); c.restoreGState() }
            place(c, .beams(stage: 4), Place.houseFrame.minX, Place.houseFrame.minY)
        }
    } else if what.hasPrefix("stage") {
        let stage = Int(what.dropFirst(5)) ?? 0, f = CGRect(x: -300, y: -820, width: 1400, height: 1760)
        image = Raster.image(f.size, scale: 0.6) { c in
            place(c, .outdoors(Season.allCases[stage % 4], Daylight.allCases[stage % 3]), 0, 30)
            c.translateBy(x: -f.minX, y: -f.minY)
            yard(c, stage, Season.allCases[stage % 4], Daylight.allCases[stage % 3])
            place(c, .house(Front(), stage: stage, Season.allCases[stage % 4], Daylight.allCases[stage % 3]), Place.houseFrame.minX, Place.houseFrame.minY)
            for r in 0...min(stage, 3) { let o = Place.origin(r); c.saveGState(); c.translateBy(x: o.x, y: o.y); furnished(c, r); c.restoreGState() }
            place(c, .beams(stage: stage), Place.houseFrame.minX, Place.houseFrame.minY)
        }
    } else {
        let r = Int(what) ?? 0, size = Place.size(r)
        image = Raster.image(size, scale: r == 4 ? 1.8 : 2.4) { furnished($0, r) }
    }
    guard let image, let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(out, image, nil)
    CGImageDestinationFinalize(out)
    print(path)
}
