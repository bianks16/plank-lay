import Foundation

// MARK: - Engine input

struct LayoutInput: Equatable {
    var widthMM: Double
    var lengthMM: Double
    var shape: RoomShape
    var notchWidthMM: Double
    var notchLengthMM: Double

    var plankLengthMM: Double
    var plankWidthMM: Double
    var packAreaM2: Double
    var planksPerPack: Int

    var floorType: FloorType
    var subfloor: Subfloor
    var direction: InstallDirection
    var staggerPattern: StaggerPattern
    var obstacles: [Obstacle]

    var reuseOffcuts: Bool
    var shiftFirstRow: Bool

    // Policy constants (defaults match trade practice)
    var minStaggerMM: Double = 300
    var minStaggerFraction: Double = 1.0 / 3.0
    var minEdgeRowFraction: Double = 1.0 / 3.0
}

// MARK: - Engine output

struct RowSpec: Identifiable, Equatable {
    var id: Int { index }
    var index: Int
    var widthMM: Double
    var isCut: Bool
    var startOffsetMM: Double
    var planks: Int
    var endCutMM: Double
    var reusedOffcut: Bool
}

struct LayoutWarning: Identifiable, Equatable {
    enum Code: String { case lastRowTooNarrow, staggerBelowMinimum, roomSmallerThanPlank, balanced }
    var id: String { code.rawValue }
    var code: Code
    var message: String
    var severity: WarnSeverity
}

enum WarnSeverity { case info, warning, error }

struct LayoutResult: Equatable {
    var floorAreaM2: Double
    var usableWidthMM: Double      // cross — divided by plank width
    var usableLengthMM: Double     // run — divided by plank length
    var gap: GapRule

    var fullRowCount: Int
    var lastRowWidthMM: Double
    var lastRowIsNarrow: Bool
    var narrowThresholdMM: Double
    var hasPartialRow: Bool

    var isBalanced: Bool
    var firstRowWidthMM: Double
    var recommendedFirstRowWidthMM: Double
    var balancedLastRowWidthMM: Double
    var totalRowCount: Int

    var planksPerRow: Int
    var totalFullPlanks: Int
    var endCutMM: Double
    var offcutMM: Double

    var staggerStepMM: Double
    var effectiveMinStaggerMM: Double
    var staggerMeetsMinimum: Bool

    var wasteFactorPct: Double
    var planksSavedByReuse: Int
    var planksWithWaste: Int
    var packsNeeded: Int
    var realizedWastePct: Double
    var cutsCount: Int

    var rows: [RowSpec]
    var warnings: [LayoutWarning]
}

// MARK: - Engine

enum LayoutEngine {

    static func axes(_ input: LayoutInput) -> (cross: Double, run: Double) {
        switch input.direction {
        case .towardsWindow:
            return (cross: input.widthMM, run: input.lengthMM)
        case .alongLongWall:
            return (cross: min(input.widthMM, input.lengthMM), run: max(input.widthMM, input.lengthMM))
        case .diagonal:
            return (cross: input.widthMM, run: input.lengthMM)
        }
    }

    static func floorArea(_ input: LayoutInput) -> Double {
        let full = (input.widthMM / 1000.0) * (input.lengthMM / 1000.0)
        if input.shape == .lShaped {
            let notch = (input.notchWidthMM / 1000.0) * (input.notchLengthMM / 1000.0)
            return max(0, full - notch)
        }
        return full
    }

    static func perimeterM(_ input: LayoutInput) -> Double {
        // An L-cut into a corner preserves total wall length of the bounding rectangle.
        2.0 * (input.widthMM + input.lengthMM) / 1000.0
    }

    static func compute(_ input: LayoutInput) -> LayoutResult {
        let area = floorArea(input)
        let (crossMM, runMM) = axes(input)
        let gap = GapRules.resolve(floorType: input.floorType,
                                   subfloor: input.subfloor,
                                   floorAreaM2: area,
                                   longestRunMM: max(input.widthMM, input.lengthMM))

        let pw = max(1, input.plankWidthMM)
        let pl = max(1, input.plankLengthMM)

        let usableCross = max(0, crossMM - 2 * gap.perimeterGapMM)
        let usableRun = max(0, runMM - 2 * gap.perimeterGapMM)

        var warnings: [LayoutWarning] = []

        // Rows across the cross dimension.
        let fullRowCount = Int(floor(usableCross / pw))
        let lastRowWidth = usableCross - Double(fullRowCount) * pw
        let hasPartial = lastRowWidth > 0.5
        let narrowThreshold = pw * input.minEdgeRowFraction
        let lastRowIsNarrow = hasPartial && lastRowWidth < narrowThreshold

        // Balancing: split one full row + the sliver across both edge rows.
        var recommendedFirstRow = pw
        var balancedLastRow = lastRowWidth
        let wantsBalance = (lastRowIsNarrow || input.shiftFirstRow) && hasPartial && fullRowCount >= 1
        if wantsBalance {
            let combined = pw + lastRowWidth
            recommendedFirstRow = combined / 2.0
            balancedLastRow = combined - recommendedFirstRow
        }
        let isBalanced = wantsBalance && input.shiftFirstRow
        let firstRowWidth = isBalanced ? recommendedFirstRow : pw
        let effLastRow = isBalanced ? balancedLastRow : lastRowWidth
        let totalRowCount = fullRowCount + (hasPartial ? 1 : 0)

        // Planks per row along the run.
        let planksPerRow = max(0, Int(ceil(usableRun / pl)))
        let endCut = Double(planksPerRow) * pl - usableRun
        let offcut = pl - endCut

        // Stagger.
        let effectiveMin = max(input.minStaggerMM, pl * input.minStaggerFraction)
        let step: Double
        switch input.staggerPattern {
        case .third: step = pl * (1.0 / 3.0)
        case .half:  step = pl * (1.0 / 2.0)
        case .random: step = effectiveMin
        }

        func rowOffset(_ r: Int) -> Double {
            if input.staggerPattern == .random {
                var seed = UInt64(0x9E3779B97F4A7C15 &+ UInt64(bitPattern: Int64(r)) &* 0x100000001B3)
                seed ^= seed >> 33; seed = seed &* 0xff51afd7ed558ccd; seed ^= seed >> 33
                let frac = Double(seed % 1000) / 1000.0
                let span = max(0, pl - 2 * effectiveMin)
                return effectiveMin + span * frac
            } else {
                return (Double(r) * step).truncatingRemainder(dividingBy: pl)
            }
        }
        func circularSep(_ a: Double, _ b: Double) -> Double {
            let d = abs(a - b).truncatingRemainder(dividingBy: pl)
            return min(d, pl - d)
        }
        var staggerOK = true
        if totalRowCount >= 2 {
            for r in 1..<totalRowCount {
                if circularSep(rowOffset(r), rowOffset(r - 1)) + 0.5 < effectiveMin {
                    staggerOK = false; break
                }
            }
        }

        // Waste & packs.
        var wastePct = input.direction.wasteFactorPct
        if input.shape == .lShaped { wastePct += 3 }

        let totalFullPlanks = planksPerRow * totalRowCount
        let practicalMinKeep = 200.0
        var planksSaved = 0
        if input.reuseOffcuts && offcut >= practicalMinKeep && totalRowCount >= 2 {
            for r in 1..<totalRowCount where offcut >= rowOffset(r) {
                planksSaved += 1
            }
        }
        let netPlanks = max(0, totalFullPlanks - planksSaved)
        let planksWithWaste = Int(ceil(Double(netPlanks) * (1.0 + wastePct / 100.0)))
        let perPack = max(1, input.planksPerPack)
        let packsNeeded = max(area > 0 ? 1 : 0, Int(ceil(Double(planksWithWaste) / Double(perPack))))

        let plankAreaM2 = (pl / 1000.0) * (pw / 1000.0)
        let purchased = Double(packsNeeded * perPack) * plankAreaM2
        let realizedWaste = area > 0 ? (purchased - area) / area * 100.0 : 0

        let ripCuts = (isBalanced ? 1 : 0) + (hasPartial ? 1 : 0)
        let cutsCount = max(0, totalRowCount + ripCuts - planksSaved)

        // Build rows.
        var rows: [RowSpec] = []
        for r in 0..<max(0, totalRowCount) {
            let isFirst = (r == 0)
            let isLast = (r == totalRowCount - 1)
            let width: Double = {
                if isFirst { return firstRowWidth }
                if isLast && hasPartial { return effLastRow }
                return pw
            }()
            rows.append(RowSpec(
                index: r,
                widthMM: width,
                isCut: abs(width - pw) > 0.5,
                startOffsetMM: rowOffset(r),
                planks: planksPerRow,
                endCutMM: endCut,
                reusedOffcut: input.reuseOffcuts && r > 0 && offcut >= practicalMinKeep && offcut >= rowOffset(r)
            ))
        }

        // Warnings.
        if usableCross < pw || usableRun < pl {
            warnings.append(.init(code: .roomSmallerThanPlank,
                                  message: "Room is smaller than one plank after gaps. Check dimensions.",
                                  severity: .error))
        }
        if lastRowIsNarrow && !isBalanced {
            warnings.append(.init(code: .lastRowTooNarrow,
                message: "Last row is only \(Int(lastRowWidth.rounded())) mm (< \(Int(narrowThreshold.rounded())) mm). Shift the start so the first row is \(Int(recommendedFirstRow.rounded())) mm and both edges are even.",
                severity: .warning))
        }
        if isBalanced {
            warnings.append(.init(code: .balanced,
                message: "Start shifted — first and last rows balanced to \(Int(recommendedFirstRow.rounded())) mm each.",
                severity: .info))
        }
        if !staggerOK {
            warnings.append(.init(code: .staggerBelowMinimum,
                message: "Joint stagger drops below \(Int(effectiveMin.rounded())) mm. Pick another pattern.",
                severity: .warning))
        }

        return LayoutResult(
            floorAreaM2: area,
            usableWidthMM: usableCross,
            usableLengthMM: usableRun,
            gap: gap,
            fullRowCount: fullRowCount,
            lastRowWidthMM: lastRowWidth,
            lastRowIsNarrow: lastRowIsNarrow,
            narrowThresholdMM: narrowThreshold,
            hasPartialRow: hasPartial,
            isBalanced: isBalanced,
            firstRowWidthMM: firstRowWidth,
            recommendedFirstRowWidthMM: recommendedFirstRow,
            balancedLastRowWidthMM: balancedLastRow,
            totalRowCount: totalRowCount,
            planksPerRow: planksPerRow,
            totalFullPlanks: totalFullPlanks,
            endCutMM: endCut,
            offcutMM: offcut,
            staggerStepMM: step,
            effectiveMinStaggerMM: effectiveMin,
            staggerMeetsMinimum: staggerOK,
            wasteFactorPct: wastePct,
            planksSavedByReuse: planksSaved,
            planksWithWaste: planksWithWaste,
            packsNeeded: packsNeeded,
            realizedWastePct: realizedWaste,
            cutsCount: cutsCount,
            rows: rows,
            warnings: warnings
        )
    }
}

// MARK: - Bridge from the stored room

extension RoomProject {
    func layoutInput(directionOverride: InstallDirection? = nil,
                     shiftOverride: Bool? = nil) -> LayoutInput {
        LayoutInput(
            widthMM: widthMM,
            lengthMM: lengthMM,
            shape: shape,
            notchWidthMM: notchWidthMM,
            notchLengthMM: notchLengthMM,
            plankLengthMM: plankLengthMM,
            plankWidthMM: plankWidthMM,
            packAreaM2: packAreaM2,
            planksPerPack: planksPerPack,
            floorType: floorType,
            subfloor: subfloor,
            direction: directionOverride ?? direction,
            staggerPattern: staggerPattern,
            obstacles: obstacles,
            reuseOffcuts: reuseOffcuts,
            shiftFirstRow: shiftOverride ?? shiftFirstRow
        )
    }

    var layout: LayoutResult { LayoutEngine.compute(layoutInput()) }
    var floorAreaM2: Double { LayoutEngine.floorArea(layoutInput()) }
    var perimeterM: Double { LayoutEngine.perimeterM(layoutInput()) }
}
