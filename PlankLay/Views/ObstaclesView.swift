import SwiftUI

struct ObstaclesView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    @State private var newKind: ObstacleKind = .pipe
    @State private var newWidth: Double = 60
    @State private var newLength: Double = 60
    @State private var newNote: String = ""

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room)
            } else {
                EmptyStateView(icon: "pipe.and.drop", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Obstacles & Pipes", displayMode: .inline)
    }

    private func content(_ room: RoomProject) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                RoomDiagramView(room: room, height: 220, showArrow: false)

                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Add obstacle", subtitle: "Pipes, columns, niches, doorways", icon: "plus.circle")
                        VStack(alignment: .leading, spacing: 6) {
                            Text("TYPE").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            ChipPicker(items: ObstacleKind.allCases, selection: $newKind, label: { $0.label }, icon: { $0.icon })
                        }
                        HStack(spacing: 12) {
                            NumberField(title: "Width", value: $newWidth, unit: "mm")
                            NumberField(title: "Length", value: $newLength, unit: "mm")
                        }
                        LabeledTextField(title: "Note", text: $newNote, placeholder: "e.g. radiator feed")
                        ActionButton(title: "Add obstacle", systemImage: "plus") { add() }
                    }
                }

                if room.obstacles.isEmpty {
                    Card {
                        Text("No obstacles yet. Pipes and door frames each need an expansion gap and a notch in the plank.")
                            .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                    }
                } else {
                    Card {
                        VStack(spacing: 0) {
                            SectionHeader(title: "Added", subtitle: "\(room.obstacles.count) obstacle\(room.obstacles.count == 1 ? "" : "s")", icon: "list.bullet")
                                .padding(.bottom, 6)
                            ForEach(room.obstacles) { ob in
                                HStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 9).fill(Theme.blue.opacity(0.14)).frame(width: 36, height: 36)
                                        Image(systemName: ob.kind.icon).foregroundColor(Theme.blue)
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ob.kind.label).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                                        Text("\(Int(ob.widthMM)) × \(Int(ob.lengthMM)) mm\(ob.note.isEmpty ? "" : " · \(ob.note)")")
                                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary).lineLimit(1)
                                    }
                                    Spacer()
                                    Button(action: { store.removeObstacle(from: roomID, ob) }) {
                                        Image(systemName: "trash").foregroundColor(Theme.defect)
                                    }
                                }
                                .padding(.vertical, 8)
                                if ob.id != room.obstacles.last?.id { Divider().background(Theme.divider) }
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
        let ob = Obstacle(kind: newKind, widthMM: newWidth, lengthMM: newLength, note: newNote)
        store.addObstacle(to: roomID, ob)
        newNote = ""
    }
}
