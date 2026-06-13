import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case planner, tools, reports, history, settings
    var id: Int { rawValue }

    var icon: String {
        switch self {
        case .planner: return "square.split.2x2"
        case .tools: return "wrench.and.screwdriver"
        case .reports: return "doc.text"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "gearshape"
        }
    }
    var label: String {
        switch self {
        case .planner: return "Planner"
        case .tools: return "Tools"
        case .reports: return "Reports"
        case .history: return "Activity"
        case .settings: return "Settings"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selection: AppTab
    var badge: Int = 0

    @ViewBuilder private func badgeView(for tab: AppTab) -> some View {
        if tab == .planner && badge > 0 {
            Text("\(badge)")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white)
                .padding(3)
                .frame(minWidth: 15)
                .background(Circle().fill(Theme.attention))
                .offset(x: 10, y: -8)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let active = selection == tab
                Button(action: {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selection = tab }
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            if active {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.blue.opacity(0.14))
                                    .frame(width: 46, height: 32)
                            }
                            Image(systemName: tab.icon)
                                .font(.system(size: 18, weight: active ? .semibold : .regular))
                                .foregroundColor(active ? Theme.blue : Theme.textMuted)
                                .overlay(badgeView(for: tab), alignment: .topTrailing)
                        }
                        .frame(height: 32)
                        Text(tab.label)
                            .font(.system(size: 10, weight: active ? .semibold : .medium, design: .rounded))
                            .foregroundColor(active ? Theme.blue : Theme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(.top, 8)  // tab bar layout
        .padding(.bottom, 2)
        .padding(.horizontal, 6)
        .background(
            Theme.surface
                .overlay(Rectangle().fill(Theme.divider).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
