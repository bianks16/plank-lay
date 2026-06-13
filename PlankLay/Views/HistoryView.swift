import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: AppStore
    @State private var showClear = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                NavigationLink(destination: RemindersView()) {
                    Card {
                        LinkRow(icon: "bell.badge", title: "Reminders",
                                subtitle: "\(store.reminders.count) scheduled",
                                tint: Theme.wood)
                    }
                }
                .buttonStyle(PlainButtonStyle())

                HStack {
                    SectionHeader(title: "Activity", subtitle: "Recent project events", icon: "clock.arrow.circlepath")
                    Spacer()
                    if !store.history.isEmpty {
                        Button(action: { showClear = true }) {
                            Text("Clear").font(Theme.caption(13)).foregroundColor(Theme.defect)
                        }
                    }
                }

                if store.history.isEmpty {
                    EmptyStateView(icon: "clock.arrow.circlepath",
                                   title: "No activity yet",
                                   message: "Adding rooms, laying floors and logging defects will show up here.")
                        .padding(.top, 10)
                } else {
                    Card {
                        VStack(spacing: 0) {
                            ForEach(store.history) { event in
                                HStack(alignment: .top, spacing: 12) {
                                    ZStack {
                                        Circle().fill(event.kind.color.opacity(0.15)).frame(width: 34, height: 34)
                                        Image(systemName: event.kind.icon)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundColor(event.kind.color)
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.text).font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
                                        Text(Formatters.dateTime(event.date)).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 9)
                                if event.id != store.history.last?.id { Divider().background(Theme.divider) }
                            }
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Activity", displayMode: .inline)
        .actionSheet(isPresented: $showClear) {
            ActionSheet(title: Text("Clear all activity?"), buttons: [
                .destructive(Text("Clear")) { store.clearHistory() },
                .cancel()
            ])
        }
    }
}
