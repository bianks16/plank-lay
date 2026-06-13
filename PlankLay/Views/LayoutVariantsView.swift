import SwiftUI

struct LayoutVariantsView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room, binding: store.roomBinding(roomID))
            } else {
                EmptyStateView(icon: "arrow.triangle.branch", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Layout Variants", displayMode: .inline)
    }

    private func content(_ room: RoomProject, binding: Binding<RoomProject>) -> some View {
        let variants = room.variants()
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                RoomDiagramView(room: room, height: 200)

                Text("Compare how each direction uses material. Lower packs, waste and cuts is cheaper; a balanced last row looks better.")
                    .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                    .padding(.horizontal, 4)

                ForEach(variants) { v in
                    VariantCard(variant: v,
                                isCurrent: v.direction == room.direction,
                                onApply: {
                                    binding.wrappedValue.direction = v.direction
                                })
                }
            }
            .padding(Theme.Space.m)
        }
    }
}

private struct VariantCard: View {
    let variant: VariantSummary
    let isCurrent: Bool
    let onApply: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: variant.direction.icon).foregroundColor(Theme.blue)
                    Text(variant.direction.label).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    if variant.isRecommended {
                        StatusBadge(text: "Best value", color: Theme.ok, icon: "star.fill")
                    }
                }
                HStack(spacing: 10) {
                    StatTile(title: "Packs", value: "\(variant.packsNeeded)", icon: "shippingbox", tint: Theme.blue)
                    StatTile(title: "Waste", value: "\(Int(variant.wastePct.rounded()))", unit: "%", icon: "scissors", tint: Theme.orange)
                    StatTile(title: "Cuts", value: "\(variant.cuts)", icon: "scissors.badge.ellipsis", tint: Theme.wood)
                }
                HStack {
                    Image(systemName: variant.lastRowOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(variant.lastRowOK ? Theme.ok : Theme.attention)
                    Text(variant.lastRowOK ? "Last row is fine" : "Last row would be narrow")
                        .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                    Spacer()
                }
                if isCurrent {
                    HStack {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.blue)
                        Text("Current choice").font(Theme.semibold(14)).foregroundColor(Theme.blue)
                    }
                } else {
                    ActionButton(title: "Use this direction", systemImage: "arrow.right.circle", kind: .secondary, action: onApply)
                }
            }
        }
    }
}
