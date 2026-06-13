import SwiftUI

// MARK: - Color helpers (iOS 14 safe)

extension UIColor {
    convenience init(hex: UInt, alpha: Double = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: CGFloat(alpha))
    }

    /// Adaptive UIColor for UIKit appearance proxies.
    static func dynamic(light: UInt, dark: UInt) -> UIColor {
        UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self = Color(UIColor(hex: hex, alpha: alpha))
    }

    /// Adaptive color resolved against the active interface style.
    static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

// MARK: - Theme tokens (light dominant: white bg, blue tool lines, wood accent)

enum Theme {
    // Backgrounds
    static let bg          = Color.dynamic(light: 0xFFFFFF, dark: 0x0E1420)
    static let bgSecondary = Color.dynamic(light: 0xF4F7FB, dark: 0x121A28)
    static let bgDepth     = Color.dynamic(light: 0xEAF0F7, dark: 0x0A0F18)

    // Cards
    static let surface     = Color.dynamic(light: 0xFFFFFF, dark: 0x18222F)
    static let surfaceAlt  = Color.dynamic(light: 0xF6F9FD, dark: 0x1E2A3A)
    static let stroke      = Color.dynamic(light: 0xDCE6F2, dark: 0x2A3850)
    static let divider     = Color.dynamic(light: 0xE6EDF6, dark: 0x243246)

    // Primary — tool blue
    static let blue        = Color.dynamic(light: 0x2666E6, dark: 0x4F86EE)
    static let blueDeep    = Color.dynamic(light: 0x1B51C2, dark: 0x2666E6)
    static let blueHi      = Color(hex: 0x5F97F2)

    // Second accent — wood / amber (the planks)
    static let wood        = Color.dynamic(light: 0xC9852F, dark: 0xD9923A)
    static let woodHi      = Color(hex: 0xE5A24A)
    static let woodDeep    = Color(hex: 0xA86A22)

    // Third accent — warning orange
    static let orange      = Color(hex: 0xF97316)

    // Gap / direction cyan (dashed gap, arrow)
    static let cyan        = Color(hex: 0x38BDF8)

    // Status
    static let ok          = Color(hex: 0x22C55E)
    static let inProgress  = Color(hex: 0x2666E6)
    static let attention   = Color(hex: 0xF59E0B)
    static let defect      = Color(hex: 0xEF4444)

    // Text
    static let textPrimary   = Color.dynamic(light: 0x142239, dark: 0xEAF1FB)
    static let textSecondary = Color.dynamic(light: 0x44587A, dark: 0x9DB2CE)
    static let textMuted     = Color.dynamic(light: 0x94A3BD, dark: 0x647892)

    // Button palettes
    static let secondaryBtnBg   = Color.dynamic(light: 0xEFF4FB, dark: 0x223046)
    static let secondaryBtnText = Color.dynamic(light: 0x15315C, dark: 0xCFE0F6)
    static let woodBtnText      = Color(hex: 0x2A1B06)

    // Gradients
    static var background: LinearGradient {
        LinearGradient(colors: [bg, bgSecondary], startPoint: .top, endPoint: .bottom)
    }
    static var blueGradient: LinearGradient {
        LinearGradient(colors: [blueHi, blueDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var woodGradient: LinearGradient {
        LinearGradient(colors: [woodHi, woodDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var plankGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: 0xE5A24A), Color(hex: 0xC9852F)],
                       startPoint: .leading, endPoint: .trailing)
    }

    // Spacing
    enum Space {
        static let xs: CGFloat = 6
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 22
        static let xl: CGFloat = 32
    }

    // Corner radius
    enum Radius {
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let pill: CGFloat = 999
    }

    // Typography (rounded system)
    static func title(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func heading(_ size: CGFloat = 18) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func medium(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func semibold(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func mono(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }

    // Shadows
    static let shadow = Color(hex: 0x142850, alpha: 0.10)
    static let blueGlow = Color(hex: 0x2666E6, alpha: 0.18)
    static let woodGlow = Color(hex: 0xC9852F, alpha: 0.18)
}

// MARK: - Theme mode

enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Formatters (iOS 14 safe — no .formatted())

enum Formatters {
    private static let decimalFmt: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = " "
        return f
    }()

    static func decimal(_ value: Double, digits: Int = 1) -> String {
        decimalFmt.maximumFractionDigits = digits
        decimalFmt.minimumFractionDigits = 0
        return decimalFmt.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func int(_ value: Int) -> String {
        decimalFmt.maximumFractionDigits = 0
        decimalFmt.minimumFractionDigits = 0
        return decimalFmt.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double) -> String { "\(Int(value.rounded()))%" }

    static func mm(_ value: Double) -> String { "\(Int(value.rounded())) mm" }

    static func area(_ value: Double) -> String { decimal(value, digits: 2) + " m²" }

    static func money(_ value: Double, symbol: String) -> String {
        symbol + decimal(value, digits: value < 100 ? 2 : 0)
    }

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f
    }()
    static func date(_ d: Date) -> String { dateFmt.string(from: d) }

    private static let dateTimeFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM, HH:mm"
        return f
    }()
    static func dateTime(_ d: Date) -> String { dateTimeFmt.string(from: d) }

    private static let timeFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()
    static func time(_ d: Date) -> String { timeFmt.string(from: d) }
}

// MARK: - UserDefaults keys

enum DefaultsKey {
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
    static let themeMode = "themeMode"
    static let currencySymbol = "currencySymbol"
    static let areaUnit = "areaUnit"
}
