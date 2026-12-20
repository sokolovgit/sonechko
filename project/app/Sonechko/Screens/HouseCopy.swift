import CoreTransferable
import HearthInk
import SonechkoArt
import SonechkoSave
import SwiftUI
import UniformTypeIdentifiers

/// The whole house as a file: for a new phone, or just to be safe.
struct HouseCopy: Transferable {
    let save: SaveFile
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { try $0.save.data() }.suggestedFileName("Sonechko house.json")
    }
}

/// Two buttons in the settings: a copy goes out, a copy comes in. Coming in asks first.
struct HouseCopies: View {
    @Environment(GameStore.self) private var store
    @State private var isChoosing = false
    @State private var other: SaveFile?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A copy of the house").font(.ui(16, 700)).foregroundStyle(Color.ink)
            Text("Everything in it, the names too. For a new phone, or just to be safe.").font(.ui(12.5, 500)).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true)
            if let other {
                Text("Level \(other.state.level), \(other.state.placed.count) pieces of furniture. Should it move in here? The house that's here now is kept in a file as well.").font(.ui(14, 600)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    InkButton(title: "Stay here", kind: .go, size: 15) { withAnimation { self.other = nil } }
                    InkButton(title: "Move it in", kind: .quiet, size: 15) { store.swap(for: other) }
                }
            } else {
                HStack(spacing: 10) {
                    ShareLink(item: HouseCopy(save: store.copy), preview: SharePreview("Sonechko house")) { label("Keep a copy") }.buttonStyle(Squish())
                    Button { store.fire(.tap); isChoosing = true } label: { label("Open a copy") }.buttonStyle(Squish())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).paper(.linen, radius: 18, weight: 1.4, lift: 0)
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.json]) { found in
            guard let url = try? found.get() else { return }
            let isOpen = url.startAccessingSecurityScopedResource()
            defer { if isOpen { url.stopAccessingSecurityScopedResource() } }
            do {
                let save = try SaveFile(data: Data(contentsOf: url))
                withAnimation { other = save }
            } catch Upgrade.Failure.fromBefore {
                store.fire(.refuse)
                store.toast(nil, "That house is from before everything began again. It stays in its file.")
            } catch {
                store.fire(.refuse)
                store.toast(nil, "That file isn't a house.")
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.ui(14, 700)).foregroundStyle(Color.ink).padding(.horizontal, 12).frame(minHeight: 40).paper(.paper, radius: 12, weight: 1.4, lift: 2)
    }
}
