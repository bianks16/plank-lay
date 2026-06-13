import Foundation

// MARK: - Plank presets

struct PlankPreset: Identifiable, Equatable {
    var id: String { "\(Int(lengthMM))x\(Int(widthMM))" }
    var lengthMM: Double
    var widthMM: Double
    var name: String
    var packAreaM2: Double
    var planksPerPack: Int

    var label: String { "\(Int(lengthMM)) × \(Int(widthMM)) mm" }
    var areaM2: Double { (lengthMM / 1000.0) * (widthMM / 1000.0) }
}

enum Presets {
    static let planks: [PlankPreset] = [
        PlankPreset(lengthMM: 1200, widthMM: 190, name: "Standard laminate", packAreaM2: 2.0, planksPerPack: 8),
        PlankPreset(lengthMM: 1285, widthMM: 192, name: "Wide laminate",     packAreaM2: 2.22, planksPerPack: 9),
        PlankPreset(lengthMM: 1380, widthMM: 193, name: "XL laminate",       packAreaM2: 2.13, planksPerPack: 8),
        PlankPreset(lengthMM: 2200, widthMM: 220, name: "Engineered long",   packAreaM2: 3.39, planksPerPack: 7),
        PlankPreset(lengthMM: 1860, widthMM: 189, name: "Engineered board",  packAreaM2: 3.16, planksPerPack: 9),
        PlankPreset(lengthMM: 600,  widthMM: 100, name: "Solid parquet",     packAreaM2: 1.20, planksPerPack: 20),
        PlankPreset(lengthMM: 1220, widthMM: 180, name: "Vinyl click SPC",   packAreaM2: 2.20, planksPerPack: 10)
    ]

    /// Closest preset for given dimensions, used to keep pack data in sync.
    static func nearest(length: Double, width: Double) -> PlankPreset {
        planks.min(by: { a, b in
            let da = abs(a.lengthMM - length) + abs(a.widthMM - width)
            let db = abs(b.lengthMM - length) + abs(b.widthMM - width)
            return da < db
        }) ?? planks[0]
    }

    // Selectable plank length / width steps for onboarding scrub
    static let lengthOptions: [Double] = [600, 800, 1200, 1285, 1380, 1860, 2200]
    static let widthOptions:  [Double] = [100, 140, 180, 189, 190, 192, 220]

    static let acclimationOptions: [Int] = [24, 48, 72]
    static let currencySymbols: [String] = ["$", "€", "£", "₽", "₴", "zł"]
}

// MARK: - Sample data (used only if user wants a demo room; not auto-seeded)

enum SampleData {
    static func demoRoom() -> RoomProject {
        var r = RoomProject(name: "Living room")
        r.widthMM = 4200
        r.lengthMM = 5200
        r.floorType = .laminate
        r.subfloor = .concreteScreed
        r.direction = .towardsWindow
        r.plankLengthMM = 1200
        r.plankWidthMM = 190
        r.packAreaM2 = 2.0
        r.planksPerPack = 8
        r.obstacles = [
            Obstacle(kind: .pipe, widthMM: 60, lengthMM: 60, note: "Radiator feed"),
            Obstacle(kind: .doorway, widthMM: 900, lengthMM: 80, note: "To hallway")
        ]
        r.status = .inProgress
        return r
    }
}
