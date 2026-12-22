import CoreTransferable
import HearthInk
import SonechkoArt
import SwiftUI
import UniformTypeIdentifiers

/// "This is annoying", said at the moment it happens.
struct Remark: Equatable {
    /// Taken before the sheet opens, so it shows what she was looking at.
    let picture: UIImage?
}

struct RemarkSheet: View {
    @Environment(GameStore.self) private var store
    let remark: Remark
    @State private var text = ""
    @FocusState private var isWriting: Bool

    var body: some View {
        Sheet(title: "A note for the makers", icon: .pencil, tall: false, onClose: { store.closeRemark(nil) }) {
            VStack(spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    if let picture = remark.picture {
                        Image(uiImage: picture).resizable().scaledToFit().frame(width: 82)
                            .clipShape(RoundedRectangle(cornerRadius: 10)).overlay(InkEdge(radius: 10, weight: 1.4).fill(Color.ink)).rotationEffect(.degrees(-2))
                            .accessibilityHidden(true)
                    }
                    TextField("What's annoying, confusing or lovely?", text: $text, axis: .vertical)
                        .lineLimit(5, reservesSpace: true).font(.ui(17, 500)).foregroundStyle(Color.ink).tint(Color(Hue.terracotta))
                        .focused($isWriting).padding(12).frame(maxWidth: .infinity)
                        .paper(.linen, radius: 16, weight: 1.4, lift: 0)
                }
                InkButton(title: "Keep it", icon: .check, size: 19, cue: .page) { store.closeRemark(text) }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).opacity(text.isEmpty ? 0.5 : 1)
                Text("It's saved on this phone with a picture of the screen.").font(.ui(12.5, 500)).foregroundStyle(Color.soft)
            }
            .padding(.horizontal, 18).padding(.bottom, 20).padding(.top, 4)
        }
        .onAppear {
            store.remoteControl = { words in text = words.dropFirst().joined(separator: " ") }
            store.after(0.3) { isWriting = true }
        }
    }
}

/// The small pencil beside Settings and in the corner of every sheet.
struct RemarkButton: View {
    @Environment(GameStore.self) private var store
    var size: CGFloat = 38
    var body: some View {
        if store.settings.pencil { IconButton(icon: .pencil, label: "Write a note for the makers", size: size) { store.openRemark() } }
    }
}

/// Everything in the diary, packed only when somebody takes it.
struct DiaryArchive: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .zip) { _ in SentTransferredFile(try await Diary.archive()) }.suggestedFileName("Sonechko diary.zip")
    }
}
