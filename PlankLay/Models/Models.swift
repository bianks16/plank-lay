import SwiftUI

// MARK: - Enums

enum FloorType: String, CaseIterable, Codable, Identifiable {
    case laminate, engineeredWood, solidParquet, vinylClick
    var id: String { rawValue }

    var label: String {
        switch self {
        case .laminate:       return "Laminate"
        case .engineeredWood: return "Engineered wood"
        case .solidParquet:   return "Solid parquet"
        case .vinylClick:     return "Vinyl click"
        }
    }
    var short: String {
        switch self {
        case .laminate: return "Laminate"
        case .engineeredWood: return "Engineered"
        case .solidParquet: return "Parquet"
        case .vinylClick: return "Vinyl"
        }
    }
    var icon: String {
        switch self {
        case .laminate:       return "rectangle.split.3x1"
        case .engineeredWood: return "square.stack.3d.up"
        case .solidParquet:   return "square.grid.3x3"
        case .vinylClick:     return "square.on.square"
        }
    }
    /// Base perimeter expansion gap in mm.
    var baseGapMM: Double {
        switch self {
        case .laminate: return 8
        case .vinylClick: return 6
        case .engineeredWood: return 10
        case .solidParquet: return 12
        }
    }
    var method: String {
        switch self {
        case .solidParquet: return "Floating or glued"
        default: return "Floating (click)"
        }
    }
}

enum InstallDirection: String, CaseIterable, Codable, Identifiable {
    case towardsWindow, alongLongWall, diagonal
    var id: String { rawValue }

    var label: String {
        switch self {
        case .towardsWindow: return "Towards window"
        case .alongLongWall: return "Along long wall"
        case .diagonal:      return "Diagonal"
        }
    }
    var icon: String {
        switch self {
        case .towardsWindow: return "sun.max"
        case .alongLongWall: return "arrow.left.and.right"
        case .diagonal:      return "arrow.up.right"
        }
    }
    var wasteFactorPct: Double {
        switch self {
        case .diagonal: return 15
        default: return 7
        }
    }
}

enum Subfloor: String, CaseIterable, Codable, Identifiable {
    case concreteScreed, plywoodOnJoists, underfloorHeating
    var id: String { rawValue }

    var label: String {
        switch self {
        case .concreteScreed:    return "Concrete screed"
        case .plywoodOnJoists:   return "Wood / plywood"
        case .underfloorHeating: return "Underfloor heating"
        }
    }
    var icon: String {
        switch self {
        case .concreteScreed:    return "square.grid.2x2"
        case .plywoodOnJoists:   return "square.split.2x1"
        case .underfloorHeating: return "thermometer.sun"
        }
    }
    var needsVaporBarrier: Bool { self == .concreteScreed || self == .underfloorHeating }
    var isHeated: Bool { self == .underfloorHeating }
    var note: String {
        switch self {
        case .concreteScreed:    return "Needs a vapor barrier under the underlay."
        case .plywoodOnJoists:   return "No vapor barrier; check for squeaks first."
        case .underfloorHeating: return "Low-tog underlay only. Larger expansion gap."
        }
    }
}

enum RoomShape: String, CaseIterable, Codable, Identifiable {
    case rectangle, lShaped
    var id: String { rawValue }
    var label: String { self == .rectangle ? "Rectangle" : "L-shaped" }
    var icon: String { self == .rectangle ? "rectangle" : "l.square" }
}

enum StaggerPattern: String, CaseIterable, Codable, Identifiable {
    case third, half, random
    var id: String { rawValue }
    var label: String {
        switch self {
        case .third:  return "⅓ step"
        case .half:   return "½ brick"
        case .random: return "Random"
        }
    }
    var stepFraction: Double? {
        switch self {
        case .third: return 1.0 / 3.0
        case .half:  return 1.0 / 2.0
        case .random: return nil
        }
    }
}

enum ObstacleKind: String, CaseIterable, Codable, Identifiable {
    case pipe, column, doorway, threshold, niche
    var id: String { rawValue }
    var label: String {
        switch self {
        case .pipe: return "Heating pipe"
        case .column: return "Column"
        case .doorway: return "Doorway"
        case .threshold: return "Threshold"
        case .niche: return "Niche"
        }
    }
    var icon: String {
        switch self {
        case .pipe: return "pipe.and.drop"
        case .column: return "cylinder"
        case .doorway: return "door.left.hand.open"
        case .threshold: return "rectangle.portrait.and.arrow.right"
        case .niche: return "square.dashed"
        }
    }
    /// True if it interrupts the wall line (subtract from skirting).
    var breaksPerimeter: Bool { self == .doorway || self == .threshold }
}

enum RoomStatus: String, CaseIterable, Codable, Identifiable {
    case planned, inProgress, done, issue
    var id: String { rawValue }
    var label: String {
        switch self {
        case .planned: return "Planned"
        case .inProgress: return "In progress"
        case .done: return "Finished"
        case .issue: return "Issue"
        }
    }
    var color: Color {
        switch self {
        case .planned: return Theme.textMuted
        case .inProgress: return Theme.inProgress
        case .done: return Theme.ok
        case .issue: return Theme.defect
        }
    }
    var icon: String {
        switch self {
        case .planned: return "ruler"
        case .inProgress: return "hammer"
        case .done: return "checkmark.seal.fill"
        case .issue: return "exclamationmark.triangle.fill"
        }
    }
}

enum DefectKind: String, CaseIterable, Codable, Identifiable {
    case gap, squeak, buckling, lockChip, lifting, scratch
    var id: String { rawValue }
    var label: String {
        switch self {
        case .gap: return "Gap between planks"
        case .squeak: return "Squeak"
        case .buckling: return "Buckling / peaking"
        case .lockChip: return "Chipped lock"
        case .lifting: return "Lifting edge"
        case .scratch: return "Scratch"
        }
    }
    var icon: String {
        switch self {
        case .gap: return "arrow.left.and.right.square"
        case .squeak: return "waveform"
        case .buckling: return "arrow.up.forward.square"
        case .lockChip: return "puzzlepiece"
        case .lifting: return "arrow.up.square"
        case .scratch: return "scribble"
        }
    }
    var likelyCause: String {
        switch self {
        case .gap: return "Humidity drop or no acclimation."
        case .squeak: return "Uneven subfloor or thin underlay."
        case .buckling: return "Expansion gap too small — floor has no room to move."
        case .lockChip: return "Forced joint or hammer without a tapping block."
        case .lifting: return "Moisture in subfloor or blocked gap."
        case .scratch: return "Grit on surface; add felt pads & mats."
        }
    }
}

enum PhotoStage: String, CaseIterable, Codable, Identifiable {
    case subfloor, underlay, rows, finished
    var id: String { rawValue }
    var label: String {
        switch self {
        case .subfloor: return "Subfloor"
        case .underlay: return "Underlay"
        case .rows: return "Rows laid"
        case .finished: return "Finished"
        }
    }
    var order: Int {
        switch self {
        case .subfloor: return 0
        case .underlay: return 1
        case .rows: return 2
        case .finished: return 3
        }
    }
    var icon: String {
        switch self {
        case .subfloor: return "square.grid.3x3.square"
        case .underlay: return "rectangle.stack"
        case .rows: return "rectangle.split.3x1"
        case .finished: return "checkmark.seal"
        }
    }
}

enum ReminderKind: String, CaseIterable, Codable, Identifiable {
    case acclimation, moistureCheck, buyPack, leaveGap, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .acclimation: return "Acclimation done"
        case .moistureCheck: return "Check subfloor moisture"
        case .buyPack: return "Buy an extra pack"
        case .leaveGap: return "Leave the gap!"
        case .custom: return "Custom reminder"
        }
    }
    var icon: String {
        switch self {
        case .acclimation: return "clock.badge.checkmark"
        case .moistureCheck: return "drop.triangle"
        case .buyPack: return "shippingbox"
        case .leaveGap: return "arrow.left.and.right"
        case .custom: return "bell"
        }
    }
    var defaultBody: String {
        switch self {
        case .acclimation: return "The boards have rested long enough — you can start laying."
        case .moistureCheck: return "Measure subfloor moisture before laying the floor."
        case .buyPack: return "Pick up one more pack so you don't run short on the last row."
        case .leaveGap: return "Keep the expansion gap around the whole perimeter."
        case .custom: return "Plank Lay reminder."
        }
    }
}

enum HistoryKind: String, Codable {
    case roomAdded, laidOut, underlayDone, floorFinished, defectLogged, reminderSet, photoAdded
    var icon: String {
        switch self {
        case .roomAdded: return "plus.square"
        case .laidOut: return "rectangle.split.3x1"
        case .underlayDone: return "rectangle.stack"
        case .floorFinished: return "checkmark.seal.fill"
        case .defectLogged: return "exclamationmark.triangle"
        case .reminderSet: return "bell.badge"
        case .photoAdded: return "photo"
        }
    }
    var color: Color {
        switch self {
        case .floorFinished: return Theme.ok
        case .defectLogged: return Theme.defect
        case .laidOut, .underlayDone: return Theme.blue
        case .reminderSet: return Theme.wood
        default: return Theme.textSecondary
        }
    }
}

enum AreaUnit: String, CaseIterable, Codable, Identifiable {
    case squareMeters, squareFeet
    var id: String { rawValue }
    var label: String { self == .squareMeters ? "m²" : "ft²" }
    var fromM2: Double { self == .squareMeters ? 1.0 : 10.7639 }
    func display(_ m2: Double) -> String {
        Formatters.decimal(m2 * fromM2, digits: 2) + " " + label
    }
}

// MARK: - Value structs

struct Obstacle: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: ObstacleKind = .pipe
    var widthMM: Double = 60
    var lengthMM: Double = 60
    var note: String = ""

    var areaM2: Double { (widthMM / 1000.0) * (lengthMM / 1000.0) }
}

struct PhotoItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var stage: PhotoStage
    var imageID: String      // PhotoStore key
    var note: String = ""
    var date: Date = Date()
}

struct Defect: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: DefectKind = .gap
    var note: String = ""
    var imageID: String? = nil
    var date: Date = Date()
}

struct CostBook: Codable, Equatable {
    var boardPackPrice: Double = 45
    var underlayPricePerM2: Double = 3.5
    var vaporPricePerM2: Double = 1.5
    var skirtingPricePerM: Double = 6
    var thresholdPrice: Double = 12
    var clipPricePer100: Double = 8
    var laborPerM2: Double = 18
}

struct ReminderItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: ReminderKind = .acclimation
    var title: String = ""
    var body: String = ""
    var fireDate: Date = Date().addingTimeInterval(3600)
    var repeatsDaily: Bool = false
    var hour: Int = 9
    var minute: Int = 0
    var isEnabled: Bool = true
    var roomID: UUID? = nil

    var notificationID: String { "planklay.reminder.\(id.uuidString)" }
}

struct HistoryEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: HistoryKind
    var text: String
    var roomName: String? = nil
    var date: Date = Date()
}

// MARK: - Room project (the per-room source of truth)

struct RoomProject: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var createdAt: Date = Date()
    var status: RoomStatus = .planned

    // Geometry (mm)
    var widthMM: Double = 4000
    var lengthMM: Double = 3000
    var shape: RoomShape = .rectangle
    var notchWidthMM: Double = 1500
    var notchLengthMM: Double = 1200

    // Layout configuration
    var floorType: FloorType = .laminate
    var subfloor: Subfloor = .concreteScreed
    var direction: InstallDirection = .towardsWindow
    var staggerPattern: StaggerPattern = .third
    var plankLengthMM: Double = 1200
    var plankWidthMM: Double = 190
    var packAreaM2: Double = 2.0
    var planksPerPack: Int = 8

    // Policy
    var shiftFirstRow: Bool = false      // user accepted the "shift start" advice
    var reuseOffcuts: Bool = true

    // Obstacles / photos / defects
    var obstacles: [Obstacle] = []
    var photos: [PhotoItem] = []
    var defects: [Defect] = []

    // Acclimation
    var acclimationHours: Int = 48
    var acclimationStart: Date? = nil
    var subfloorFlatChecked: Bool = false
    var subfloorDryChecked: Bool = false
    var subfloorCleanChecked: Bool = false

    var subfloorReady: Bool { subfloorFlatChecked && subfloorDryChecked && subfloorCleanChecked }

    var acclimationDoneDate: Date? {
        guard let start = acclimationStart else { return nil }
        return start.addingTimeInterval(Double(acclimationHours) * 3600)
    }
    var acclimationComplete: Bool {
        guard let done = acclimationDoneDate else { return false }
        return done <= Date()
    }
    var readyToLay: Bool { subfloorReady && acclimationComplete }
}

// MARK: - App data root

struct AppData: Codable {
    var rooms: [RoomProject] = []
    var history: [HistoryEvent] = []
    var reminders: [ReminderItem] = []
    var costBook: CostBook = CostBook()

    // Defaults seeded from onboarding (used to pre-fill new rooms)
    var defaultFloorType: FloorType = .laminate
    var defaultSubfloor: Subfloor = .concreteScreed
    var defaultDirection: InstallDirection = .towardsWindow
    var defaultPlankLengthMM: Double = 1200
    var defaultPlankWidthMM: Double = 190
    var hasSeeded: Bool = false
}
