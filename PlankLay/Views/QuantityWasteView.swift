import SwiftUI

struct QuantityWasteView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room, binding: store.roomBinding(roomID))
            } else {
                EmptyStateView(icon: "shippingbox", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Quantity & Waste", displayMode: .inline)
    }

    private func content(_ room: RoomProject, binding: Binding<RoomProject>) -> some View {
        let layout = room.layout
        let plankArea = room.plankLengthMM / 1000 * room.plankWidthMM / 1000
        let purchased = Double(layout.packsNeeded * room.planksPerPack) * plankArea
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                // Hero packs
                Card {
                    VStack(spacing: 6) {
                        Text("BOARD PACKS NEEDED").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        Text("\(layout.packsNeeded)")
                            .font(.system(size: 56, weight: .heavy, design: .rounded))
                            .foregroundColor(Theme.blue)
                        Text("\(layout.planksWithWaste) planks · pack of \(room.planksPerPack)")
                            .font(Theme.medium(14)).foregroundColor(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }

                // Coverage bar
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Coverage vs floor", icon: "chart.bar")
                        coverageRow("Floor area", layout.floorAreaM2, purchased, Theme.wood)
                        coverageRow("You buy", purchased, purchased, Theme.blue)
                        HStack {
                            Text("Realized waste").font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                            Spacer()
                            Text(Formatters.percent(layout.realizedWastePct))
                                .font(Theme.semibold(15)).foregroundColor(wasteColor(layout.realizedWastePct))
                        }
                    }
                }

                // Direction (affects waste)
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Cut allowance", subtitle: "Straight ~7% · diagonal ~15%", icon: "scissors")
                        ChipPicker(items: InstallDirection.allCases, selection: binding.direction, label: { $0.label }, icon: { $0.icon })
                        InfoRow(label: "Waste factor", value: Formatters.percent(layout.wasteFactorPct))
                        if room.shape == .lShaped { InfoRow(label: "L-shape add", value: "+3%") }
                        Toggle(isOn: binding.reuseOffcuts) {
                            Text("Reuse offcuts from row ends").font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
                        }
                        .toggleStyle(SwitchToggleStyle(tint: Theme.blue))
                    }
                }

                // Breakdown
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Breakdown", icon: "list.number")
                        InfoRow(label: "Floor area", value: Formatters.area(layout.floorAreaM2))
                        InfoRow(label: "Planks (raw layout)", value: "\(layout.totalFullPlanks)")
                        InfoRow(label: "Saved by offcut reuse", value: "−\(layout.planksSavedByReuse)", valueColor: Theme.ok)
                        InfoRow(label: "With waste factor", value: "\(layout.planksWithWaste)")
                        InfoRow(label: "Planks per pack", value: "\(room.planksPerPack)")
                        Divider().background(Theme.divider)
                        InfoRow(label: "Packs to buy", value: "\(layout.packsNeeded)", bold: true)
                        InfoRow(label: "Saw cuts", value: "\(layout.cutsCount)")
                    }
                }

                WarningBanner(message: "Buy one full pack from the same batch as a spare — dye lots vary and a single damaged board can stall the job.", severity: .info)
            }
            .padding(Theme.Space.m)
        }
    }

    private func coverageRow(_ label: String, _ value: Double, _ maxValue: Double, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                Spacer()
                Text(Formatters.area(value)).font(Theme.medium(13)).foregroundColor(Theme.textPrimary)
            }
            MiniBar(value: maxValue > 0 ? value / maxValue : 0, color: color)
        }
    }

    private func wasteColor(_ pct: Double) -> Color {
        if pct <= 12 { return Theme.ok }
        if pct <= 22 { return Theme.attention }
        return Theme.defect
    }
}
