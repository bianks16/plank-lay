import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager

    @State private var kind: ReminderKind = .acclimation
    @State private var title: String = ReminderKind.acclimation.label
    @State private var repeatsDaily = false
    @State private var date = Date().addingTimeInterval(3600)

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                if !notifications.isAuthorized {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "bell.slash").foregroundColor(Theme.attention)
                                Text("Notifications are off").font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                            }
                            Text("Allow notifications so Plank Lay can remind you about acclimation, moisture checks and buying spare packs.")
                                .font(Theme.body(13)).foregroundColor(Theme.textSecondary)
                            ActionButton(title: "Enable notifications", systemImage: "bell.fill") {
                                notifications.requestAuthorization()
                            }
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "New reminder", icon: "plus.circle")
                        ChipPicker(items: ReminderKind.allCases, selection: $kind, label: { $0.label }, icon: { $0.icon })
                            .onChange(of: kind) { k in title = k.label }
                        LabeledTextField(title: "Title", text: $title, placeholder: "Reminder title")
                        Toggle(isOn: $repeatsDaily) {
                            Text("Repeat daily").font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
                        }
                        .toggleStyle(SwitchToggleStyle(tint: Theme.blue))
                        DatePicker("",
                                   selection: $date,
                                   displayedComponents: repeatsDaily ? [.hourAndMinute] : [.date, .hourAndMinute])
                            .labelsHidden()
                            .datePickerStyle(CompactDatePickerStyle())
                        ActionButton(title: "Schedule reminder", systemImage: "bell.badge") { add() }
                    }
                }

                if store.reminders.isEmpty {
                    Card {
                        Text("No reminders scheduled yet.")
                            .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                    }
                } else {
                    Card {
                        VStack(spacing: 0) {
                            SectionHeader(title: "Scheduled", subtitle: "\(store.reminders.count)", icon: "list.bullet")
                                .padding(.bottom, 6)
                            ForEach(store.reminders) { r in
                                reminderRow(r)
                                if r.id != store.reminders.last?.id { Divider().background(Theme.divider) }
                            }
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Reminders", displayMode: .inline)
        .onAppear { notifications.refreshStatus() }
    }

    private func reminderRow(_ r: ReminderItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9).fill(Theme.wood.opacity(0.15)).frame(width: 36, height: 36)
                Image(systemName: r.kind.icon).foregroundColor(Theme.wood)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(r.title.isEmpty ? r.kind.label : r.title).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                Text(r.repeatsDaily ? "Daily at \(timeString(hour: r.hour, minute: r.minute))" : Formatters.dateTime(r.fireDate))
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { r.isEnabled }, set: { store.toggleReminder(r, on: $0) }))
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Theme.ok))
            Button(action: { store.deleteReminder(r) }) {
                Image(systemName: "trash").foregroundColor(Theme.defect)
            }
        }
        .padding(.vertical, 8)
    }

    private func add() {
        hideKeyboard()
        notifications.requestAuthorization { _ in
            var r = ReminderItem(kind: kind, title: title, body: kind.defaultBody,
                                 fireDate: date, repeatsDaily: repeatsDaily)
            let comp = Calendar.current.dateComponents([.hour, .minute], from: date)
            r.hour = comp.hour ?? 9
            r.minute = comp.minute ?? 0
            store.addReminder(r)
        }
    }

    private func timeString(hour: Int, minute: Int) -> String {
        String(format: "%02d:%02d", hour, minute)
    }
}
