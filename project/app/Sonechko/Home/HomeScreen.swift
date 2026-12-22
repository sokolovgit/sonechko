import HearthCore
import HearthInk
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

struct HomeScreen: View {
    @Environment(GameStore.self) private var store

    private var isQuiet: Bool { store.moment == nil && !store.isShowtime }
    /// Nothing has been merged yet, and somebody shows where things are made.
    private var isCoached: Bool { !store.progress.coachDone && store.progress.opened > 0 && store.state.stats.merges == 0 && store.sheet == nil }

    var body: some View {
        ZStack {
            Stage(store.home, fps: 60).ignoresSafeArea()
            if isQuiet, store.yard != nil {
                FrontView()
            } else if isQuiet, store.brush != nil {
                BrushPanel().transition(.move(edge: .bottom).combined(with: .opacity))
            } else if isQuiet {
                VStack(spacing: 10) {
                    Hud()
                    HStack(alignment: .top) {
                        ChapterTag()
                        Spacer()
                        VStack(spacing: 12) {
                            if store.hasPost { IconButton(icon: .letter, label: "The postbox", size: 52, badge: store.postCount, fill: Color(0xFFE3A8 as Tone)) { store.sheet = .post } }
                            IconButton(icon: store.seesWholeHouse ? .plus : .people, label: store.seesWholeHouse ? "Closer" : "See the whole house", size: 46) {
                                if store.seesWholeHouse { store.home.focus(on: store.home.focus) } else { store.home.overview() }
                            }
                            FrontButton { store.goOutside() }
                        }
                    }
                    .padding(.horizontal, 12)
                    Spacer()
                    if store.canGoOn { Doorbell() }
                    if store.state.chapter > 0 { RoomTabs() }
                    if isCoached { HomeCoach().transition(.scale(scale: 0.8).combined(with: .opacity)) }
                    HomeBar(isCoached: isCoached)
                }
                .padding(.top, 2)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isQuiet)
    }
}

/// The chapter's name and how far along it is.
private struct ChapterTag: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let chapter = store.book.chapters[store.state.chapter], done = chapter.projects.filter { store.engine.isPlaced($0.id) }.count
        VStack(alignment: .leading, spacing: 4) {
            Text(chapter.title).font(.ui(17, 800)).foregroundStyle(Color.ink)
            HStack(spacing: 3) {
                ForEach(chapter.projects.indices, id: \.self) { i in
                    Capsule().fill(i < done ? Color(Hue.leaf) : .linen).frame(width: 11, height: 9).overlay(Capsule().strokeBorder(Color.ink.opacity(0.6), lineWidth: 1))
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .paper(.paper, radius: 15)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(chapter.title), \(done) of \(chapter.projects.count) done")
    }
}

/// The next chapter waits outside for as long as she likes.
private struct Doorbell: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        VStack(spacing: 8) {
            Text(Story.chapters[min(store.state.chapter + 1, Story.chapters.count - 1)].doorbell).font(.ui(15.5, 600)).foregroundStyle(Color.ink).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            InkButton(title: "Open the door", icon: .house, kind: .warm, size: 17) { store.goOn() }
        }
        .padding(.horizontal, 16).padding(.vertical, 11)
        .paper(.paper, radius: 20)
        .padding(.horizontal, 30)
        .transition(.scale(scale: 0.8).combined(with: .opacity))
    }
}

private struct RoomTabs: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        HStack(spacing: 7) {
            ForEach(0...store.state.chapter, id: \.self) { i in
                let waiting = i == store.state.chapter && store.engine.openProjects.contains { !store.engine.ready(for: $0).isEmpty }
                Button {
                    store.fire(.tap)
                    store.home.focus(on: i)
                } label: {
                    Art([.item("wood.6"), .item("clay.6"), .item("toy.5"), .item("curio.8"), .item("bloom.6")][i], 32)
                        .frame(width: 44, height: 44)
                        .paper(waiting ? Color(0xCFE0A8 as Tone) : .paper, radius: 14, weight: 1.4, lift: 2)
                }
                .buttonStyle(Squish())
                .accessibilityLabel(Place.names[i])
            }
        }
    }
}

private struct HomeBar: View {
    @Environment(GameStore.self) private var store
    let isCoached: Bool
    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            SideButton(icon: .album, title: "Album") { store.sheet = .album }
            Button { store.go(.board) } label: {
                HStack(spacing: 8) {
                    Art(.board, 42)
                    Text("Make things").font(.ui(21, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 10).frame(maxWidth: .infinity).frame(height: 72)
                .paper(Color(0xA9C77F as Tone), radius: 24, weight: 2, lift: 4)
            }
            .buttonStyle(Squish())
            .modifier(Bob(on: store.state.stats.merges == 0))
            .overlay {
                if isCoached {
                    GeometryReader { box in
                        let middle = CGPoint(x: box.size.width * 0.62, y: box.size.height * 0.45)
                        CoachHand(from: middle, to: middle)
                    }
                    .allowsHitTesting(false)
                }
            }
            .anchor(.board, store)
            SideButton(icon: .paint, title: "Decorate", badge: store.house.things.count { $0.place == nil }) { store.openBrush(store.house.things.contains { $0.place == nil } ? .basket : .wall(store.home.focus)) }
        }
        .padding(.horizontal, 12).padding(.bottom, 4)
    }
}

/// The first line at home, over the big green button.
private struct HomeCoach: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        if let line = Story.coaching[.house] { CoachLine(line: line) }
    }
}

/// Beside the big green button.
struct SideButton: View {
    @Environment(GameStore.self) private var store
    let icon: Icon, title: String
    var badge = 0
    let action: () -> Void
    var body: some View {
        Button { store.fire(.open); action() } label: {
            VStack(spacing: 0) {
                Art(icon, 40)
                Text(title).font(.ui(13, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 5)
            }
            .frame(width: 68, height: 72)
            .paper(.paper, radius: 20)
            .overlay(alignment: .topTrailing) { if badge > 0 { CountBadge(count: badge).offset(x: 5, y: -5) } }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(title)
    }
}

// MARK: A project or a finished piece

struct ProjectSheet: View {
    @Environment(GameStore.self) private var store
    let id: ProjectID
    let onClose: () -> Void

    var body: some View {
        if let project = store.book.projects[id], let story = Story.projects[id] {
            Sheet(title: project.title, tall: false, onClose: onClose) {
                wish(project, story)
            }
        }
    }

    private func wish(_ project: Project, _ story: ProjectStory) -> some View {
        let isOpen = store.engine.openProjects.contains(project), have = store.engine.progress(of: project)
        return VStack(spacing: 14) {
            Asking(who: project.person, line: store.family.fill(story.ask), needs: project.needs, have: have, reward: project.reward)
            if isOpen, store.engine.canFinish(project) {
                InkButton(title: "Build it!", icon: .paint, size: 20) { store.send(.giveProject(id)) }.modifier(Bob(on: true))
            } else if isOpen, have.contains(.here) {
                InkButton(title: "Bring what's ready", icon: .paint, size: 18) { store.send(.giveProject(id)) }.modifier(Bob(on: true))
            } else if store.screen == .home {
                InkButton(title: "Make the pieces", icon: .board, kind: .warm, size: 18) {
                    onClose()
                    store.go(.board)
                }
            }
        }
        .padding(.horizontal, 16).padding(.bottom, 22).padding(.top, 4)
        .anchor(.project(id), store)
    }
}

/// Somebody, what they say, what they need and what they give for it.
private struct Asking: View {
    @Environment(GameStore.self) private var store
    let who: PersonID, line: String, needs: [ItemID], have: [Engine.Need], reward: Reward
    var thanks: ItemID?
    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .bottom, spacing: 4) {
                Face(who, have.contains(.missing) ? .happy : .love, 84)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.family.name(who)).font(.ui(14, 700)).foregroundStyle(Color.soft)
                    Text(line).font(.ui(17, 600)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .paper(.linen, radius: 18, weight: 1.4, lift: 0)
                Spacer(minLength: 0)
            }
            HStack(spacing: 10) {
                ForEach(Array(zip(needs, have).enumerated()), id: \.offset) { _, need in
                    Button { store.fire(.tap); store.sheet = .legend(need.0) } label: {
                        VStack(spacing: 3) {
                            NeedTile(item: need.0, have: need.1, size: 68)
                            Text(store.book[need.0].name).font(.ui(12, 600)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7).frame(width: 74)
                        }
                    }
                    .buttonStyle(Squish())
                }
            }
            HStack(spacing: 8) {
                Text("You'll get").font(.ui(14, 600)).foregroundStyle(Color.soft)
                RewardStrip(reward: reward, size: 21)
            }
            if let thanks {
                HStack(spacing: 8) {
                    Art(thanks, 40)
                    Text("\(store.family.name(who)) gives you this back. A project needs some.").font(.ui(14, 600)).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 12).padding(.vertical, 6).background(RoundedRectangle(cornerRadius: 14).fill(Color.linen))
            }
        }
    }
}

/// A small wish. It can be swapped for another one if it doesn't suit.
struct WishSheet: View {
    @Environment(GameStore.self) private var store
    let id: Int
    let onClose: () -> Void
    var body: some View {
        if let wish = store.state.wishes.first(where: { $0.id == id }) {
            Sheet(title: "A small wish", tall: false, onClose: onClose) {
                VStack(spacing: 14) {
                    Asking(who: wish.person, line: store.book.tastes.first { $0.person == wish.person }.map { $0.lines[wish.line % $0.lines.count] } ?? "", needs: wish.needs, have: store.engine.readiness(wish.needs).map { $0 ? .here : .missing }, reward: wish.reward, thanks: store.engine.thanks(for: wish))
                    InkButton(title: "Wish for something else  ·  \(store.engine.swapPrice(wish))", icon: .coins, kind: .quiet, size: 15) {
                        store.send(.swapWish(id))
                        onClose()
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 22).padding(.top, 4)
            }
        }
    }
}

/// The three looks a new piece comes in, with pictures of the real thing.
struct OfferPicker: View {
    @Environment(GameStore.self) private var store
    let piece: Furnishing, selected: Int
    let onPick: (Int) -> Void
    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { i in
                Button {
                    store.fire(.restyle)
                    onPick(i)
                } label: {
                    PieceThumb(piece: piece, finish: piece.offers[i], height: 100)
                        .padding(8).frame(maxWidth: .infinity)
                        .paper(i == selected ? Color(0xFFE5A6 as Tone) : .paper, radius: 18, weight: i == selected ? 2.4 : 1.5, lift: i == selected ? 0 : 3)
                        .overlay(alignment: .topTrailing) { if i == selected { Art(.ornament(.tick), 24).offset(x: 5, y: -7).transition(.scale) } }
                }
                .buttonStyle(Squish())
                .accessibilityLabel("Look \(i + 1)")
            }
        }
        .animation(.spring(duration: 0.25, bounce: 0.4), value: selected)
    }
}

/// A piece of furniture as small as it needs to be.
struct PieceThumb: View {
    let piece: Furnishing, finish: Finish, height: CGFloat
    var body: some View {
        Group {
            if piece.project == "wallpaper" {
                Art(.furniture("wallpaper", finish, 0), height * 1.2).clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                let size = piece.canvas, k = min(height / size.width, height / size.height)
                Art(.furniture(piece.project, finish, 0), size.width * k)
            }
        }
        .frame(height: height)
    }
}
