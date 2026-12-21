import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Somebody would like something new for the house itself: what they said, the room as it is now, and the way there.
struct HouseSheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void

    var body: some View {
        if let wish = store.progress.houseWish {
            let line = wish.ask
            Sheet(title: "A wish for the house", tall: false, onClose: onClose) {
                VStack(spacing: 14) {
                    HStack(alignment: .bottom, spacing: 4) {
                        Face(wish.person, Mood(rawValue: line.mood) ?? .happy, 84)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.family.name(wish.person)).font(.ui(14, 700)).foregroundStyle(Color.soft)
                            Text(store.family.fill(line.text)).font(.ui(17, 600)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .paper(.linen, radius: 18, weight: 1.4, lift: 0)
                        Spacer(minLength: 0)
                    }
                    RoomPicture(room: wish.room, width: 232)
                        .padding(8)
                        .background(Color.white)
                        .overlay(InkEdge(radius: 4, weight: 1.6).fill(Color.ink))
                        .shadow(color: .black.opacity(0.18), radius: 5, y: 3)
                        .rotationEffect(.degrees(-1.5))
                    Text("Whatever you choose is right.").font(.ui(14, 600)).foregroundStyle(Color.soft)
                    HStack(spacing: 12) {
                        InkButton(title: "Not now", kind: .quiet, size: 15) {
                            store.putOffHouseWish()
                            onClose()
                        }
                        InkButton(title: "Let's do it", icon: .paint, size: 19) {
                            onClose()
                            store.startHouseWish()
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 22).padding(.top, 4)
            }
        }
    }
}

/// A wish for the house on the board: who asks, a paint pot or a frame, and a little house.
struct HouseCard: View {
    @Environment(GameStore.self) private var store
    let wish: HouseRequest

    var body: some View {
        Button {
            store.fire(.tap)
            store.sheet = .house
        } label: {
            VStack(spacing: 2) {
                HStack(alignment: .bottom, spacing: 1) {
                    Face(wish.person, .happy, 52)
                    Art(wish.kind.picture, 37)
                        .frame(width: 43, height: 43)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Color.linen))
                }
                HStack(spacing: 3) {
                    Art(.house, 18)
                    RewardStrip(reward: Reward(coins: HouseWishes.coins), size: 17, compact: true)
                }
                .frame(height: 30)
            }
            .padding(.horizontal, 7).padding(.vertical, 6)
            .frame(height: 112)
            .paper(.paper, radius: 18)
        }
        .buttonStyle(Squish(depth: 0.96))
        .accessibilityLabel("\(store.family.name(wish.person)) would like \(wish.kind.wish) in \(Place.names[wish.room].lowercased())")
    }
}
