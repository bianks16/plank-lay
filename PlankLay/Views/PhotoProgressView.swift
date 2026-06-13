import SwiftUI

struct PhotoProgressView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    @State private var showPicker = false
    @State private var showSourceSheet = false
    @State private var pickerStage: PhotoStage = .subfloor
    @State private var pickerSource: UIImagePickerController.SourceType = .photoLibrary

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room)
            } else {
                EmptyStateView(icon: "photo", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Photo Progress", displayMode: .inline)
        .actionSheet(isPresented: $showSourceSheet) {
            ActionSheet(title: Text("Add \(pickerStage.label) photo"), buttons: [
                .default(Text("Take Photo")) { pickerSource = .camera; showPicker = true },
                .default(Text("Choose from Library")) { pickerSource = .photoLibrary; showPicker = true },
                .cancel()
            ])
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker(sourceType: pickerSource) { img in
                store.addPhoto(to: roomID, stage: pickerStage, image: img)
            }
        }
    }

    private func content(_ room: RoomProject) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                // Progress stepper
                Card {
                    HStack(spacing: 0) {
                        ForEach(PhotoStage.allCases) { stage in
                            let has = room.photos.contains { $0.stage == stage }
                            VStack(spacing: 6) {
                                ZStack {
                                    Circle().fill(has ? Theme.ok : Theme.surfaceAlt).frame(width: 34, height: 34)
                                        .overlay(Circle().stroke(has ? Color.clear : Theme.stroke, lineWidth: 1))
                                    Image(systemName: has ? "checkmark" : stage.icon)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(has ? .white : Theme.textMuted)
                                }
                                Text(stage.label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                            }
                            if stage != PhotoStage.allCases.last {
                                Rectangle().fill(Theme.divider).frame(height: 2).frame(maxWidth: .infinity)
                                    .padding(.bottom, 16)
                            }
                        }
                    }
                }

                ForEach(PhotoStage.allCases) { stage in
                    stageCard(room, stage)
                }
            }
            .padding(Theme.Space.m)
        }
    }

    private func stageCard(_ room: RoomProject, _ stage: PhotoStage) -> some View {
        let photos = room.photos.filter { $0.stage == stage }
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeader(title: stage.label, subtitle: "\(photos.count) photo\(photos.count == 1 ? "" : "s")", icon: stage.icon)
                    Spacer()
                    Button(action: { pickerStage = stage; showSourceSheet = true }) {
                        Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundColor(Theme.blue)
                    }
                }
                if photos.isEmpty {
                    Text("No photos for this stage yet.")
                        .font(Theme.caption(13)).foregroundColor(Theme.textMuted)
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(photos) { p in
                            ZStack(alignment: .topTrailing) {
                                StoredImageView(imageID: p.imageID, height: 110)
                                Button(action: { store.removePhoto(from: roomID, p) }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.white)
                                        .background(Circle().fill(Color.black.opacity(0.4)))
                                }
                                .padding(6)
                            }
                        }
                    }
                }
            }
        }
    }
}
