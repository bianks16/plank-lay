import SwiftUI

struct DefectNoteView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    @State private var kind: DefectKind = .gap
    @State private var note: String = ""
    @State private var pendingImage: UIImage?
    @State private var showPicker = false

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room)
            } else {
                EmptyStateView(icon: "exclamationmark.triangle", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Defect Notes", displayMode: .inline)
        .sheet(isPresented: $showPicker) {
            ImagePicker(sourceType: .photoLibrary) { img in pendingImage = img }
        }
    }

    private func content(_ room: RoomProject) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Log a defect", icon: "plus.viewfinder")
                        VStack(alignment: .leading, spacing: 6) {
                            Text("TYPE").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            ChipPicker(items: DefectKind.allCases, selection: $kind, label: { $0.label }, icon: { $0.icon })
                        }
                        WarningBanner(message: "Likely cause: \(kind.likelyCause)", severity: .info)
                        LabeledTextField(title: "Note", text: $note, placeholder: "Where and when you noticed it")

                        if let img = pendingImage {
                            Image(uiImage: img).resizable().scaledToFill()
                                .frame(height: 140).frame(maxWidth: .infinity).clipped()
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))
                        }
                        HStack(spacing: 12) {
                            ActionButton(title: pendingImage == nil ? "Add photo" : "Change photo", systemImage: "camera", kind: .secondary) { showPicker = true }
                            ActionButton(title: "Log defect", systemImage: "checkmark") { add() }
                        }
                    }
                }

                if room.defects.isEmpty {
                    Card {
                        Text("No defects logged. Catch gaps, squeaks and buckling early — most trace back to gap size or subfloor moisture.")
                            .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                    }
                } else {
                    ForEach(room.defects.sorted(by: { $0.date > $1.date })) { d in
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Image(systemName: d.kind.icon).foregroundColor(Theme.defect)
                                    Text(d.kind.label).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                                    Spacer()
                                    Text(Formatters.date(d.date)).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                                    Button(action: { store.removeDefect(from: roomID, d) }) {
                                        Image(systemName: "trash").foregroundColor(Theme.defect)
                                    }
                                }
                                if let id = d.imageID { StoredImageView(imageID: id, height: 150) }
                                if !d.note.isEmpty {
                                    Text(d.note).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                                }
                                Text("Likely cause: \(d.kind.likelyCause)")
                                    .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                            }
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }

    private func add() {
        hideKeyboard()
        let defect = Defect(kind: kind, note: note)
        store.addDefect(to: roomID, defect, image: pendingImage)
        note = ""
        pendingImage = nil
    }
}
