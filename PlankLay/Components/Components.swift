import SwiftUI

// MARK: - Keyboard dismissal (iOS 14 safe)

extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    /// Tap anywhere on the background to dismiss the keyboard.
    func dismissKeyboardOnTap() -> some View {
        self.onTapGesture { hideKeyboard() }
    }
}

// MARK: - Card

struct Card<Content: View>: View {
    var padding: CGFloat = Theme.Space.m
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .fill(Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 1)
            )
            .shadow(color: Theme.shadow, radius: 10, x: 0, y: 4)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Space.s) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.blue)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(Theme.heading(17))
                    .foregroundColor(Theme.textPrimary)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(Theme.caption(12))
                        .foregroundColor(Theme.textSecondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Buttons

enum ButtonKind { case primary, secondary, wood, danger, ghost }

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct ActionButton: View {
    let title: String
    var systemImage: String? = nil
    var kind: ButtonKind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                if let img = systemImage {
                    Image(systemName: img).font(.system(size: 15, weight: .semibold))
                }
                Text(title).font(Theme.semibold(16))
            }
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, fullWidth ? 0 : 20)
            .foregroundColor(foreground)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .stroke(strokeColor, lineWidth: kind == .ghost ? 1.4 : 0)
            )
            .shadow(color: shadowColor, radius: 10, x: 0, y: 5)
        }
        .buttonStyle(PressableStyle())
    }

    @ViewBuilder private var background: some View {
        switch kind {
        case .primary: Theme.blueGradient
        case .wood: Theme.woodGradient
        case .secondary: Theme.secondaryBtnBg
        case .danger: LinearGradient(colors: [Color(hex: 0xF87171), Color(hex: 0xEF4444)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .ghost: Color.clear
        }
    }
    private var foreground: Color {
        switch kind {
        case .primary, .danger: return .white
        case .wood: return Theme.woodBtnText
        case .secondary: return Theme.secondaryBtnText
        case .ghost: return Theme.blue
        }
    }
    private var strokeColor: Color { kind == .ghost ? Theme.blue.opacity(0.5) : .clear }
    private var shadowColor: Color {
        switch kind {
        case .primary: return Theme.blueGlow
        case .wood: return Theme.woodGlow
        default: return .clear
        }
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let title: String
    let value: String
    var unit: String? = nil
    var icon: String
    var tint: Color = Theme.blue

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(tint)
                Text(title.uppercased())
                    .font(Theme.caption(10))
                    .foregroundColor(Theme.textMuted)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.textPrimary)
                if let unit = unit {
                    Text(unit).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Space.s + 2)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous)
                .fill(Theme.surfaceAlt)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous)
                .stroke(Theme.stroke, lineWidth: 1)
        )
    }
}

// MARK: - Status badge / pill

struct StatusBadge: View {
    let text: String
    let color: Color
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 10, weight: .bold))
            }
            Text(text).font(Theme.caption(11))
        }
        .foregroundColor(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(color.opacity(0.14)))
    }
}

// MARK: - Info row

struct InfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = Theme.textPrimary
    var bold: Bool = false

    var body: some View {
        HStack {
            Text(label).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
            Spacer()
            Text(value)
                .font(bold ? Theme.semibold(15) : Theme.medium(14))
                .foregroundColor(valueColor)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Warning banner

struct WarningBanner: View {
    let message: String
    var severity: WarnSeverity = .warning

    private var color: Color {
        switch severity {
        case .info: return Theme.blue
        case .warning: return Theme.attention
        case .error: return Theme.defect
        }
    }
    private var icon: String {
        switch severity {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.octagon.fill"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(color)
            Text(message)
                .font(Theme.body(13))
                .foregroundColor(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous)
                .fill(color.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous)
                .stroke(color.opacity(0.35), lineWidth: 1)
        )
    }
}

// MARK: - Number field (Double binding)

struct NumberField: View {
    let title: String
    @Binding var value: Double
    var unit: String = "mm"
    var digits: Int = 0

    @State private var text: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title.uppercased())
                .font(Theme.caption(10))
                .foregroundColor(Theme.textMuted)
            HStack {
                TextField("0", text: $text, onEditingChanged: { editing in
                    if !editing { commit() }
                }, onCommit: { commit() })
                    .keyboardType(.decimalPad)
                    .font(Theme.semibold(17))
                    .foregroundColor(Theme.textPrimary)
                Text(unit).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
        .onAppear { syncText() }
        .onChange(of: value) { _ in if text.isEmpty { syncText() } }
    }

    private func syncText() {
        text = digits == 0 ? String(Int(value.rounded())) : Formatters.decimal(value, digits: digits)
    }
    private func commit() {
        let cleaned = text.replacingOccurrences(of: ",", with: ".")
        if let v = Double(cleaned) { value = v }
        syncText()
    }
}

// MARK: - Labeled text field

struct LabeledTextField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title.uppercased())
                .font(Theme.caption(10))
                .foregroundColor(Theme.textMuted)
            TextField(placeholder, text: $text)
                .font(Theme.semibold(16))
                .foregroundColor(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
    }
}

// MARK: - Chip selector (generic enum)

struct ChipPicker<T: Hashable>: View {
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    let active = item == selection
                    Button(action: {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selection = item }
                    }) {
                        HStack(spacing: 6) {
                            if let icon = icon {
                                Image(systemName: icon(item)).font(.system(size: 12, weight: .semibold))
                            }
                            Text(label(item)).font(Theme.semibold(14))
                        }
                        .foregroundColor(active ? .white : Theme.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(chipBackground(active))
                        .overlay(Capsule().stroke(active ? Color.clear : Theme.stroke, lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder private func chipBackground(_ active: Bool) -> some View {
        if active {
            Capsule().fill(Theme.blueGradient)
        } else {
            Capsule().fill(Theme.surfaceAlt)
        }
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Theme.blue.opacity(0.10)).frame(width: 92, height: 92)
                Image(systemName: icon)
                    .font(.system(size: 38, weight: .light))
                    .foregroundColor(Theme.blue)
            }
            Text(title).font(Theme.heading(18)).foregroundColor(Theme.textPrimary)
            Text(message)
                .font(Theme.body(14))
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            if let actionTitle = actionTitle, let action = action {
                ActionButton(title: actionTitle, systemImage: "plus", fullWidth: false, action: action)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - Navigation row

struct LinkRow: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    var tint: Color = Theme.blue
    var badge: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(0.14))
                    .frame(width: 38, height: 38)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                if let subtitle = subtitle {
                    Text(subtitle).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if let badge = badge {
                StatusBadge(text: badge, color: tint)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.textMuted)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Mini bar (for charts, iOS 14 safe)

struct MiniBar: View {
    let value: Double      // 0...1
    let color: Color
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.bgDepth)
                Capsule().fill(color)
                    .frame(width: max(0, min(1, value)) * geo.size.width)
            }
        }
        .frame(height: height)
    }
}
