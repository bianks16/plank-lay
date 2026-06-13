import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var tab: AppTab = .planner

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .planner:  stack { FloorPlannerView() }
                case .tools:    stack { ToolsHubView() }
                case .reports:  stack { ReportsView() }
                case .history:  stack { HistoryView() }
                case .settings: stack { SettingsView() }
                }
            }
            .padding(.bottom, 56)

            CustomTabBar(selection: $tab, badge: store.attentionRoomCount)
        }
    }

    private func stack<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        NavigationView { content() }
            .navigationViewStyle(StackNavigationViewStyle())
    }
}
