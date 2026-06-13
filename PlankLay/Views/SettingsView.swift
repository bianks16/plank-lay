import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager

    @AppStorage(DefaultsKey.themeMode) private var themeModeRaw = ThemeMode.system.rawValue
    @AppStorage(DefaultsKey.areaUnit) private var areaUnitRaw = AreaUnit.squareMeters.rawValue
    @AppStorage(DefaultsKey.currencySymbol) private var currency = "$"

    @State private var showReset = false
    @State private var exportURL: URL?
    @State private var showShare = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                // Appearance
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Appearance", icon: "paintbrush")
                        ChipPicker(items: ThemeMode.allCases,
                                   selection: Binding(get: { ThemeMode(rawValue: themeModeRaw) ?? .system },
                                                      set: { themeModeRaw = $0.rawValue }),
                                   label: { $0.label }, icon: { $0.icon })
                    }
                }

                // Units & currency
                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Units & currency", icon: "ruler")
                        VStack(alignment: .leading, spacing: 6) {
                            Text("AREA UNIT").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            ChipPicker(items: AreaUnit.allCases,
                                       selection: Binding(get: { AreaUnit(rawValue: areaUnitRaw) ?? .squareMeters },
                                                          set: { areaUnitRaw = $0.rawValue }),
                                       label: { $0.label })
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CURRENCY").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            ChipPicker(items: Presets.currencySymbols, selection: $currency, label: { $0 })
                        }
                    }
                }

                // Notifications
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Notifications",
                                      subtitle: notifications.isAuthorized ? "Enabled" : "Not enabled",
                                      icon: "bell")
                        if notifications.isAuthorized {
                            ActionButton(title: "Send a test notification", systemImage: "bell.badge", kind: .secondary) {
                                notifications.sendTest()
                            }
                        } else {
                            ActionButton(title: "Enable notifications", systemImage: "bell.fill") {
                                notifications.requestAuthorization()
                            }
                        }
                    }
                }

                // Reference
                Card {
                    VStack(spacing: 4) {
                        NavigationLink(destination: GapRulesReferenceView()) {
                            LinkRow(icon: "ruler", title: "Gap & Stagger Rules", subtitle: "Reference values", tint: Theme.wood)
                                .padding(.vertical, 6)
                        }.buttonStyle(PlainButtonStyle())
                        Divider().background(Theme.divider)
                        NavigationLink(destination: PlankPresetsView()) {
                            LinkRow(icon: "rectangle.split.3x1", title: "Plank Presets", subtitle: "\(Presets.planks.count) sizes", tint: Theme.blue)
                                .padding(.vertical, 6)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }

                // Data
                Card {
                    VStack(spacing: 12) {
                        SectionHeader(title: "Data", icon: "externaldrive")
                        ActionButton(title: "Export backup (JSON)", systemImage: "square.and.arrow.up", kind: .secondary) { exportBackup() }
                        if store.rooms.isEmpty {
                            ActionButton(title: "Add a demo room", systemImage: "wand.and.stars", kind: .secondary) { store.addDemoRoom() }
                        }
                        ActionButton(title: "Reset all data", systemImage: "trash", kind: .danger) { showReset = true }
                    }
                }

                Text("Plank Lay v1.0 · Lay it floating, lay it right.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                    .padding(.top, 4)
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Settings", displayMode: .inline)
        .onAppear { notifications.refreshStatus() }
        .actionSheet(isPresented: $showReset) {
            ActionSheet(title: Text("Reset all data?"),
                        message: Text("Every room, photo, reminder and price will be erased."),
                        buttons: [.destructive(Text("Erase everything")) { store.resetAll() }, .cancel()])
        }
        .sheet(isPresented: $showShare) {
            if let url = exportURL { ShareSheet(items: [url]) }
        }
    }

    private func exportBackup() {
        guard let data = store.exportData() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("PlankLay-Backup.json")
        try? data.write(to: url, options: [.atomic])
        exportURL = url
        showShare = true
    }
}

struct PlankPresetsView: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.s) {
                ForEach(Presets.planks) { p in
                    Card {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8).fill(Theme.plankGradient).frame(width: 54, height: 30)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.name).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                                Text(p.label).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(Formatters.decimal(p.packAreaM2, digits: 2)) m²").font(Theme.medium(13)).foregroundColor(Theme.textPrimary)
                                Text("\(p.planksPerPack)/pack").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Plank Presets", displayMode: .inline)
    }
}
