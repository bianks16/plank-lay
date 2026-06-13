import UIKit

enum PDFReport {

    /// Renders a flooring specification PDF for the given rooms and returns a temp file URL.
    static func generate(rooms: [RoomProject], costBook: CostBook, currency: String) -> URL? {
        let pageW: CGFloat = 595   // A4 @ 72dpi
        let pageH: CGFloat = 842
        let margin: CGFloat = 40
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)

        let blue = UIColor(hex: 0x2666E6)
        let wood = UIColor(hex: 0xC9852F)
        let ink = UIColor(hex: 0x142239)
        let grey = UIColor(hex: 0x44587A)

        func attr(_ size: CGFloat, _ color: UIColor, bold: Bool = false) -> [NSAttributedString.Key: Any] {
            [.font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size),
             .foregroundColor: color]
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("PlankLay-Report.pdf")

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                func newPageIfNeeded(_ need: CGFloat) {
                    if y + need > pageH - margin {
                        ctx.beginPage(); y = margin
                    }
                }
                func line(_ text: String, _ a: [NSAttributedString.Key: Any], indent: CGFloat = 0, gap: CGFloat = 4) {
                    let rect = CGRect(x: margin + indent, y: y, width: pageW - 2 * margin - indent, height: 1000)
                    let h = (text as NSString).boundingRect(
                        with: CGSize(width: rect.width, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: a, context: nil).height
                    newPageIfNeeded(h + gap)
                    (text as NSString).draw(in: CGRect(x: rect.origin.x, y: y, width: rect.width, height: h + 2), withAttributes: a)
                    y += h + gap
                }
                func rule() {
                    newPageIfNeeded(12)
                    let path = UIBezierPath()
                    path.move(to: CGPoint(x: margin, y: y))
                    path.addLine(to: CGPoint(x: pageW - margin, y: y))
                    UIColor(hex: 0xDCE6F2).setStroke()
                    path.lineWidth = 1
                    path.stroke()
                    y += 12
                }

                // Header
                line("Plank Lay", attr(28, blue, bold: true), gap: 2)
                line("Floor laying specification", attr(13, grey))
                line("Generated \(Formatters.date(Date()))", attr(11, grey), gap: 10)
                rule()

                var totalArea = 0.0
                var totalPacks = 0
                var grandCost = 0.0

                for room in rooms {
                    let r = room.layout
                    let est = room.estimate(costBook: costBook)
                    totalArea += r.floorAreaM2
                    totalPacks += r.packsNeeded
                    grandCost += est.grandTotal

                    line(room.name, attr(18, ink, bold: true), gap: 6)
                    line("\(Int(room.widthMM)) × \(Int(room.lengthMM)) mm · \(room.shape.label) · \(Formatters.area(r.floorAreaM2))", attr(12, grey))
                    line("\(room.floorType.label) · \(room.direction.label) · plank \(Int(room.plankLengthMM))×\(Int(room.plankWidthMM)) mm", attr(12, grey), gap: 8)

                    line("Layout", attr(13, blue, bold: true), gap: 4)
                    line("Rows: \(r.totalRowCount)  (full \(r.fullRowCount) + last \(Int(r.lastRowWidthMM.rounded())) mm)", attr(12, ink), indent: 8)
                    line("Perimeter gap: \(Int(r.gap.perimeterGapMM)) mm · obstacle gap: \(Int(r.gap.obstacleGapMM)) mm", attr(12, ink), indent: 8)
                    line("Stagger: \(room.staggerPattern.label) (min \(Int(r.effectiveMinStaggerMM)) mm)", attr(12, ink), indent: 8)
                    if r.lastRowIsNarrow {
                        line("⚠︎ Narrow last row — shift start to \(Int(r.recommendedFirstRowWidthMM.rounded())) mm", attr(12, UIColor(hex: 0xF59E0B), bold: true), indent: 8)
                    }
                    line("Waste factor: \(Int(r.wasteFactorPct))%  ·  realized \(Int(r.realizedWastePct.rounded()))%", attr(12, ink), indent: 8, gap: 8)

                    line("Materials", attr(13, wood, bold: true), gap: 4)
                    line("Board packs: \(r.packsNeeded)  (\(r.planksWithWaste) planks)", attr(12, ink), indent: 8)
                    line("Underlay: \(Formatters.area(est.accessories.underlayAreaM2))", attr(12, ink), indent: 8)
                    if est.accessories.vaporBarrierAreaM2 > 0 {
                        line("Vapor barrier: \(Formatters.area(est.accessories.vaporBarrierAreaM2))", attr(12, ink), indent: 8)
                    }
                    line("Skirting: \(Formatters.decimal(est.accessories.skirtingLengthM, digits: 1)) m", attr(12, ink), indent: 8)
                    if est.accessories.thresholdsCount > 0 {
                        line("Thresholds: \(est.accessories.thresholdsCount)", attr(12, ink), indent: 8)
                    }
                    line("Spacers: \(est.accessories.spacersCount)", attr(12, ink), indent: 8, gap: 8)

                    line("Room total: \(Formatters.money(est.grandTotal, symbol: currency))", attr(13, ink, bold: true), gap: 10)
                    rule()
                }

                line("Project totals", attr(18, blue, bold: true), gap: 6)
                line("Rooms: \(rooms.count)", attr(13, ink), indent: 8)
                line("Total area: \(Formatters.area(totalArea))", attr(13, ink), indent: 8)
                line("Total board packs: \(totalPacks)", attr(13, ink), indent: 8)
                line("Estimated cost: \(Formatters.money(grandCost, symbol: currency))", attr(15, ink, bold: true), indent: 8)
            }
            return url
        } catch {
            return nil
        }
    }
}
