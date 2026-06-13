import SwiftUI

struct AddRoomView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    @State private var draft = RoomProject(name: "")
    @State private var plankIndex = 0
    @State private var doorways = 0
    @State private var didInit = false

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    RoomDiagramView(room: previewRoom, height: 200)

                    Card {
                        VStack(spacing: 14) {
                            LabeledTextField(title: "Room name", text: $draft.name, placeholder: "Living room")
                            HStack(spacing: 12) {
                                NumberField(title: "Width", value: $draft.widthMM, unit: "mm")
                                NumberField(title: "Length", value: $draft.lengthMM, unit: "mm")
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("SHAPE").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                                ChipPicker(items: RoomShape.allCases, selection: $draft.shape,
                                           label: { $0.label }, icon: { $0.icon })
                            }
                            if draft.shape == .lShaped {
                                HStack(spacing: 12) {
                                    NumberField(title: "Notch width", value: $draft.notchWidthMM, unit: "mm")
                                    NumberField(title: "Notch length", value: $draft.notchLengthMM, unit: "mm")
                                }
                            }
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Floor & layout", icon: "square.grid.2x2")
                            labeled("FLOOR TYPE") {
                                ChipPicker(items: FloorType.allCases, selection: $draft.floorType,
                                           label: { $0.short }, icon: { $0.icon })
                            }
                            labeled("SUBFLOOR") {
                                ChipPicker(items: Subfloor.allCases, selection: $draft.subfloor,
                                           label: { $0.label }, icon: { $0.icon })
                            }
                            labeled("DIRECTION") {
                                ChipPicker(items: InstallDirection.allCases, selection: $draft.direction,
                                           label: { $0.label }, icon: { $0.icon })
                            }
                            labeled("PLANK") {
                                ChipPicker(items: Array(0..<Presets.planks.count), selection: $plankIndex,
                                           label: { Presets.planks[$0].label })
                            }
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Transitions", subtitle: "Doorways to other rooms", icon: "door.left.hand.open")
                            Stepper("Doorways: \(doorways)", value: $doorways, in: 0...8)
                                .font(Theme.medium(15))
                        }
                    }

                    layoutPreview

                    ActionButton(title: "Save Room", systemImage: "checkmark") { save() }
                }
                .padding(Theme.Space.m)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationBarTitle("Add Room", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { dismiss() }.foregroundColor(Theme.textSecondary))
            .onAppear(perform: initDraft)
            .onChange(of: plankIndex) { i in
                let p = Presets.planks[i]
                draft.plankLengthMM = p.lengthMM
                draft.plankWidthMM = p.widthMM
                draft.packAreaM2 = p.packAreaM2
                draft.planksPerPack = p.planksPerPack
            }
        }
    }

    private var previewRoom: RoomProject {
        var r = draft
        r.obstacles = (0..<doorways).map { _ in Obstacle(kind: .doorway, widthMM: 900, lengthMM: 80) }
        return r
    }

    private var layoutPreview: some View {
        let layout = previewRoom.layout
        return Card {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    StatTile(title: "Area", value: Formatters.decimal(layout.floorAreaM2, digits: 2), unit: "m²", icon: "ruler", tint: Theme.wood)
                    StatTile(title: "Rows", value: "\(layout.totalRowCount)", icon: "rectangle.split.3x1", tint: Theme.blue)
                    StatTile(title: "Packs", value: "\(layout.packsNeeded)", icon: "shippingbox", tint: Theme.ok)
                }
                if layout.lastRowIsNarrow {
                    WarningBanner(message: layout.warnings.first(where: { $0.code == .lastRowTooNarrow })?.message ?? "Narrow last row.", severity: .warning)
                }
            }
        }
    }

    @ViewBuilder private func labeled<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(Theme.caption(10)).foregroundColor(Theme.textMuted)
            content()
        }
    }

    private func initDraft() {
        guard !didInit else { return }
        didInit = true
        draft = store.makeDefaultRoom(name: "")
        plankIndex = Presets.planks.firstIndex(where: {
            abs($0.lengthMM - draft.plankLengthMM) < 1 && abs($0.widthMM - draft.plankWidthMM) < 1
        }) ?? 0
    }

    private func save() {
        var room = draft
        if room.name.trimmingCharacters(in: .whitespaces).isEmpty {
            room.name = "Room \(store.rooms.count + 1)"
        }
        room.obstacles = (0..<doorways).map { i in
            Obstacle(kind: .doorway, widthMM: 900, lengthMM: 80, note: "Doorway \(i + 1)")
        }
        store.addRoom(room)
        dismiss()
    }

    private func dismiss() { presentationMode.wrappedValue.dismiss() }
}
