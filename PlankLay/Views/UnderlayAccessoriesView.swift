import SwiftUI

struct UnderlayAccessoriesView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room, binding: store.roomBinding(roomID))
            } else {
                EmptyStateView(icon: "square.3.layers.3d", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Underlay & Accessories", displayMode: .inline)
    }

    private func content(_ room: RoomProject, binding: Binding<RoomProject>) -> some View {
        let acc = room.accessories()
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Subfloor", subtitle: room.subfloor.note, icon: room.subfloor.icon)
                        ChipPicker(items: Subfloor.allCases, selection: binding.subfloor, label: { $0.label }, icon: { $0.icon })
                    }
                }

                Card {
                    VStack(spacing: 10) {
                        accessoryRow("square.3.layers.3d", "Underlay", Formatters.area(acc.underlayAreaM2), Theme.wood)
                        Divider().background(Theme.divider)
                        if acc.vaporBarrierAreaM2 > 0 {
                            accessoryRow("drop.fill", "Vapor barrier", Formatters.area(acc.vaporBarrierAreaM2), Theme.blue)
                            Divider().background(Theme.divider)
                        }
                        accessoryRow("ruler.fill", "Skirting", "\(Formatters.decimal(acc.skirtingLengthM, digits: 1)) m", Theme.ok)
                        Divider().background(Theme.divider)
                        accessoryRow("rectangle.portrait.and.arrow.right", "Thresholds", "\(acc.thresholdsCount) pc", Theme.cyan)
                        Divider().background(Theme.divider)
                        accessoryRow("circle.grid.cross", "Spacers", "\(acc.spacersCount) pc", Theme.textSecondary)
                        if acc.clipsCount > 0 {
                            Divider().background(Theme.divider)
                            accessoryRow("link", "Clips", "\(acc.clipsCount) pc", Theme.blue)
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Notes", icon: "info.circle")
                        bullet(room.subfloor.needsVaporBarrier
                               ? "This subfloor needs a vapor barrier under the underlay."
                               : "No vapor barrier required for this subfloor.")
                        bullet(room.subfloor.isHeated
                               ? "Use a low-tog underlay rated for underfloor heating."
                               : "Standard 2–3 mm underlay is fine here.")
                        bullet("Skirting excludes door openings; thresholds bridge gaps at doorways.")
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }

    private func accessoryRow(_ icon: String, _ title: String, _ value: String, _ tint: Color) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9).fill(tint.opacity(0.15)).frame(width: 36, height: 36)
                Image(systemName: icon).foregroundColor(tint)
            }
            Text(title).font(Theme.medium(15)).foregroundColor(Theme.textPrimary)
            Spacer()
            Text(value).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
        }
        .padding(.vertical, 4)
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Theme.blue).frame(width: 5, height: 5).padding(.top, 6)
            Text(text).font(Theme.body(13)).foregroundColor(Theme.textSecondary)
            Spacer(minLength: 0)
        }
    }
}
