import HearthStage
import SonechkoArt
import SwiftUI

@main
struct SonechkoApp: App {
    @State private var store = GameStore()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .preferredColorScheme(.light)
                .dynamicTypeSize(.large)
                .onAppear {
                    store.start()
                    #if targetEnvironment(simulator)
                    Remote.start(store)
                    #endif
                }
        }
        .onChange(of: phase) { _, new in store.appear(active: new == .active) }
    }
}

struct RootView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        ZStack {
            switch store.screen {
            case .home: HomeScreen().transition(.asymmetric(insertion: .opacity, removal: .opacity))
            case .board: BoardScreen().transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .move(edge: .bottom).combined(with: .opacity)))
            case .wall: WallScreen(day: store.wall).id(ObjectIdentifier(store.wall)).transition(.opacity)
            }
            SheetLayer()
            MomentLayer()
            if store.isDrawing {
                DrawingPad(drawing: store.house.pictures.first { $0.id == store.redrawn }?.drawing ?? Drawing()) { store.hangUp($0) }.transition(.move(edge: .bottom))
            }
            if let remark = store.remark { RemarkSheet(remark: remark) }
            ToastLayer()
            Stage(store.fx, hotArea: .zero).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
        }
        .background(Color(red: 0.96, green: 0.91, blue: 0.80).ignoresSafeArea())
    }
}

private struct SheetLayer: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let close = { store.sheet = nil }
        Group {
            switch store.sheet {
            case let .legend(id): LegendSheet(start: id, onClose: close)
            case let .wish(id): WishSheet(id: id, onClose: close).id(id)
            case .album: AlbumSheet(onClose: close)
            case .shop: ShopSheet(onClose: close)
            case .energy: EnergySheet(onClose: close)
            case .settings: SettingsSheet(onClose: close)
            case .family: FamilySheet(onClose: close)
            case .sewing: SewingView(onClose: close)
            case let .person(who): CreateView(who: who, family: store.family, isEditing: true, onDone: close).id(who)
            case .post: PostSheet(onClose: close)
            case .road: RoadSheet(onClose: close)
            case let .project(id): ProjectSheet(id: id, onClose: close).id(id)
            case .house: HouseSheet(onClose: close)
            case nil: EmptyView()
            }
        }
    }
}

private struct MomentLayer: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        Group {
            switch store.moment {
            case .title: TitleView()
            case let .create(who): CreateView(who: who, family: store.family) { store.finishMoment() }.id(who)
            case let .talk(lines): TalkView(lines: lines) { store.finishMoment() }
            case .box: BoxView()
            case let .place(id): PlaceView(id: id).id(id)
            case let .recast(resting, back): RecastView(resting: resting, back: back)
            case let .lesson(trick): LessonView(trick: trick).id("\(trick)")
            case let .levelUp(level, reward): LevelUpView(level: level, reward: reward).id(level)
            case let .finale(i): FinaleView(chapter: i)
            case let .note(i): NoteView(chapter: i)
            case .plate: PlateView()
            case let .habit(who): HabitView(who: who) { withAnimation { store.finishMoment() } }.id(who)
            case nil: EmptyView()
            }
        }
        .transition(.opacity)
        .overlay { if let moment = store.moment { Settling().id("\(moment)") } }
    }
}

/// A moment that has only just come up doesn't take a quick second tap meant for the one before it.
private struct Settling: View {
    @State private var isNew = true
    var body: some View {
        if isNew {
            Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                .onTapGesture {}
                .accessibilityHidden(true)
                .task {
                    try? await Task.sleep(for: .seconds(0.4))
                    isNew = false
                }
        }
    }
}

private struct ToastLayer: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        VStack(spacing: 8) {
            ForEach(store.toasts) { toast in
                HStack(spacing: 8) {
                    if let item = toast.item { Art(item, 34) } else if let picture = toast.picture { Art(picture, 34) }
                    Text(toast.text).font(.ui(16, 700)).foregroundStyle(Color.ink)
                }
                .padding(.horizontal, 14).padding(.vertical, 7)
                .paper(.paper, radius: 17)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .padding(.top, 58)
        .allowsHitTesting(false)
    }
}
