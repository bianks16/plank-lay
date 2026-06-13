import SwiftUI

struct ToolsHubView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedRoomID: UUID?

    private var activeID: UUID? { selectedRoomID ?? store.rooms.first?.id }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                if store.rooms.isEmpty {
                    EmptyStateView(icon: "wrench.and.screwdriver",
                                   title: "No rooms yet",
                                   message: "Add a room in the Planner, then use these tools to compare layouts and prep the subfloor.")
                        .padding(.top, 20)
                } else {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Room", subtitle: "Pick which room these tools apply to", icon: "square.split.2x2")
                            ChipPicker(items: store.rooms.map { $0.id },
                                       selection: Binding(get: { activeID ?? UUID() },
                                                          set: { selectedRoomID = $0 }),
                                       label: { id in store.room(id)?.name ?? "Room" })
                        }
                    }

                    if let id = activeID {
                        Card {
                            VStack(spacing: 4) {
                                navRow("arrow.triangle.branch", "Layout Variants", "Compare directions by waste", Theme.blue) { LayoutVariantsView(roomID: id) }
                                Divider().background(Theme.divider)
                                navRow("clock.badge.checkmark", "Acclimation & Subfloor", "Timer + readiness checklist", Theme.attention) { AcclimationView(roomID: id) }
                                Divider().background(Theme.divider)
                                navRow("rectangle.portrait.and.arrow.right", "Thresholds & Transitions", "Doorways & expansion breaks", Theme.cyan) { ThresholdTransitionsView(roomID: id) }
                            }
                        }
                    }
                }

                Card {
                    VStack(spacing: 4) {
                        SectionHeader(title: "Reference", icon: "book")
                            .padding(.bottom, 6)
                        navRow("ruler", "Gap & Stagger Rules", "Recommended values by floor", Theme.wood) { GapRulesReferenceView() }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Tools", displayMode: .inline)
    }

    private func navRow<D: View>(_ icon: String, _ title: String, _ subtitle: String, _ tint: Color, @ViewBuilder destination: () -> D) -> some View {
        NavigationLink(destination: destination()) {
            LinkRow(icon: icon, title: title, subtitle: subtitle, tint: tint).padding(.vertical, 6)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct GapRulesReferenceView: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Base expansion gap", subtitle: "Per floor type, before area/heating", icon: "arrow.left.and.right")
                        ForEach(FloorType.allCases) { ft in
                            HStack {
                                Image(systemName: ft.icon).foregroundColor(Theme.blue).frame(width: 24)
                                Text(ft.label).font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
                                Spacer()
                                Text("\(Int(ft.baseGapMM)) mm").font(Theme.semibold(14)).foregroundColor(Theme.cyan)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Adjustments", icon: "plus.forwardslash.minus")
                        InfoRow(label: "Area 20–40 m²", value: "+2 mm")
                        InfoRow(label: "Area > 40 m²", value: "+5 mm")
                        InfoRow(label: "Underfloor heating", value: "×1.5 (min 12 mm)")
                        InfoRow(label: "Per running metre", value: "≥ 1.5 mm/m")
                        InfoRow(label: "Practical cap", value: "20 mm")
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Joint stagger", icon: "arrow.left.arrow.right")
                        InfoRow(label: "Minimum offset", value: "≥ ⅓ plank or 300 mm")
                        InfoRow(label: "⅓ step", value: "Most common")
                        InfoRow(label: "½ brick bond", value: "Strong look, more waste")
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Waste allowance", icon: "scissors")
                        InfoRow(label: "Straight lay", value: "~7%")
                        InfoRow(label: "Diagonal lay", value: "~15%")
                        InfoRow(label: "L-shaped room", value: "+3%")
                        InfoRow(label: "Last row rule", value: "≥ ⅓ plank width")
                    }
                }
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Gap & Stagger Rules", displayMode: .inline)
    }
}
