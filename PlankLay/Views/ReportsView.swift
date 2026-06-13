import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage(DefaultsKey.currencySymbol) private var currency = "$"
    @AppStorage(DefaultsKey.areaUnit) private var areaUnitRaw = AreaUnit.squareMeters.rawValue

    @State private var shareURL: URL?
    @State private var showShare = false

    private var areaUnit: AreaUnit { AreaUnit(rawValue: areaUnitRaw) ?? .squareMeters }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                if store.rooms.isEmpty {
                    EmptyStateView(icon: "doc.text",
                                   title: "Nothing to report",
                                   message: "Add rooms in the Planner to build a material spec and export a PDF.")
                        .padding(.top, 20)
                } else {
                    // Project totals
                    Card {
                        VStack(spacing: 12) {
                            SectionHeader(title: "Project spec", subtitle: "\(store.rooms.count) rooms", icon: "doc.text.fill")
                            HStack(spacing: 10) {
                                StatTile(title: "Area", value: areaUnit.display(store.totalAreaM2).components(separatedBy: " ").first ?? "0", unit: areaUnit.label, icon: "ruler", tint: Theme.wood)
                                StatTile(title: "Packs", value: "\(store.totalPacks)", icon: "shippingbox", tint: Theme.blue)
                                StatTile(title: "Cost", value: Formatters.money(store.totalCost(), symbol: currency), icon: "dollarsign.circle", tint: Theme.ok)
                            }
                            ActionButton(title: "Export PDF", systemImage: "square.and.arrow.up") { exportPDF() }
                        }
                    }

                    // Per-room
                    ForEach(store.rooms) { room in
                        roomSpec(room)
                    }
                }
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Reports", displayMode: .inline)
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private func roomSpec(_ room: RoomProject) -> some View {
        let layout = room.layout
        let est = room.estimate(costBook: store.costBook)
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(room.name).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    StatusBadge(text: room.status.label, color: room.status.color)
                }
                InfoRow(label: "Floor", value: "\(room.floorType.short) · \(room.direction.label)")
                InfoRow(label: "Area", value: Formatters.area(layout.floorAreaM2))
                InfoRow(label: "Board packs", value: "\(layout.packsNeeded)")
                InfoRow(label: "Underlay", value: Formatters.area(est.accessories.underlayAreaM2))
                InfoRow(label: "Skirting", value: "\(Formatters.decimal(est.accessories.skirtingLengthM, digits: 1)) m")
                InfoRow(label: "Waste", value: Formatters.percent(layout.realizedWastePct))
                Divider().background(Theme.divider)
                InfoRow(label: "Room cost", value: Formatters.money(est.grandTotal, symbol: currency), bold: true)
            }
        }
    }

    private func exportPDF() {
        if let url = PDFReport.generate(rooms: store.rooms, costBook: store.costBook, currency: currency) {
            shareURL = url
            showShare = true
        }
    }
}
