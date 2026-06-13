import SwiftUI

struct RowLayoutView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room, binding: store.roomBinding(roomID))
            } else {
                EmptyStateView(icon: "rectangle.split.3x1", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Row Layout", displayMode: .inline)
    }

    private func content(_ room: RoomProject, binding: Binding<RoomProject>) -> some View {
        let layout = room.layout
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                RoomDiagramView(room: room, height: 230)

                // Narrow last-row handling
                if layout.lastRowIsNarrow && !layout.isBalanced {
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Theme.attention)
                                Text("Narrow last row").font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                            }
                            Text("The last row is only \(Int(layout.lastRowWidthMM)) mm — thinner than ⅓ of a plank (\(Int(layout.narrowThresholdMM)) mm). Thin edge strips crack and look off. Shift the start so both edges are \(Int(layout.recommendedFirstRowWidthMM)) mm.")
                                .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                            ActionButton(title: "Shift start to balance rows", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right") {
                                binding.wrappedValue.shiftFirstRow = true
                            }
                        }
                    }
                } else if layout.isBalanced {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.ok)
                                Text("Start shifted").font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                            }
                            Text("First and last rows balanced to \(Int(layout.recommendedFirstRowWidthMM)) mm each.")
                                .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                            ActionButton(title: "Reset to full first row", systemImage: "arrow.uturn.backward", kind: .secondary) {
                                binding.wrappedValue.shiftFirstRow = false
                            }
                        }
                    }
                }

                // Row widths
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Row widths", subtitle: "\(layout.totalRowCount) rows across \(Int(layout.usableWidthMM)) mm", icon: "rectangle.split.3x1")
                        RowWidthBar(layout: layout, plankWidth: room.plankWidthMM)
                        HStack(spacing: 10) {
                            StatTile(title: "First row", value: "\(Int(layout.firstRowWidthMM.rounded()))", unit: "mm", icon: "rectangle.lefthalf.inset.filled", tint: Theme.blue)
                            StatTile(title: "Full rows", value: "\(layout.fullRowCount)", icon: "rectangle.split.3x1", tint: Theme.wood)
                            StatTile(title: "Last row", value: "\(Int((layout.isBalanced ? layout.balancedLastRowWidthMM : layout.lastRowWidthMM).rounded()))", unit: "mm",
                                     icon: "rectangle.righthalf.inset.filled",
                                     tint: layout.lastRowIsNarrow && !layout.isBalanced ? Theme.attention : Theme.ok)
                        }
                    }
                }

                // Stagger
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Joint stagger", subtitle: "Offset between end-joints of neighbouring rows", icon: "arrow.left.arrow.right")
                        ChipPicker(items: StaggerPattern.allCases, selection: binding.staggerPattern, label: { $0.label })
                        InfoRow(label: "Step between rows", value: Formatters.mm(layout.staggerStepMM))
                        InfoRow(label: "Minimum required", value: Formatters.mm(layout.effectiveMinStaggerMM))
                        HStack {
                            Image(systemName: layout.staggerMeetsMinimum ? "checkmark.seal.fill" : "xmark.seal.fill")
                                .foregroundColor(layout.staggerMeetsMinimum ? Theme.ok : Theme.defect)
                            Text(layout.staggerMeetsMinimum ? "Stagger meets the minimum offset." : "Stagger is below the minimum — pick another pattern.")
                                .font(Theme.body(13)).foregroundColor(Theme.textSecondary)
                        }
                    }
                }

                // Per-row end planks
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Planks per row", icon: "ruler")
                        InfoRow(label: "Planks each row", value: "\(layout.planksPerRow)")
                        InfoRow(label: "End cut per row", value: Formatters.mm(layout.endCutMM))
                        InfoRow(label: "Usable offcut", value: Formatters.mm(layout.offcutMM))
                        Toggle(isOn: binding.reuseOffcuts) {
                            Text("Reuse offcuts to start next rows").font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
                        }
                        .toggleStyle(SwitchToggleStyle(tint: Theme.blue))
                        if room.reuseOffcuts {
                            Text("Saves about \(layout.planksSavedByReuse) planks across the room.")
                                .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }
}

struct RowWidthBar: View {
    let layout: LayoutResult
    let plankWidth: Double

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 1.5) {
                ForEach(layout.rows) { row in
                    let frac = CGFloat(row.widthMM / max(1, plankWidth))
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color(for: row))
                        .frame(width: max(3, segWidth(geo.size.width) * frac))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 38)
    }

    private func segWidth(_ total: CGFloat) -> CGFloat {
        let count = CGFloat(max(1, layout.rows.count))
        return (total - count * 1.5) / count
    }

    private func color(for row: RowSpec) -> Color {
        let isLast = row.index == layout.rows.count - 1
        if isLast && layout.lastRowIsNarrow && !layout.isBalanced { return Theme.attention }
        if row.isCut { return Theme.woodHi }
        return Theme.wood
    }
}
