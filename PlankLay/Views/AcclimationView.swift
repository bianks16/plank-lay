import SwiftUI

struct AcclimationView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager
    let roomID: UUID

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room, binding: store.roomBinding(roomID))
            } else {
                EmptyStateView(icon: "clock", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Acclimation & Subfloor", displayMode: .inline)
    }

    private func content(_ room: RoomProject, binding: Binding<RoomProject>) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                // Acclimation
                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Board acclimation", subtitle: "Let boards adjust to room humidity", icon: "clock.badge.checkmark")
                        VStack(alignment: .leading, spacing: 6) {
                            Text("HOURS IN THE ROOM").font(Theme.caption(10)).foregroundColor(Theme.textMuted)
                            ChipPicker(items: Presets.acclimationOptions, selection: binding.acclimationHours, label: { "\($0) h" })
                        }

                        if let done = room.acclimationDoneDate {
                            if room.acclimationComplete {
                                statusLine("Acclimated", "Done \(Formatters.dateTime(done))", Theme.ok, "checkmark.circle.fill")
                            } else {
                                statusLine("Acclimating", "Ready \(Formatters.dateTime(done))", Theme.attention, "hourglass")
                            }
                            ActionButton(title: "Restart acclimation timer", systemImage: "arrow.clockwise", kind: .secondary) { start(room) }
                        } else {
                            ActionButton(title: "Start acclimation", systemImage: "play.fill") { start(room) }
                        }
                    }
                }

                // Subfloor checklist
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Subfloor readiness", icon: "checklist")
                        checkToggle("Level & flat (≤ 2 mm / 2 m)", binding.subfloorFlatChecked)
                        checkToggle("Dry (moisture checked)", binding.subfloorDryChecked)
                        checkToggle("Clean & primed", binding.subfloorCleanChecked)
                    }
                }

                // Verdict
                if room.readyToLay {
                    WarningBanner(message: "All set — boards are acclimated and the subfloor is ready. You can start laying.", severity: .info)
                } else {
                    WarningBanner(message: "Not ready yet: finish acclimation and tick every subfloor check before laying.", severity: .warning)
                }

                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Subfloor requirements", icon: "ruler")
                        bullet("Flatness within 2 mm over a 2 m straightedge.")
                        bullet(room.subfloor == .concreteScreed ? "Concrete must be fully cured and below 2% moisture (CM)." : "Check wood subfloor is dry and screwed down — no squeaks.")
                        bullet(room.subfloor.isHeated ? "Run the heating, then cool it down before laying; use heating-rated underlay." : "Prime dusty surfaces so the underlay sits flat.")
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }

    private func start(_ room: RoomProject) {
        notifications.requestAuthorization { _ in
            store.startAcclimation(roomID: roomID)
        }
    }

    private func statusLine(_ title: String, _ detail: String, _ color: Color, _ icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(color).font(.system(size: 20))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                Text(detail).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            Spacer()
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(color.opacity(0.10)))
    }

    private func checkToggle(_ title: String, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title).font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
        }
        .toggleStyle(SwitchToggleStyle(tint: Theme.ok))
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Theme.blue).frame(width: 5, height: 5).padding(.top, 6)
            Text(text).font(Theme.body(13)).foregroundColor(Theme.textSecondary)
            Spacer(minLength: 0)
        }
    }
}
