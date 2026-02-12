import SwiftUI

extension Color {
    // MARK: - Brand Colors
    static let creamWhite = Color(hex: "FAF9F6")
    static let creamDark = Color(hex: "E8E6E3")
    static let creamMedium = Color(hex: "F0EFEC")
    static let accentGreen = Color(hex: "2D5F4C")
    static let accentGreenLight = Color(hex: "4A8B6F")
    static let accentRed = Color(hex: "C0392B")
    static let accentOrange = Color(hex: "E67E22")
    static let textPrimary = Color(hex: "2C3E50")
    static let textSecondary = Color(hex: "7F8C8D")

    // MARK: - Dark Mode Adjusted
    static let backgroundPrimary = Color("BackgroundPrimary")
    static let backgroundSecondary = Color("BackgroundSecondary")
    static let cardBackground = Color("CardBackground")

    // MARK: - Adaptive Colors (work without asset catalog)
    static func adaptiveBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "1C1C1E") : creamWhite
    }

    static func adaptiveCard(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "2C2C2E") : .white
    }

    static func adaptiveSecondaryBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "242426") : creamDark
    }

    static func adaptiveText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "F5F5F7") : textPrimary
    }

    // MARK: - Financial Colors
    static func priceChange(_ value: Double) -> Color {
        if value > 0 { return accentGreen }
        if value < 0 { return accentRed }
        return textSecondary
    }

    // MARK: - Hex Initializer
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
