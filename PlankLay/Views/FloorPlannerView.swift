import SwiftUI

struct FloorPlannerView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage(DefaultsKey.areaUnit) private var areaUnitRaw = AreaUnit.squareMeters.rawValue
    @State private var showAddRoom = false

    private var areaUnit: AreaUnit { AreaUnit(rawValue: areaUnitRaw) ?? .squareMeters }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                summary

                if store.rooms.isEmpty {
                    EmptyStateView(icon: "square.split.2x2",
                                   title: "No rooms yet",
                                   message: "Add a room and Plank Lay builds the row layout, gaps and pack count for a floating floor.",
                                   actionTitle: "Add Room") { showAddRoom = true }
                        .padding(.top, 30)
                } else {
                    HStack {
                        SectionHeader(title: "Rooms", subtitle: "\(store.rooms.count) in this project", icon: "list.bullet")
                        Spacer()
                    }
                    ForEach(store.rooms) { room in
                        NavigationLink(destination: RoomDetailView(roomID: room.id)) {
                            RoomCardView(room: room, areaUnit: areaUnit)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Floor Planner", displayMode: .inline)
        .navigationBarItems(trailing:
            Button(action: { showAddRoom = true }) {
                Image(systemName: "plus.circle.fill").font(.system(size: 20)).foregroundColor(Theme.blue)
            }
        )
        .sheet(isPresented: $showAddRoom) {
            AddRoomView().environmentObject(store)
        }
    }

    private var summary: some View {
        Card {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    StatTile(title: "Rooms", value: "\(store.rooms.count)", icon: "square.split.2x2", tint: Theme.blue)
                    StatTile(title: "Area", value: areaUnit.display(store.totalAreaM2).components(separatedBy: " ").first ?? "0",
                             unit: areaUnit.label, icon: "ruler", tint: Theme.wood)
                    StatTile(title: "Packs", value: "\(store.totalPacks)", icon: "shippingbox", tint: Theme.ok)
                }
                ActionButton(title: "Add Room", systemImage: "plus") { showAddRoom = true }
            }
        }
    }
}

struct RoomCardView: View {
    let room: RoomProject
    var areaUnit: AreaUnit = .squareMeters

    var body: some View {
        let layout = room.layout
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(room.name).font(Theme.heading(18)).foregroundColor(Theme.textPrimary)
                        Text("\(Int(room.widthMM)) × \(Int(room.lengthMM)) mm · \(room.floorType.short)")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    StatusBadge(text: room.status.label, color: room.status.color, icon: room.status.icon)
                }

                RoomDiagramView(room: room, height: 150)

                HStack(spacing: 8) {
                    MiniStat(icon: "rectangle.split.3x1", text: "\(layout.totalRowCount) rows")
                    MiniStat(icon: "shippingbox", text: "\(layout.packsNeeded) packs")
                    MiniStat(icon: "ruler", text: areaUnit.display(layout.floorAreaM2))
                }

                if layout.lastRowIsNarrow && !layout.isBalanced {
                    WarningBanner(message: "Narrow last row (\(Int(layout.lastRowWidthMM)) mm). Open Row Layout to shift the start.", severity: .warning)
                }
            }
        }
    }
}

struct MiniStat: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 11, weight: .semibold)).foregroundColor(Theme.blue)
            Text(text).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
        }
        .padding(.horizontal, 9).padding(.vertical, 6)
        .background(Capsule().fill(Theme.surfaceAlt))
    }
}
