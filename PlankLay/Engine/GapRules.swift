import Foundation

/// Resolved minimum-gap policy for a floor.
struct GapRule: Equatable {
    var perimeterGapMM: Double
    var obstacleGapMM: Double
    var note: String
}

enum GapRules {
    /// Computes the mandatory expansion gaps from floor type, subfloor and size.
    /// - floorAreaM2: footprint area
    /// - longestRunMM: longest uninterrupted run (drives the per-metre rule)
    static func resolve(floorType: FloorType,
                        subfloor: Subfloor,
                        floorAreaM2: Double,
                        longestRunMM: Double) -> GapRule {
        let base = floorType.baseGapMM

        // Area surcharge — bigger floors move more.
        let areaAdd: Double
        if floorAreaM2 <= 20 { areaAdd = 0 }
        else if floorAreaM2 <= 40 { areaAdd = 2 }
        else { areaAdd = 5 }

        var gap = base + areaAdd

        // Underfloor heating swells the boards more.
        if subfloor.isHeated {
            gap = max(gap * 1.5, 12)
        }

        // ~1.5 mm of gap per running metre.
        let runRule = 1.5 * (longestRunMM / 1000.0)
        gap = max(gap, runRule)

        // Practical cap; beyond this you use a movement profile, not a wider gap.
        gap = min(gap, 20).rounded()

        let obstacleGap = max(8, (gap * 0.75).rounded())

        var note = "\(floorType.short): base \(Int(base)) mm"
        if areaAdd > 0 { note += " +\(Int(areaAdd)) area" }
        if subfloor.isHeated { note += " ×1.5 heated" }
        if runRule > base + areaAdd { note += " (run-length rule)" }

        return GapRule(perimeterGapMM: gap, obstacleGapMM: obstacleGap, note: note)
    }
}
