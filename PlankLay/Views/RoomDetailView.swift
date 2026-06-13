import SwiftUI

struct RoomDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let roomID: UUID
    @State private var showDelete = false

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room)
            } else {
                EmptyStateView(icon: "questionmark.square.dashed", title: "Room not found", message: "It may have been deleted.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle(store.room(roomID)?.name ?? "Room", displayMode: .inline)
        .navigationBarItems(trailing: Button(action: { showDelete = true }) {
            Image(systemName: "trash").foregroundColor(Theme.defect)
        })
        .actionSheet(isPresented: $showDelete) {
            ActionSheet(title: Text("Delete this room?"),
                        message: Text("Layout, photos and defects will be removed."),
                        buttons: [
                            .destructive(Text("Delete")) { deleteRoom() },
                            .cancel()
                        ])
        }
    }

    private func content(_ room: RoomProject) -> some View {
        let layout = room.layout
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                RoomDiagramView(room: room, height: 230)

                // Status
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Status", icon: room.status.icon)
                        ChipPicker(items: RoomStatus.allCases,
                                   selection: Binding(get: { room.status },
                                                      set: { store.setStatus(roomID, $0) }),
                                   label: { $0.label }, icon: { $0.icon })
                    }
                }

                // Quick stats
                Card {
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            StatTile(title: "Area", value: Formatters.decimal(layout.floorAreaM2, digits: 2), unit: "m²", icon: "ruler", tint: Theme.wood)
                            StatTile(title: "Rows", value: "\(layout.totalRowCount)", icon: "rectangle.split.3x1", tint: Theme.blue)
                            StatTile(title: "Packs", value: "\(layout.packsNeeded)", icon: "shippingbox", tint: Theme.ok)
                        }
                        HStack(spacing: 10) {
                            StatTile(title: "Perimeter gap", value: "\(Int(layout.gap.perimeterGapMM))", unit: "mm", icon: "arrow.left.and.right", tint: Theme.cyan)
                            StatTile(title: "Waste", value: "\(Int(layout.realizedWastePct.rounded()))", unit: "%", icon: "scissors", tint: Theme.orange)
                            StatTile(title: "Last row", value: "\(Int((layout.isBalanced ? layout.balancedLastRowWidthMM : layout.lastRowWidthMM).rounded()))", unit: "mm",
                                     icon: "rectangle.righthalf.inset.filled", tint: layout.lastRowIsNarrow && !layout.isBalanced ? Theme.attention : Theme.textSecondary)
                        }
                    }
                }

                ForEach(layout.warnings) { w in
                    WarningBanner(message: w.message, severity: w.severity)
                }

                // Tools
                Card {
                    VStack(spacing: 4) {
                        SectionHeader(title: "Plan this room", icon: "wrench.and.screwdriver")
                            .padding(.bottom, 6)
                        navRow("rectangle.split.3x1", "Row Layout", "First/last row, stagger", Theme.blue) { RowLayoutView(roomID: roomID) }
                        Divider().background(Theme.divider)
                        navRow("arrow.left.and.right", "Expansion Gaps", "Perimeter & obstacle gaps", Theme.cyan) { ExpansionGapsView(roomID: roomID) }
                        Divider().background(Theme.divider)
                        navRow("pipe.and.drop", "Obstacles & Pipes", "\(room.obstacles.count) added", Theme.textSecondary) { ObstaclesView(roomID: roomID) }
                        Divider().background(Theme.divider)
                        navRow("shippingbox", "Quantity & Waste", "\(layout.packsNeeded) packs", Theme.ok) { QuantityWasteView(roomID: roomID) }
                        Divider().background(Theme.divider)
                        navRow("square.3.layers.3d", "Underlay & Accessories", "Underlay, skirting, clips", Theme.wood) { UnderlayAccessoriesView(roomID: roomID) }
                    }
                }

                Card {
                    VStack(spacing: 4) {
                        SectionHeader(title: "Site work", icon: "hammer")
                            .padding(.bottom, 6)
                        navRow("clock.badge.checkmark", "Acclimation & Subfloor", acclimationSubtitle(room), Theme.attention) { AcclimationView(roomID: roomID) }
                        Divider().background(Theme.divider)
                        navRow("dollarsign.circle", "Cost Estimate", Formatters.money(room.estimate(costBook: store.costBook).grandTotal, symbol: currency), Theme.ok) { CostEstimateView(roomID: roomID) }
                        Divider().background(Theme.divider)
                        navRow("photo.on.rectangle", "Photo Progress", "\(room.photos.count) photos", Theme.blue) { PhotoProgressView(roomID: roomID) }
                        Divider().background(Theme.divider)
                        navRow("exclamationmark.triangle", "Defect Notes", "\(room.defects.count) logged", room.defects.isEmpty ? Theme.textSecondary : Theme.defect) { DefectNoteView(roomID: roomID) }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }

    private var currency: String { UserDefaults.standard.string(forKey: DefaultsKey.currencySymbol) ?? "$" }

    private func acclimationSubtitle(_ room: RoomProject) -> String {
        if room.readyToLay { return "Ready to lay" }
        if room.acclimationStart != nil { return room.acclimationComplete ? "Acclimated — check subfloor" : "Acclimating…" }
        return "Not started"
    }

    private func navRow<D: View>(_ icon: String, _ title: String, _ subtitle: String, _ tint: Color, @ViewBuilder destination: () -> D) -> some View {
        NavigationLink(destination: destination()) {
            LinkRow(icon: icon, title: title, subtitle: subtitle, tint: tint)
                .padding(.vertical, 6)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func deleteRoom() {
        guard let room = store.room(roomID) else { return }
        store.deleteRoom(room)
        presentationMode.wrappedValue.dismiss()
    }
}
