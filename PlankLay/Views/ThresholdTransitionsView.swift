import SwiftUI

struct ThresholdTransitionsView: View {
    @EnvironmentObject var store: AppStore
    let roomID: UUID

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room)
            } else {
                EmptyStateView(icon: "rectangle.portrait.and.arrow.right", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Thresholds & Transitions", displayMode: .inline)
    }

    private func content(_ room: RoomProject) -> some View {
        let transitions = room.obstacles.filter { $0.kind == .doorway || $0.kind == .threshold }
        let longestRun = max(room.widthMM, room.lengthMM)
        let needsBreak = longestRun > 8000 || room.floorAreaM2 > 40
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                Card {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            StatTile(title: "Longest run", value: "\(Formatters.decimal(longestRun / 1000, digits: 1))", unit: "m", icon: "ruler", tint: Theme.blue)
                            StatTile(title: "Transitions", value: "\(transitions.count)", icon: "rectangle.portrait.and.arrow.right", tint: Theme.cyan)
                        }
                    }
                }

                if needsBreak {
                    WarningBanner(message: "This run is over 8 m / 40 m². Floating floors need an expansion break (movement profile) at the doorway or mid-span — don't run unbroken across it.", severity: .warning)
                } else {
                    WarningBanner(message: "Run length is within limits — a continuous floor with a profile at each doorway is fine.", severity: .info)
                }

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Transitions in this room", icon: "list.bullet")
                        if transitions.isEmpty {
                            Text("No doorways or thresholds yet. Add them in Obstacles & Pipes.")
                                .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                        } else {
                            ForEach(transitions) { t in
                                HStack(spacing: 12) {
                                    Image(systemName: t.kind.icon).foregroundColor(Theme.cyan).frame(width: 24)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(t.kind.label).font(Theme.medium(15)).foregroundColor(Theme.textPrimary)
                                        Text("\(Int(t.widthMM)) mm wide — needs a transition strip")
                                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        ActionButton(title: "Add a threshold", systemImage: "plus", kind: .secondary) {
                            store.addObstacle(to: roomID, Obstacle(kind: .threshold, widthMM: 900, lengthMM: 80, note: "Transition"))
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Rules of thumb", icon: "lightbulb")
                        bullet("Break the floor with a movement profile at every doorway between rooms.")
                        bullet("Keep the same expansion gap under the profile as around the walls.")
                        bullet("Match plank direction across a doorway only if you can keep the gap — otherwise use a T-bar.")
                        bullet("For runs over ~8 m in one direction, add an intermediate expansion joint.")
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Theme.cyan).frame(width: 5, height: 5).padding(.top, 6)
            Text(text).font(Theme.body(13)).foregroundColor(Theme.textSecondary)
            Spacer(minLength: 0)
        }
    }
}
