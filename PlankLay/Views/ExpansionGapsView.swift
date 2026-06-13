import SwiftUI

struct ExpansionGapsView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room, binding: store.roomBinding(roomID))
            } else {
                EmptyStateView(icon: "arrow.left.and.right", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Expansion Gaps", displayMode: .inline)
    }

    private func content(_ room: RoomProject, binding: Binding<RoomProject>) -> some View {
        let layout = room.layout
        let gap = layout.gap
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                RoomDiagramView(room: room, height: 220, showArrow: false)

                Card {
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            StatTile(title: "Perimeter gap", value: "\(Int(gap.perimeterGapMM))", unit: "mm", icon: "arrow.left.and.right", tint: Theme.cyan)
                            StatTile(title: "Obstacle gap", value: "\(Int(gap.obstacleGapMM))", unit: "mm", icon: "pipe.and.drop", tint: Theme.blue)
                        }
                        WarningBanner(message: "Leave this gap on every wall, pillar, pipe, door frame and threshold. Without it the floating floor buckles when it expands.", severity: .info)
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "How it's calculated", icon: "function")
                        InfoRow(label: "Base (\(room.floorType.short))", value: Formatters.mm(room.floorType.baseGapMM))
                        InfoRow(label: "Floor area", value: Formatters.area(layout.floorAreaM2))
                        InfoRow(label: "Run length", value: Formatters.mm(max(room.widthMM, room.lengthMM)))
                        if room.subfloor.isHeated {
                            InfoRow(label: "Underfloor heating", value: "×1.5", valueColor: Theme.orange)
                        }
                        Divider().background(Theme.divider)
                        InfoRow(label: "Applied perimeter gap", value: Formatters.mm(gap.perimeterGapMM), bold: true)
                        Text(gap.note).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Adjust floor & subfloor", subtitle: "These change the required gap", icon: "slider.horizontal.3")
                        VStack(alignment: .leading, spacing: 6) {
                            Text("FLOOR TYPE").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            ChipPicker(items: FloorType.allCases, selection: binding.floorType, label: { $0.short }, icon: { $0.icon })
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("SUBFLOOR").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            ChipPicker(items: Subfloor.allCases, selection: binding.subfloor, label: { $0.label }, icon: { $0.icon })
                        }
                    }
                }

                if !room.obstacles.isEmpty {
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Gaps at obstacles", icon: "pipe.and.drop")
                            ForEach(room.obstacles) { ob in
                                HStack {
                                    Image(systemName: ob.kind.icon).foregroundColor(Theme.blue).frame(width: 22)
                                    Text(ob.kind.label).font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
                                    Spacer()
                                    Text("\(Int(gap.obstacleGapMM)) mm all round").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                                }
                                .padding(.vertical, 3)
                            }
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }
}
