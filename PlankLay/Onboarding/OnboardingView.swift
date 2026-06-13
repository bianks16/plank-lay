import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    let onComplete: () -> Void

    @State private var page = 0
    @State private var floorType: FloorType = .laminate
    @State private var plankIndex: Int = 0
    @State private var direction: InstallDirection = .towardsWindow
    @State private var subfloor: Subfloor = .concreteScreed

    var body: some View {
        ZStack {
            FloorBackground(showPlanks: page >= 1)

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(Theme.medium(15))
                        .foregroundColor(Theme.textSecondary)
                        .padding(.horizontal, Theme.Space.l)
                        .padding(.top, Theme.Space.m)
                }

                // Pages
                ZStack {
                    pageContent
                        .id(page)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Dots
                HStack(spacing: 8) {
                    ForEach(0..<4) { i in
                        Capsule()
                            .fill(i == page ? Theme.blue : Theme.stroke)
                            .frame(width: i == page ? 24 : 8, height: 8)
                    }
                }
                .padding(.vertical, 14)

                // Primary
                ActionButton(title: primaryTitle,
                             systemImage: page == 3 ? "ruler.fill" : "arrow.right",
                             kind: page == 3 ? .wood : .primary) {
                    advance()
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
            }
        }
    }

    @ViewBuilder private var pageContent: some View {
        switch page {
        case 0: FloorTypePage(selection: $floorType)
        case 1: PlankSizePage(index: $plankIndex)
        case 2: DirectionPage(selection: $direction)
        default: SubfloorPage(selection: $subfloor)
        }
    }

    private var primaryTitle: String {
        switch page {
        case 0: return "Set Floor"
        case 1: return "Set Plank"
        case 2: return "Set Direction"
        default: return "Start Layout"
        }
    }

    private func advance() {
        if page < 3 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        let preset = Presets.planks[min(plankIndex, Presets.planks.count - 1)]
        store.setupFromOnboarding(floorType: floorType,
                                  subfloor: subfloor,
                                  direction: direction,
                                  plankLengthMM: preset.lengthMM,
                                  plankWidthMM: preset.widthMM)
        onComplete()
    }
}

// MARK: - O1 Floor type (tap → burst)

private struct FloorTypePage: View {
    @Binding var selection: FloorType
    @State private var burstKey = 0

    private let items = FloorType.allCases
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(spacing: 18) {
            OnboardHeader(icon: "square.grid.2x2.fill",
                          title: "Floor type",
                          subtitle: "Sets the expansion-gap rule, underlay and method.")

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(items) { item in
                    let active = item == selection
                    ZStack {
                        VStack(spacing: 10) {
                            Image(systemName: item.icon)
                                .font(.system(size: 30, weight: .semibold))
                                .foregroundColor(active ? .white : Theme.blue)
                            Text(item.label)
                                .font(Theme.semibold(14))
                                .foregroundColor(active ? .white : Theme.textPrimary)
                                .multilineTextAlignment(.center)
                            Text("gap \(Int(item.baseGapMM)) mm")
                                .font(Theme.caption(11))
                                .foregroundColor(active ? Color.white.opacity(0.85) : Theme.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(cardBg(active))
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(active ? Color.clear : Theme.stroke, lineWidth: 1))

                        if active { BurstView().id(burstKey) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = item }
                        burstKey += 1
                    }
                }
            }
            .padding(.horizontal, Theme.Space.l)

            Text(selection.method)
                .font(Theme.caption(13))
                .foregroundColor(Theme.textSecondary)
            Spacer()
        }
    }

    @ViewBuilder private func cardBg(_ active: Bool) -> some View {
        if active {
            RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.blueGradient)
        } else {
            RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface)
        }
    }
}

private struct BurstView: View {
    @State private var go = false
    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { i in
                let angle = Double(i) / 10.0 * 2 * .pi
                Circle()
                    .fill(Theme.cyan)
                    .frame(width: 6, height: 6)
                    .offset(x: go ? CGFloat(cos(angle)) * 60 : 0,
                            y: go ? CGFloat(sin(angle)) * 60 : 0)
                    .opacity(go ? 0 : 1)
            }
        }
        .onAppear { withAnimation(.easeOut(duration: 0.6)) { go = true } }
    }
}

// MARK: - O2 Plank size (horizontal drag to scrub presets)

private struct PlankSizePage: View {
    @Binding var index: Int
    @State private var dragAccum: CGFloat = 0

    private var preset: PlankPreset { Presets.planks[min(index, Presets.planks.count - 1)] }

    var body: some View {
        VStack(spacing: 20) {
            OnboardHeader(icon: "ruler.fill",
                          title: "Plank size",
                          subtitle: "Drag the board left / right to scrub presets.")

            // The board illustration scaled to its proportions
            GeometryReader { geo in
                let maxW = geo.size.width - 60
                let ratio = CGFloat(preset.widthMM / preset.lengthMM)
                let boardW = maxW
                let boardH = min(110, boardW * ratio * 2.2)
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.plankGradient)
                        .frame(width: boardW, height: boardH)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10).stroke(Theme.woodDeep.opacity(0.4), lineWidth: 1)
                        )
                        .shadow(color: Theme.woodGlow, radius: 12, y: 6)
                    HStack {
                        Image(systemName: "arrow.left").foregroundColor(.white.opacity(0.7))
                        Spacer()
                        Text(preset.label).font(Theme.semibold(16)).foregroundColor(.white)
                        Spacer()
                        Image(systemName: "arrow.right").foregroundColor(.white.opacity(0.7))
                    }
                    .padding(.horizontal, 22)
                    .frame(width: boardW)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture()
                        .onChanged { v in
                            dragAccum += v.translation.width - dragAccum
                        }
                        .onEnded { v in
                            let step = v.translation.width
                            if step < -30 { bump(1) }
                            else if step > 30 { bump(-1) }
                            dragAccum = 0
                        }
                )
            }
            .frame(height: 140)

            VStack(spacing: 6) {
                Text(preset.name).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                Text("Pack ≈ \(Formatters.decimal(preset.packAreaM2, digits: 2)) m² · \(preset.planksPerPack) planks")
                    .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
            }

            // Quick preset chips as a fallback for the drag
            ChipPicker(items: Array(0..<Presets.planks.count), selection: $index,
                       label: { Presets.planks[$0].label })
                .padding(.horizontal, Theme.Space.l)

            Spacer()
        }
    }

    private func bump(_ delta: Int) {
        let next = min(max(0, index + delta), Presets.planks.count - 1)
        if next != index {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { index = next }
        }
    }
}

// MARK: - O3 Direction (scroll-driven scaling)

private struct DirectionPage: View {
    @Binding var selection: InstallDirection
    private let items = InstallDirection.allCases

    var body: some View {
        VStack(spacing: 14) {
            OnboardHeader(icon: "location.north.line.fill",
                          title: "Direction",
                          subtitle: "Scroll the options — tap one to set the run.")

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 14) {
                    ForEach(items) { item in
                        GeometryReader { geo in
                            let midY = geo.frame(in: .global).midY
                            let screen = UIScreen.main.bounds.height
                            let dist = abs(midY - screen * 0.46)
                            let scale = max(0.9, 1.05 - dist / 1400)
                            DirectionCard(item: item, active: item == selection)
                                .scaleEffect(scale)
                                .onTapGesture {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { selection = item }
                                }
                        }
                        .frame(height: 92)
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.vertical, 8)
            }
        }
    }
}

private struct DirectionCard: View {
    let item: InstallDirection
    let active: Bool
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill((active ? Theme.blue : Theme.textMuted).opacity(0.15))
                    .frame(width: 50, height: 50)
                Image(systemName: item.icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(active ? Theme.blue : Theme.textSecondary)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(item.label).font(Theme.semibold(16)).foregroundColor(Theme.textPrimary)
                Text("Waste factor ≈ \(Int(item.wasteFactorPct))%")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            if active {
                Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.blue).font(.system(size: 20))
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(active ? Theme.blue : Theme.stroke, lineWidth: active ? 1.6 : 1))
    }
}

// MARK: - O4 Subfloor (horizontal drag knob)

private struct SubfloorPage: View {
    @Binding var selection: Subfloor
    private let items = Subfloor.allCases

    var body: some View {
        VStack(spacing: 22) {
            OnboardHeader(icon: "square.3.layers.3d.down.right",
                          title: "Subfloor",
                          subtitle: "Slide the marker — it sets underlay & limits.")

            GeometryReader { geo in
                let count = items.count
                let trackW = geo.size.width - 40
                let seg = trackW / CGFloat(count)
                let idx = items.firstIndex(of: selection) ?? 0
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.surfaceAlt).frame(height: 54)
                        .overlay(Capsule().stroke(Theme.stroke, lineWidth: 1))

                    Capsule().fill(Theme.blueGradient)
                        .frame(width: seg, height: 50)
                        .offset(x: CGFloat(idx) * seg + 2)
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: idx)

                    HStack(spacing: 0) {
                        ForEach(items) { item in
                            VStack(spacing: 3) {
                                Image(systemName: item.icon).font(.system(size: 16, weight: .semibold))
                                Text(item.label).font(Theme.caption(10)).lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .foregroundColor(item == selection ? .white : Theme.textSecondary)
                            .frame(width: seg)
                        }
                    }
                }
                .frame(width: trackW, height: 54)
                .position(x: geo.size.width / 2, y: 30)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            let local = v.location.x - 20
                            let i = max(0, min(count - 1, Int(local / seg)))
                            if items[i] != selection {
                                UISelectionFeedbackGenerator().selectionChanged()
                                selection = items[i]
                            }
                        }
                )
            }
            .frame(height: 64)
            .padding(.horizontal, Theme.Space.l)

            Card {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: selection.icon).foregroundColor(Theme.blue)
                    Text(selection.note).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                }
            }
            .padding(.horizontal, Theme.Space.l)

            Spacer()
        }
    }
}

// MARK: - Shared header

private struct OnboardHeader: View {
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(Theme.blue.opacity(0.12)).frame(width: 72, height: 72)
                Image(systemName: icon).font(.system(size: 32, weight: .semibold)).foregroundColor(Theme.blue)
            }
            Text(title).font(Theme.title(26)).foregroundColor(Theme.textPrimary)
            Text(subtitle)
                .font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .padding(.top, 10)
    }
}
