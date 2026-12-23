import SwiftUI

enum PulseTheme {
    // Brand Emerald Green (inspired by user's reference screenshot)
    static let sidebarTop = Color(red: 0.00, green: 0.72, blue: 0.44)       // #00B870
    static let sidebarBottom = Color(red: 0.00, green: 0.60, blue: 0.36)    // #00995C
    static let primary = Color(red: 0.03, green: 0.72, blue: 0.45)          // #08B873
    static let primaryDark = Color(red: 0.00, green: 0.58, blue: 0.36)      // #00945C
    static let primaryTint = Color(red: 0.92, green: 0.99, blue: 0.96)      // #EBFCF5
    static let primaryBorder = Color(red: 0.32, green: 0.84, blue: 0.61)    // #52D69C

    // Canvas & Surfaces
    static let canvasBg = Color(red: 0.96, green: 0.97, blue: 0.98)         // #F5F7FA
    static let cardBg = Color.white
    static let cardBorder = Color(red: 0.90, green: 0.92, blue: 0.94)       // #E5EAF0
    static let heroStart = Color(red: 0.93, green: 0.99, blue: 0.96)        // #EDFCF5
    static let heroEnd = Color.white

    // Typography
    static let textPrimary = Color(red: 0.11, green: 0.14, blue: 0.18)      // #1C242E
    static let textSecondary = Color(red: 0.42, green: 0.47, blue: 0.54)    // #6B788A
    static let textMuted = Color(red: 0.62, green: 0.67, blue: 0.73)        // #9EAABA

    // Semantic Accent Colors
    static let coral = Color(red: 0.93, green: 0.33, blue: 0.25)            // #ED5440
    static let coralTint = Color(red: 1.00, green: 0.93, blue: 0.92)
    static let amber = Color(red: 0.88, green: 0.54, blue: 0.10)            // #E08A1A
    static let amberTint = Color(red: 1.00, green: 0.96, blue: 0.89)
    static let blue = Color(red: 0.16, green: 0.52, blue: 0.95)             // #2985F2
    static let blueTint = Color(red: 0.92, green: 0.96, blue: 1.00)
    static let purple = Color(red: 0.49, green: 0.36, blue: 0.92)           // #7D5CEB
    static let purpleTint = Color(red: 0.95, green: 0.93, blue: 1.00)
    static let teal = Color(red: 0.07, green: 0.66, blue: 0.72)
    static let tealTint = Color(red: 0.91, green: 0.98, blue: 0.99)

    static let sidebarGradient = LinearGradient(
        colors: [sidebarTop, sidebarBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    static let heroGradient = LinearGradient(
        colors: [heroStart, heroEnd],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let diskBarGradient = LinearGradient(
        colors: [
            Color(red: 0.08, green: 0.76, blue: 0.48),
            Color(red: 0.65, green: 0.80, blue: 0.22),
            Color(red: 0.95, green: 0.62, blue: 0.18),
            Color(red: 0.93, green: 0.33, blue: 0.27)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )
}

enum ByteFormatter {
    static func string(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0 B" }
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
        formatter.countStyle = .file
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter.string(fromByteCount: bytes)
    }

    static func memoryString(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0 B" }
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB, .useTB]
        formatter.countStyle = .memory
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter.string(fromByteCount: bytes)
    }

    static func speedString(_ bytesPerSecond: Double) -> String {
        let v = max(0, bytesPerSecond)
        if v < 1024 {
            return String(format: "%.0f B/s", v)
        } else if v < 1024 * 1024 {
            return String(format: "%.0f K/s", v / 1024)
        } else if v < 1024 * 1024 * 1024 {
            return String(format: "%.1f M/s", v / (1024 * 1024))
        } else {
            return String(format: "%.2f G/s", v / (1024 * 1024 * 1024))
        }
    }
}
