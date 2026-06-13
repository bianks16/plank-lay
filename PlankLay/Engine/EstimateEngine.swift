import Foundation

// MARK: - Accessory + cost results

struct AccessoryEstimate: Equatable {
    var underlayAreaM2: Double
    var vaporBarrierAreaM2: Double
    var skirtingLengthM: Double
    var thresholdsCount: Int
    var clipsCount: Int
    var spacersCount: Int
}

struct CostLine: Identifiable, Equatable {
    var id = UUID()
    var label: String
    var quantity: Double
    var unit: String
    var unitPrice: Double
    var total: Double
}

struct EstimateResult: Equatable {
    var accessories: AccessoryEstimate
    var lines: [CostLine]
    var grandTotal: Double
    var materialsTotal: Double
    var laborTotal: Double
}

struct VariantSummary: Identifiable, Equatable {
    var id: String { direction.rawValue }
    var direction: InstallDirection
    var wastePct: Double
    var cuts: Int
    var lastRowOK: Bool
    var packsNeeded: Int
    var isRecommended: Bool = false
}

// MARK: - Estimate engine

enum EstimateEngine {

    static func accessories(_ input: LayoutInput, _ layout: LayoutResult) -> AccessoryEstimate {
        let area = layout.floorAreaM2
        let perimeter = LayoutEngine.perimeterM(input)

        let doorOpeningsM = input.obstacles
            .filter { $0.kind.breaksPerimeter }
            .reduce(0.0) { $0 + $1.widthMM / 1000.0 }
        let thresholds = input.obstacles.filter { $0.kind == .threshold || $0.kind == .doorway }.count

        let underlay = area * 1.05                                   // 5% trim allowance
        let vapor = input.subfloor.needsVaporBarrier ? area * 1.10 : 0
        let skirting = max(0, perimeter - doorOpeningsM)
        let spacers = Int(ceil(perimeter / 0.3)) + 4
        let clips = (input.floorType == .vinylClick) ? layout.totalFullPlanks * 2 : 0

        return AccessoryEstimate(underlayAreaM2: underlay,
                                 vaporBarrierAreaM2: vapor,
                                 skirtingLengthM: skirting,
                                 thresholdsCount: thresholds,
                                 clipsCount: clips,
                                 spacersCount: spacers)
    }

    static func estimate(_ input: LayoutInput, _ layout: LayoutResult, costBook: CostBook) -> EstimateResult {
        let acc = accessories(input, layout)
        let area = layout.floorAreaM2

        var lines: [CostLine] = []
        func add(_ label: String, _ q: Double, _ unit: String, _ price: Double) {
            lines.append(CostLine(label: label, quantity: q, unit: unit, unitPrice: price, total: q * price))
        }

        add("Board packs", Double(layout.packsNeeded), "pack", costBook.boardPackPrice)
        add("Underlay", acc.underlayAreaM2, "m²", costBook.underlayPricePerM2)
        if acc.vaporBarrierAreaM2 > 0 { add("Vapor barrier", acc.vaporBarrierAreaM2, "m²", costBook.vaporPricePerM2) }
        add("Skirting", acc.skirtingLengthM, "m", costBook.skirtingPricePerM)
        if acc.thresholdsCount > 0 { add("Thresholds", Double(acc.thresholdsCount), "pc", costBook.thresholdPrice) }
        if acc.clipsCount > 0 { add("Clips", Double(acc.clipsCount) / 100.0, "×100", costBook.clipPricePer100) }

        let materials = lines.reduce(0.0) { $0 + $1.total }
        add("Labor", area, "m²", costBook.laborPerM2)
        let labor = area * costBook.laborPerM2
        let grand = lines.reduce(0.0) { $0 + $1.total }

        return EstimateResult(accessories: acc, lines: lines,
                              grandTotal: grand, materialsTotal: materials, laborTotal: labor)
    }

    /// Compares the three directions, most economical first.
    static func compareVariants(_ base: LayoutInput) -> [VariantSummary] {
        let dirs: [InstallDirection] = [.towardsWindow, .alongLongWall, .diagonal]
        var summaries = dirs.map { d -> VariantSummary in
            var inp = base
            inp.direction = d
            let r = LayoutEngine.compute(inp)
            let lastRowOK = !r.lastRowIsNarrow
            return VariantSummary(direction: d,
                                  wastePct: r.realizedWastePct,
                                  cuts: r.cutsCount,
                                  lastRowOK: lastRowOK,
                                  packsNeeded: r.packsNeeded)
        }
        summaries.sort {
            if $0.packsNeeded != $1.packsNeeded { return $0.packsNeeded < $1.packsNeeded }
            if abs($0.wastePct - $1.wastePct) > 0.01 { return $0.wastePct < $1.wastePct }
            if $0.cuts != $1.cuts { return $0.cuts < $1.cuts }
            return ($0.lastRowOK ? 0 : 1) < ($1.lastRowOK ? 0 : 1)
        }
        if !summaries.isEmpty { summaries[0].isRecommended = true }
        return summaries
    }
}

// MARK: - Convenience on RoomProject

extension RoomProject {
    func estimate(costBook: CostBook) -> EstimateResult {
        EstimateEngine.estimate(layoutInput(), layout, costBook: costBook)
    }
    func accessories() -> AccessoryEstimate {
        EstimateEngine.accessories(layoutInput(), layout)
    }
    func variants() -> [VariantSummary] {
        EstimateEngine.compareVariants(layoutInput())
    }
}
