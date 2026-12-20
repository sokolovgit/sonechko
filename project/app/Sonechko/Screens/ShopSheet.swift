import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SonechkoScore
import SwiftUI

struct ShopSheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var tab = 0
    var body: some View {
        Sheet(title: "Corner shop", icon: .shop, onClose: onClose) {
            VStack(spacing: 10) {
                Tabs(titles: ["Market", "Hug counter", "Paint & paper"], selection: $tab).padding(.horizontal, 14)
                HStack(spacing: 14) {
                    HStack(spacing: 3) { Art(.coins, 20); Text("\(store.state.coins)") }
                    HStack(spacing: 3) { Art(.gems, 20); Text("\(store.state.gems)") }
                }
                .font(.ui(16, 800)).foregroundStyle(Color.ink).contentTransition(.numericText())
                ScrollView {
                    Group {
                        switch tab {
                        case 0: MarketTab()
                        case 1: HugTab()
                        default: DecorTab()
                        }
                    }
                    .padding(.horizontal, 14).padding(.bottom, 40).padding(.top, 4)
                }
                .scrollIndicators(.hidden)
            }
            .onAppear { store.remoteControl = { tab = Int($0.last ?? "") ?? 0 } }
            .onChange(of: tab) { store.diary.event("open", ["market", "hugs", "decor"][tab]) }
        }
    }
}

private struct MarketTab: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        VStack(spacing: 14) {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                let left = max(0, store.book.balance.marketEvery - store.now.timeIntervalSince(store.state.marketDate))
                Text("New things in \(Duration.seconds(left).formatted(.time(pattern: .hourMinuteSecond)))").font(.ui(13, 600)).foregroundStyle(Color.soft).monospacedDigit()
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 12) {
                ForEach(Array(store.state.market.enumerated()), id: \.offset) { i, deal in
                    let sold = deal.left == 0
                    Button { store.send(.buyDeal(i)) } label: {
                        VStack(spacing: 4) {
                            Art(deal.item, 66).opacity(sold ? 0.3 : 1)
                            Text(store.book[deal.item].name).font(.ui(13, 600)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                            if sold { Text("Sold").font(.ui(14, 700)).foregroundStyle(Color.soft) } else { PriceTag(price: .coins(deal.coins), size: 15) }
                        }
                        .padding(8).frame(maxWidth: .infinity)
                        .paper(sold ? .linen : .paper, radius: 18, weight: 1.5, lift: sold ? 0 : 3)
                        .overlay(alignment: .topTrailing) { if deal.left > 1 { Text("×\(deal.left)").font(.ui(12, 800)).foregroundStyle(Color.soft).padding(7) } }
                        .overlay(alignment: .topLeading) { if store.engine.wanted.contains(deal.item), !sold { Art(.heart, 22).offset(x: -4, y: -6) } }
                    }
                    .buttonStyle(Squish()).disabled(sold)
                    .accessibilityLabel("\(store.book[deal.item].name), \(deal.coins) coins")
                }
            }
            Text("Bought things wait on the doorstep.").font(.note(19)).foregroundStyle(Color.soft)
        }
    }
}

/// Everything here is paid for in hugs and kitchen dances, owed to a real person.
private struct HugTab: View {
    @Environment(GameStore.self) private var store
    @State private var thanks: String?
    var body: some View {
        VStack(spacing: 12) {
            Text(thanks ?? "No coins here. This counter takes promises.").font(.note(21)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                .contentTransition(.opacity).frame(minHeight: 30)
            ForEach(store.book.offers) { offer in
                let left = offer.perDay - store.state.boughtToday[offer.id, default: 0]
                Button {
                    store.send(.buyOffer(offer.id))
                    guard left > 0, case let .promise(what) = offer.price else { return }
                    withAnimation { thanks = ["One \(what), noted. No refunds.", "Sold! That's one \(what).", "A pleasure. One \(what) on the tab.", "Wrapped with care. One \(what) owed."].randomElement() }
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 12) {
                            Art(icon(offer), 54)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(offer.title).font(.ui(17, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.75)
                                Text(offer.blurb).font(.ui(13, 500)).foregroundStyle(Color.soft).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            if left > 0, case let .promise(what) = offer.price {
                                VStack(spacing: 0) {
                                    Art(.hug, 24)
                                    Text("1 \(what)").font(.ui(12.5, 700)).foregroundStyle(Color.ink).multilineTextAlignment(.center).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(.horizontal, 6).padding(.vertical, 5).frame(width: 92).paper(Color(0xF6CFC6 as Tone), radius: 13, weight: 1.4, lift: 2)
                            } else {
                                Text("Tomorrow").font(.ui(13, 700)).foregroundStyle(Color.soft)
                            }
                        }
                        RewardStrip(reward: offer.reward, size: 19).padding(.leading, 66)
                    }
                    .padding(12).frame(maxWidth: .infinity).paper(left > 0 ? .paper : .linen, radius: 20, weight: 1.5, lift: left > 0 ? 3 : 0)
                    .overlay(alignment: .topLeading) { if offer.id == "massage" { Text("Best value!").font(.ui(12, 800)).foregroundStyle(Color.paper).padding(.horizontal, 8).padding(.vertical, 2).background(Capsule().fill(Color(Hue.terracotta))).rotationEffect(.degrees(-7)).offset(x: -5, y: -8) } }
                }
                .buttonStyle(Squish(depth: 0.98)).disabled(left <= 0)
            }
            Tab()
        }
    }

    private func icon(_ offer: Offer) -> Sprite {
        switch offer.id {
        case "hug": .item("sun.3")
        case "compliment": .item("coin.3")
        case "kiss": .item("gem.3")
        case "dance": .item("ladybug.1")
        case "massage": .item("parcel.3")
        default: .item("parcel.4")
        }
    }

    /// What's owed, to be settled outside the game.
    private struct Tab: View {
        @Environment(GameStore.self) private var store
        var body: some View {
            let owed = store.state.promises.map { ($0.key, $0.value - store.progress.kept[$0.key, default: 0]) }.filter { $0.1 > 0 }.sorted { $0.0 < $1.0 }
            if !owed.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("On the tab").font(.note(28)).foregroundStyle(Color.ink)
                    ForEach(owed, id: \.0) { what, n in
                        HStack {
                            Text("\(n) × \(what)").font(.note(23)).foregroundStyle(Color.ink)
                            Spacer()
                            Button { store.fire(.heart); store.progress.kept[what, default: 0] += 1 } label: { Text("Paid one").font(.ui(13, 700)).foregroundStyle(Color.ink).padding(.horizontal, 10).frame(minHeight: 34).paper(Color(0xDCE8C2 as Tone), radius: 11, weight: 1.3, lift: 2) }.buttonStyle(Squish())
                        }
                    }
                    Text("To be settled in person.").font(.ui(12, 500)).foregroundStyle(Color.soft)
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(0xFFFDF4 as Tone)).overlay(InkEdge(radius: 4, weight: 1.4).fill(Color.ink)).rotationEffect(.degrees(-0.7)).padding(.top, 8)
            }
        }
    }
}

private struct DecorTab: View {
    @Environment(GameStore.self) private var store
    @State private var room = 0
    private let keys = ["one", "two", "three", "four"]
    var body: some View {
        let last = min(3, store.state.chapter)
        VStack(spacing: 14) {
            if last > 0 { Tabs(titles: (0...last).map { Place.names[$0].replacingOccurrences(of: "The ", with: "") }, selection: $room) }
            group("Wallpaper", "wall.\(keys[room])", extra: room == 2 && store.state.placed["wallpaper"] != nil)
            group("Floor", "floor.\(keys[room])", extra: false)
        }
    }

    private func group(_ title: String, _ slot: String, extra: Bool) -> some View {
        let list = store.book.decor.filter { $0.slot == slot }, shown = store.state.shownDecor[slot] ?? "\(slot).0"
        return VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.ui(17, 800)).foregroundStyle(Color.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 12) {
                ForEach(Array(list.enumerated()), id: \.element.id) { i, d in
                    let mine = d.coins == 0 || store.state.ownedDecor.contains(d.id)
                    Button { store.send(.useDecor(d.id)) } label: {
                        VStack(spacing: 4) {
                            sample(slot.hasPrefix("wall"), i, extra: extra)
                                .frame(height: 62).clipShape(RoundedRectangle(cornerRadius: 10)).overlay(InkEdge(radius: 10, weight: 1.2).fill(Color.ink))
                            Text(i == 0 && extra ? "Nursery paper" : d.title).font(.ui(12.5, 600)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                            if d.id == shown { Text("In use").font(.ui(13, 700)).foregroundStyle(Color(Hue.moss.deep)) } else if mine { Text("Use").font(.ui(13, 700)).foregroundStyle(Color.ink) } else { PriceTag(price: .coins(d.coins), size: 13) }
                        }
                        .padding(7).frame(maxWidth: .infinity)
                        .paper(d.id == shown ? Color(0xDCE8C2 as Tone) : .paper, radius: 16, weight: 1.4, lift: d.id == shown ? 0 : 3)
                    }
                    .buttonStyle(Squish())
                }
            }
        }
    }

    private func sample(_ isWall: Bool, _ i: Int, extra: Bool) -> some View {
        let wall = isWall ? (i == 0 && extra ? 100 + (store.state.placed["wallpaper"] ?? 0) : i) : 0
        return Art(.room(room, wall: wall, floor: isWall ? 0 : i, .summer, .day), 260)
            .offset(x: isWall ? -8 : -80, y: isWall ? -127 : -199)
            .frame(width: 96, height: 62, alignment: .topLeading)
            .clipped()
    }
}

// MARK: Sunshine

struct EnergySheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    var body: some View {
        Sheet(title: "Sunshine", icon: .energy, tall: false, onClose: onClose) {
            VStack(spacing: 14) {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    let wait = store.engine.energyWait(at: store.now), missing = max(0, store.book.balance.energyCap - store.state.energy - 1)
                    VStack(spacing: 4) {
                        Text("\(store.state.energy) of \(store.book.balance.energyCap)").font(.ui(28, 800)).foregroundStyle(Color.ink)
                        if let wait {
                            Text("Next one in \(Duration.seconds(wait).formatted(.time(pattern: .minuteSecond))). Full in \(Duration.seconds(wait + Double(missing) * store.book.balance.energyEvery).formatted(.units(allowed: [.hours, .minutes], width: .wide))).").font(.ui(14, 500)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                        } else {
                            Text("All full. Go and make something!").font(.ui(14, 500)).foregroundStyle(Color.soft)
                        }
                    }
                }
                HStack(spacing: 12) {
                    InkButton(title: "+\(store.book.balance.energyCap) for \(store.engine.energyPrice)", icon: .gems, kind: .warm, size: 17) { store.send(.buyEnergy) }
                    InkButton(title: "For a hug", icon: .hug, size: 17) { store.send(.buyOffer("hug")) }
                }
                Text("Each tap on a workbench or basket takes a little sunshine. Merging is always free.").font(.note(20)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
            }
            .padding(.horizontal, 20).padding(.bottom, 26)
        }
    }
}

// MARK: Today's present

struct DailySheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    var body: some View {
        let day = store.state.dailyClaims % store.book.dailyGifts.count
        Sheet(title: "A little something", icon: .gift, tall: false, onClose: onClose) {
            VStack(spacing: 16) {
                Text("One present a day. Miss as many days as you like, they wait for you.").font(.note(21)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(store.book.dailyGifts.indices, id: \.self) { i in
                        let gift = store.book.dailyGifts[i], past = i < day, today = i == day
                        VStack(spacing: 4) {
                            Text("\(i + 1)").font(.ui(13, 800)).foregroundStyle(Color.soft)
                            if let item = gift.items.first { Art(item.rawValue.hasPrefix("?") ? .icon(.gift) : .item(item.rawValue), 44) } else { Art(gift.gems > 0 ? .gems : .coins, 44) }
                        }
                        .frame(maxWidth: .infinity, minHeight: 78).opacity(past ? 0.4 : 1)
                        .paper(today ? Color(0xFFE5A6 as Tone) : .linen, radius: 15, weight: today ? 2.2 : 1.2, lift: today ? 3 : 0)
                        .overlay { if past { Art(.ornament(.tick), 30) } }
                    }
                }
                InkButton(title: "Open today's", icon: .gift, size: 20, cue: .gift) {
                    store.send(.claimDaily)
                    onClose()
                }
                .modifier(Bob(on: true))
            }
            .padding(.horizontal, 18).padding(.bottom, 26)
        }
    }
}

// MARK: Settings

struct SettingsSheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var asking = false
    var body: some View {
        @Bindable var store = store
        Sheet(title: "Settings", icon: .gear, tall: false, onClose: onClose) {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    slider(.note, "Music", $store.settings.music) { _ in store.hearMusic() }
                    Tabs(titles: ["Sometimes", "Often", "Always"], selection: pace).opacity(store.settings.music > 0 ? 1 : 0.4)
                        .accessibilityElement(children: .contain).accessibilityLabel("How often there's music")
                }
                slider(.speaker, "Sounds", $store.settings.effects, whileEditing: merge)
                slider(.buzz, "Vibration", $store.settings.haptics, whileEditing: merge)
                VStack(alignment: .leading, spacing: 8) {
                    toggle("Play diary", $store.settings.diary)
                    Text("Remembers which moves were made and when, so the game can get better. Never names. It stays on this phone unless you share it.").font(.ui(12.5, 500)).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true)
                    toggle("Note button", $store.settings.pencil)
                    ShareLink(item: DiaryArchive(), preview: SharePreview("Sonechko diary")) {
                        Text("Share the diary").font(.ui(14, 700)).foregroundStyle(Color.ink).padding(.horizontal, 12).frame(minHeight: 40).paper(.paper, radius: 12, weight: 1.4, lift: 2)
                    }
                    .buttonStyle(Squish())
                }
                .padding(14).paper(.linen, radius: 18, weight: 1.4, lift: 0)
                InkButton(title: "Change the family", icon: .people, kind: .warm, size: 17) { store.sheet = .family }
                if asking {
                    VStack(spacing: 10) {
                        Text("This really moves everybody out and starts again from one empty room.").font(.ui(14, 600)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                        HStack(spacing: 12) {
                            InkButton(title: "Stay", kind: .go, size: 16) { asking = false }
                            InkButton(title: "Start again", kind: .quiet, size: 16) { store.startOver() }
                        }
                    }
                    .padding(14).paper(.linen, radius: 18, weight: 1.4, lift: 0)
                } else {
                    Button("Start over…") { withAnimation { asking = true } }.font(.ui(14, 600)).foregroundStyle(Color.soft).frame(minHeight: 44)
                }
                Text("Made at home, for one person.").font(.note(19)).foregroundStyle(Color.soft)
            }
            .padding(.horizontal, 22).padding(.bottom, 26)
        }
    }

    private var pace: Binding<Int> {
        Binding { Programme.Pace.allCases.firstIndex(of: store.settings.pace) ?? 0 } set: {
            store.settings.pace = Programme.Pace.allCases[$0]
            store.hearMusic()
        }
    }

    /// Something to judge by, once she lets go.
    private func merge(_ isEditing: Bool) { if !isEditing { store.fire(.merge(run: 1, tier: 3)) } }

    private func toggle(_ title: String, _ value: Binding<Bool>) -> some View {
        Toggle(isOn: value) { Text(title).font(.ui(17, 700)).foregroundStyle(Color.ink) }.tint(Color(Hue.leaf))
    }

    private func slider(_ icon: Icon, _ title: String, _ value: Binding<Double>, whileEditing: @escaping (Bool) -> Void) -> some View {
        HStack(spacing: 12) {
            Art(icon, 34)
            Text(title).font(.ui(17, 700)).foregroundStyle(Color.ink).frame(width: 88, alignment: .leading)
            Slider(value: value, in: 0...1, onEditingChanged: whileEditing).tint(Color(Hue.leaf))
                .accessibilityLabel(title)
        }
    }
}
