import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    // Lifecycle
    @State private var isVisible = true
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    // Staged reveals
    @State private var showGrid = false
    @State private var wave: CGFloat = 0       // 0…1 plank-laying sweep
    @State private var showGap = false
    @State private var showArrow = false
    @State private var showLogo = false
    @State private var exiting = false

    // Looping
    @State private var pulse = false

    private let rows = 5
    private let cols = 6
    private let areaW: CGFloat = 230
    private let areaH: CGFloat = 150

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            // Layer 1 — blueprint grid
            GridPattern(spacing: 30)
                .stroke(Theme.blue.opacity(showGrid ? 0.08 : 0), lineWidth: 0.8)
                .ignoresSafeArea()

            VStack(spacing: 28) {
                // Layer 2 — planks + gap + arrow
                ZStack {
                    plankField

                    // Expansion gap (dashed)
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(style: StrokeStyle(lineWidth: 1.6, dash: [6, 5]))
                        .foregroundColor(Theme.cyan.opacity(showGap ? 0.9 : 0))
                        .frame(width: areaW + 22, height: areaH + 22)

                    // Direction arrow toward the window (top)
                    arrow
                        .opacity(showArrow ? 1 : 0)
                        .offset(y: showArrow ? 0 : 10)
                }
                .frame(width: areaW + 60, height: areaH + 60)

                // Layer 3 — logo + title
                VStack(spacing: 8) {
                    Text("Plank Lay")
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .foregroundColor(Theme.textPrimary)
                    Text("Lay it floating, lay it right.")
                        .font(Theme.medium(15))
                        .foregroundColor(Theme.textSecondary)
                }
                .opacity(showLogo ? 1 : 0)
                .scaleEffect(showLogo ? 1 : 0.85)
                .offset(y: showLogo ? 0 : 14)
            }
            .scaleEffect(exiting ? 1.12 : 1)
            .opacity(exiting ? 0 : 1)
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: Planks

    private var plankField: some View {
        let total = rows * cols
        let pw = areaW / CGFloat(cols)
        let ph = areaH / CGFloat(rows)
        return ZStack(alignment: .topLeading) {
            ForEach(0..<total, id: \.self) { i in
                let col = i % cols
                let row = i / cols
                let order = CGFloat(col) + CGFloat(row) * 0.35   // sweep mostly L→R
                let threshold = order / CGFloat(cols + 2)
                let appear = max(0, min(1, (wave - threshold) * 6))
                let stagger = (row % 2 == 0) ? CGFloat(0) : pw * 0.4
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Theme.plankGradient)
                    .frame(width: pw - 3, height: ph - 3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(Theme.woodDeep.opacity(0.25), lineWidth: 0.6)
                    )
                    .opacity(Double(appear))
                    .offset(x: CGFloat(col) * pw + stagger - 12 * (1 - appear),
                            y: CGFloat(row) * ph)
            }
        }
        .frame(width: areaW, height: areaH, alignment: .topLeading)
    }

    private var arrow: some View {
        VStack(spacing: 2) {
            Image(systemName: "sun.max.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Theme.cyan)
                .scaleEffect(pulse ? 1.15 : 0.95)
                .shadow(color: Theme.cyan.opacity(pulse ? 0.6 : 0.2), radius: pulse ? 8 : 3)
            Image(systemName: "arrow.up")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(Theme.cyan)
        }
        .offset(y: -(areaH / 2) - 8)
    }

    // MARK: Coordinator

    private func start() {
        isVisible = true
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulse = true }

        elapsed = 0
        let t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            elapsed += 0.05
            tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isVisible else { return }
        if elapsed >= 0.1 && !showGrid {
            withAnimation(.easeOut(duration: 0.6)) { showGrid = true }
        }
        if elapsed >= 0.35 && wave == 0 {
            withAnimation(.easeInOut(duration: 1.0)) { wave = 1 }
        }
        if elapsed >= 0.6 && !showGap {
            withAnimation(.easeInOut(duration: 0.6)) { showGap = true }
        }
        if elapsed >= 1.1 && !showArrow {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { showArrow = true }
        }
        if elapsed >= 1.7 && !showLogo {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { showLogo = true }
        }
        if elapsed >= 2.6 && !exiting {
            withAnimation(.easeIn(duration: 0.4)) { exiting = true }
        }
        if elapsed >= 3.0 {
            timer?.invalidate(); timer = nil
            onFinish()
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        showGrid = false; wave = 0; showGap = false
        showArrow = false; showLogo = false; exiting = false; pulse = false
        elapsed = 0
    }
}
