import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// What she's doing in front of the house.
enum Yard: Equatable {
    case looking
    /// The brush points at a part of the front.
    case painting(Front.Part)
    case naming
    /// On her way back in. Nothing else shows until she's there.
    case leaving

    /// How much of the screen belongs to buttons and panels, from the bottom up. The rest is the house.
    var covered: CGFloat {
        switch self {
        case .looking: 112
        case .painting: FrontPanel.height
        case .naming, .leaving: .infinity
        }
    }
}

extension GameStore {
    /// The front of the house is shut: she's standing outside, or the game has just started.
    var isOutside: Bool { yard != nil || moments.first == .title || moments.first == .plate }

    func goOutside() {
        guard yard == nil else { return }
        houseHistory = []
        diary.event("open", "front")
        withAnimation(.easeInOut(duration: 0.25)) { yard = .looking }
        home.stepOutside(animated: true)
    }

    func goInside() {
        guard yard != nil, yard != .leaving else { return }
        houseHistory = []
        withAnimation(.easeInOut(duration: 0.25)) { yard = .leaving }
        diary.event("close", "front")
        home.openFront { withAnimation(.easeInOut(duration: 0.3)) { self.yard = nil } }
    }

    func aim(_ new: Yard) {
        guard let yard, yard != .leaving, yard != new else { return }
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) { self.yard = new }
        home.lookAtFront(new)
    }

    // MARK: Changing it

    func dress(_ part: Front.Part, _ look: Front.Look) {
        change("front", part.rawValue) { $0.front[part] = look }
        fire(.restyle)
        home.frontChanged([part])
    }

    func undoFront() {
        guard let before = houseHistory.popLast() else { return }
        let now = house.front, changed = Front.Part.allCases.filter { before.front[$0] != now[$0] }
        house = before
        fire(.undo)
        home.frontChanged(changed)
    }

    /// Big parts cost more, because there's more to build.
    func price(_ part: Front.Part) -> Int { part == .roof || part == .walls ? 350 : 200 }

    /// Answers whether the shape is hers now.
    func buy(_ shape: Int, of part: Front.Part) -> Bool {
        guard state.coins >= price(part) else {
            fire(.refuse)
            return false
        }
        // The chime comes with the payment.
        send(.pay(price(part), "front"))
        house.frontShapes[part, default: []].insert(shape)
        return true
    }

    /// The diary only learns that there is a name, not which one.
    func nameHouse(_ name: String) {
        change("front", "plate") { $0.front.rename(name) }
        home.frontChanged([])
    }
}
