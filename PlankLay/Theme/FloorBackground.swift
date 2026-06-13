import SwiftUI

/// A faint top-down "blueprint" backdrop: blue layout grid + a few amber plank
/// strips and a dashed perimeter gap. Used behind splash and onboarding.
struct FloorBackground: View {
    var showPlanks: Bool = true
    var gridSpacing: CGFloat = 34

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            GeometryReader { geo in
                ZStack {
                    // Blueprint grid
                    GridPattern(spacing: gridSpacing)
                        .stroke(Theme.blue.opacity(0.07), lineWidth: 0.8)

                    if showPlanks {
                        // A soft band of amber planks across the lower third
                        PlankBand(rows: 4, plankLength: 120)
                            .fill(Theme.wood.opacity(0.10))
                            .frame(height: geo.size.height * 0.36)
                            .position(x: geo.size.width / 2, y: geo.size.height * 0.78)
                    }

                    // Dashed cyan perimeter gap
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .inset(by: 18)
                        .stroke(style: StrokeStyle(lineWidth: 1.2, dash: [6, 5]))
                        .foregroundColor(Theme.cyan.opacity(0.18))
                }
            }
            .ignoresSafeArea()
        }
    }
}

struct GridPattern: Shape {
    var spacing: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        var x = rect.minX
        while x <= rect.maxX {
            p.move(to: CGPoint(x: x, y: rect.minY))
            p.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += spacing
        }
        var y = rect.minY
        while y <= rect.maxY {
            p.move(to: CGPoint(x: rect.minX, y: y))
            p.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += spacing
        }
        return p
    }
}

struct PlankBand: Shape {
    var rows: Int
    var plankLength: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let rowH = rect.height / CGFloat(max(1, rows))
        for r in 0..<rows {
            let y = rect.minY + CGFloat(r) * rowH
            let offset = (r % 2 == 0) ? CGFloat(0) : plankLength / 2
            var x = rect.minX - plankLength + offset
            while x < rect.maxX {
                let plankRect = CGRect(x: x + 2, y: y + 2, width: plankLength - 4, height: rowH - 4)
                p.addRoundedRect(in: plankRect, cornerSize: CGSize(width: 3, height: 3))
                x += plankLength
            }
        }
        return p
    }
}
