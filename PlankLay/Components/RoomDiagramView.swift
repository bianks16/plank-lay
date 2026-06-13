import SwiftUI

// MARK: - Room outline shape (rectangle or L)

struct RoomOutlineShape: Shape {
    let room: RoomProject
    let roomRect: CGRect

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = roomRect
        if room.shape == .rectangle {
            p.addRect(r)
        } else {
            let nW = min(r.width * 0.9, room.notchWidthMM / max(1, room.widthMM) * r.width)
            let nH = min(r.height * 0.9, room.notchLengthMM / max(1, room.lengthMM) * r.height)
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - nW, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX - nW, y: r.minY + nH))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY + nH))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.closeSubpath()
        }
        return p
    }
}

// MARK: - Room diagram

struct RoomDiagramView: View {
    let room: RoomProject
    var height: CGFloat = 240
    var showArrow: Bool = true
    var showObstacles: Bool = true

    var body: some View {
        GeometryReader { geo in
            diagram(in: geo.size)
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                .fill(Theme.bgSecondary)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                .stroke(Theme.stroke, lineWidth: 1)
        )
    }

    private func diagram(in size: CGSize) -> some View {
        let layout = room.layout
        let pad: CGFloat = 26
        let availW = max(10, size.width - pad * 2)
        let availH = max(10, size.height - pad * 2)
        let W = max(1, room.widthMM)
        let L = max(1, room.lengthMM)
        let scale = min(availW / W, availH / L)
        let w = W * scale
        let h = L * scale
        let roomRect = CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)
        let gapPt = max(2, CGFloat(layout.gap.perimeterGapMM) * scale)
        let usable = roomRect.insetBy(dx: gapPt, dy: gapPt)

        let vertical = isVertical
        let shape = RoomOutlineShape(room: room, roomRect: roomRect)

        return ZStack {
            // Subfloor
            shape.fill(Theme.surfaceAlt)

            // Planks fill (clipped to room)
            Path { $0.addRect(usable) }
                .fill(Theme.plankGradient)
                .clipShape(shape)
                .opacity(0.92)

            // Narrow last-row highlight
            if layout.lastRowIsNarrow && !layout.isBalanced, let nr = narrowRect(layout, usable, scale, vertical) {
                Path { $0.addRect(nr) }
                    .fill(Theme.attention.opacity(0.55))
                    .clipShape(shape)
            }

            // Diagonal vs straight plank lines
            if room.direction == .diagonal {
                diagonalLines(usable)
                    .stroke(Theme.woodDeep.opacity(0.5), lineWidth: 1)
                    .clipShape(shape)
            } else {
                plankJoints(layout, usable, scale, vertical)
                    .stroke(Theme.woodDeep.opacity(0.55), lineWidth: 1)
                    .clipShape(shape)
                rowSeparators(layout, usable, scale, vertical)
                    .stroke(Theme.blue.opacity(0.55), lineWidth: 1.2)
                    .clipShape(shape)
            }

            // Expansion gap (dashed cyan around usable area)
            Path { $0.addRect(usable) }
                .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                .foregroundColor(Theme.cyan)

            // Room border
            shape.stroke(Theme.textSecondary.opacity(0.7), lineWidth: 2)

            // Obstacles
            if showObstacles {
                obstacleMarkers(roomRect, usable, scale)
            }

            // Direction arrow + window
            if showArrow {
                directionArrow(roomRect)
            }
        }
    }

    private var isVertical: Bool {
        switch room.direction {
        case .towardsWindow: return true
        case .alongLongWall: return room.lengthMM >= room.widthMM
        case .diagonal: return true
        }
    }

    // MARK: Line builders

    private func plankJoints(_ layout: LayoutResult, _ usable: CGRect, _ scale: CGFloat, _ vertical: Bool) -> Path {
        var path = Path()
        let pl = CGFloat(room.plankLengthMM) * scale
        guard pl > 2 else { return path }

        let acrossMin = vertical ? usable.minX : usable.minY
        let alongMin = vertical ? usable.minY : usable.minX
        let alongMax = vertical ? usable.maxY : usable.maxX

        func pt(_ across: CGFloat, _ along: CGFloat) -> CGPoint {
            vertical ? CGPoint(x: across, y: along) : CGPoint(x: along, y: across)
        }

        var across = acrossMin
        for row in layout.rows {
            let stripW = CGFloat(row.widthMM) * scale
            let offset = CGFloat(row.startOffsetMM).truncatingRemainder(dividingBy: CGFloat(room.plankLengthMM)) * scale
            var jy = alongMin + (pl - offset.truncatingRemainder(dividingBy: pl))
            if jy - pl > alongMin { jy -= pl }
            while jy < alongMax - 1 {
                if jy > alongMin + 1 {
                    path.move(to: pt(across, jy))
                    path.addLine(to: pt(across + stripW, jy))
                }
                jy += pl
            }
            across += stripW
        }
        return path
    }

    private func rowSeparators(_ layout: LayoutResult, _ usable: CGRect, _ scale: CGFloat, _ vertical: Bool) -> Path {
        var path = Path()
        let acrossMin = vertical ? usable.minX : usable.minY
        let alongMin = vertical ? usable.minY : usable.minX
        let alongMax = vertical ? usable.maxY : usable.maxX
        func pt(_ across: CGFloat, _ along: CGFloat) -> CGPoint {
            vertical ? CGPoint(x: across, y: along) : CGPoint(x: along, y: across)
        }
        var across = acrossMin
        for (i, row) in layout.rows.enumerated() {
            across += CGFloat(row.widthMM) * scale
            if i < layout.rows.count - 1 {
                path.move(to: pt(across, alongMin))
                path.addLine(to: pt(across, alongMax))
            }
        }
        return path
    }

    private func diagonalLines(_ usable: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 16
        let total = usable.width + usable.height
        var d = -usable.height
        while d < usable.width {
            path.move(to: CGPoint(x: usable.minX + d, y: usable.minY))
            path.addLine(to: CGPoint(x: usable.minX + d + usable.height, y: usable.maxY))
            d += step
        }
        _ = total
        return path
    }

    private func narrowRect(_ layout: LayoutResult, _ usable: CGRect, _ scale: CGFloat, _ vertical: Bool) -> CGRect? {
        guard let last = layout.rows.last, layout.hasPartialRow else { return nil }
        let stripW = CGFloat(last.widthMM) * scale
        if vertical {
            return CGRect(x: usable.maxX - stripW, y: usable.minY, width: stripW, height: usable.height)
        } else {
            return CGRect(x: usable.minX, y: usable.maxY - stripW, width: usable.width, height: stripW)
        }
    }

    // MARK: Obstacles

    private func obstacleMarkers(_ roomRect: CGRect, _ usable: CGRect, _ scale: CGFloat) -> some View {
        ZStack {
            ForEach(Array(room.obstacles.enumerated()), id: \.element.id) { idx, ob in
                let pos = obstaclePosition(idx, ob, roomRect, usable)
                let oW = max(10, CGFloat(ob.widthMM) * scale)
                let oH = max(10, CGFloat(ob.lengthMM) * scale)
                ZStack {
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .foregroundColor(Theme.cyan)
                        .frame(width: oW + 10, height: oH + 10)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Theme.textSecondary.opacity(0.85))
                        .frame(width: oW, height: oH)
                    Image(systemName: ob.kind.icon)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                }
                .position(pos)
            }
        }
    }

    private func obstaclePosition(_ idx: Int, _ ob: Obstacle, _ roomRect: CGRect, _ usable: CGRect) -> CGPoint {
        switch ob.kind {
        case .doorway, .threshold:
            let frac = CGFloat(idx % 3 + 1) / 4.0
            return CGPoint(x: roomRect.minX + roomRect.width * frac, y: roomRect.maxY)
        case .pipe:
            return CGPoint(x: usable.minX + 18 + CGFloat(idx % 3) * 26, y: usable.minY + 18)
        case .column:
            return CGPoint(x: usable.midX, y: usable.midY)
        case .niche:
            let frac = CGFloat(idx % 3 + 1) / 4.0
            return CGPoint(x: roomRect.maxX, y: roomRect.minY + roomRect.height * frac)
        }
    }

    // MARK: Direction arrow

    private func directionArrow(_ roomRect: CGRect) -> some View {
        let center = CGPoint(x: roomRect.midX, y: roomRect.midY)
        let len = min(roomRect.width, roomRect.height) * 0.28
        let angle: CGFloat
        switch room.direction {
        case .towardsWindow: angle = -90      // up
        case .alongLongWall: angle = isVertical ? -90 : 0
        case .diagonal: angle = -45
        }
        let rad = Double(angle) * .pi / 180
        let cosv = CGFloat(cos(rad))
        let sinv = CGFloat(sin(rad))
        let tip = CGPoint(x: center.x + cosv * len, y: center.y + sinv * len)
        let tail = CGPoint(x: center.x - cosv * len * 0.5, y: center.y - sinv * len * 0.5)

        return ZStack {
            ArrowShape(from: tail, to: tip)
                .stroke(Theme.cyan, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            // window marker near the tip (towards the light)
            Image(systemName: "sun.max.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(Theme.cyan)
                .padding(4)
                .background(Circle().fill(Theme.bgSecondary))
                .position(tip)
        }
    }
}

// Arrow path with a head.
struct ArrowShape: Shape {
    let from: CGPoint
    let to: CGPoint
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: from)
        p.addLine(to: to)
        let angle = atan2(Double(to.y - from.y), Double(to.x - from.x))
        let headLen: CGFloat = 10
        let a1 = angle + .pi * 0.82
        let a2 = angle - .pi * 0.82
        p.move(to: to)
        p.addLine(to: CGPoint(x: to.x + CGFloat(cos(a1)) * headLen, y: to.y + CGFloat(sin(a1)) * headLen))
        p.move(to: to)
        p.addLine(to: CGPoint(x: to.x + CGFloat(cos(a2)) * headLen, y: to.y + CGFloat(sin(a2)) * headLen))
        return p
    }
}
