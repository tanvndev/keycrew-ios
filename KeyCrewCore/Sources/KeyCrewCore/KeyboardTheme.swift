import Foundation

public struct KeyboardColorToken: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double
    public let alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public init(hex: UInt32, alpha: Double = 1.0) {
        self.red = Double((hex >> 16) & 0xFF) / 255.0
        self.green = Double((hex >> 8) & 0xFF) / 255.0
        self.blue = Double(hex & 0xFF) / 255.0
        self.alpha = alpha
    }
}

public struct KeyboardPalette: Equatable, Sendable {
    public let background: KeyboardColorToken
    public let stripBackground: KeyboardColorToken
    public let keySurface: KeyboardColorToken
    public let keyPressed: KeyboardColorToken
    public let functionKeySurface: KeyboardColorToken
    public let functionKeyPressed: KeyboardColorToken
    public let keyText: KeyboardColorToken
    public let secondaryText: KeyboardColorToken
    public let accent: KeyboardColorToken
    public let accentPressed: KeyboardColorToken
    public let accentText: KeyboardColorToken
    public let returnKeySurface: KeyboardColorToken
    public let returnKeyPressed: KeyboardColorToken
    public let returnKeyText: KeyboardColorToken
    public let popupSurface: KeyboardColorToken
    public let popupBorder: KeyboardColorToken
    public let border: KeyboardColorToken
    public let keyShadow: KeyboardColorToken
    public let cornerRadius: Double
}

public enum KeyboardThemeID: String, Codable, CaseIterable, Sendable, Identifiable {
    case system
    case warmCream
    case mintSlate

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: return "Theo hệ thống (iPhone)"
        case .warmCream: return "Kem dịu"
        case .mintSlate: return "Ngọc trầm"
        }
    }

    public func palette(isDark: Bool) -> KeyboardPalette {
        switch self {
        case .system:
            if isDark {
                return KeyboardPalette(
                    background: KeyboardColorToken(hex: 0x1B1C1F),
                    stripBackground: KeyboardColorToken(hex: 0x141518),
                    keySurface: KeyboardColorToken(hex: 0x45474D),
                    keyPressed: KeyboardColorToken(hex: 0x2E3035),
                    functionKeySurface: KeyboardColorToken(hex: 0x2C2E33),
                    functionKeyPressed: KeyboardColorToken(hex: 0x5A5D65),
                    keyText: KeyboardColorToken(hex: 0xFFFFFF),
                    secondaryText: KeyboardColorToken(hex: 0x9EA3AC),
                    accent: KeyboardColorToken(hex: 0x14B8A6),
                    accentPressed: KeyboardColorToken(hex: 0x0D9488),
                    accentText: KeyboardColorToken(hex: 0xFFFFFF),
                    returnKeySurface: KeyboardColorToken(hex: 0x0A84FF),
                    returnKeyPressed: KeyboardColorToken(hex: 0x0066CC),
                    returnKeyText: KeyboardColorToken(hex: 0xFFFFFF),
                    popupSurface: KeyboardColorToken(hex: 0x5A5D65),
                    popupBorder: KeyboardColorToken(hex: 0xFFFFFF, alpha: 0.14),
                    border: KeyboardColorToken(hex: 0x2D3036),
                    keyShadow: KeyboardColorToken(hex: 0x000000, alpha: 0.48),
                    cornerRadius: 9.2
                )
            }
            return KeyboardPalette(
                background: KeyboardColorToken(hex: 0xD8DCE3),
                stripBackground: KeyboardColorToken(hex: 0xE3E6ED),
                keySurface: KeyboardColorToken(hex: 0xFFFFFF),
                keyPressed: KeyboardColorToken(hex: 0xC3C8D0),
                functionKeySurface: KeyboardColorToken(hex: 0xE4E7ED),
                functionKeyPressed: KeyboardColorToken(hex: 0xAEB3BD),
                keyText: KeyboardColorToken(hex: 0x000000),
                secondaryText: KeyboardColorToken(hex: 0x5E646E),
                accent: KeyboardColorToken(hex: 0x0D9488),
                accentPressed: KeyboardColorToken(hex: 0x0F766E),
                accentText: KeyboardColorToken(hex: 0xFFFFFF),
                returnKeySurface: KeyboardColorToken(hex: 0x007AFF),
                returnKeyPressed: KeyboardColorToken(hex: 0x0062CC),
                returnKeyText: KeyboardColorToken(hex: 0xFFFFFF),
                popupSurface: KeyboardColorToken(hex: 0xFFFFFF),
                popupBorder: KeyboardColorToken(hex: 0x000000, alpha: 0.08),
                border: KeyboardColorToken(hex: 0xC9CED6),
                keyShadow: KeyboardColorToken(hex: 0x848992, alpha: 0.30),
                cornerRadius: 9.2
            )

        case .warmCream:
            if isDark {
                return KeyboardPalette(
                    background: KeyboardColorToken(hex: 0x241F1B),
                    stripBackground: KeyboardColorToken(hex: 0x1C1815),
                    keySurface: KeyboardColorToken(hex: 0x3D352E),
                    keyPressed: KeyboardColorToken(hex: 0x2B2520),
                    functionKeySurface: KeyboardColorToken(hex: 0x2F2923),
                    functionKeyPressed: KeyboardColorToken(hex: 0x50463C),
                    keyText: KeyboardColorToken(hex: 0xFAF3E8),
                    secondaryText: KeyboardColorToken(hex: 0xC4B6A4),
                    accent: KeyboardColorToken(hex: 0x0F9D9B),
                    accentPressed: KeyboardColorToken(hex: 0x0C7D7B),
                    accentText: KeyboardColorToken(hex: 0xFFFFFF),
                    returnKeySurface: KeyboardColorToken(hex: 0x0F9D9B),
                    returnKeyPressed: KeyboardColorToken(hex: 0x0C7D7B),
                    returnKeyText: KeyboardColorToken(hex: 0xFFFFFF),
                    popupSurface: KeyboardColorToken(hex: 0x50463C),
                    popupBorder: KeyboardColorToken(hex: 0xFAF3E8, alpha: 0.14),
                    border: KeyboardColorToken(hex: 0x3A322B),
                    keyShadow: KeyboardColorToken(hex: 0x0F0B08, alpha: 0.45),
                    cornerRadius: 9.2
                )
            }
            return KeyboardPalette(
                background: KeyboardColorToken(hex: 0xEAE4D9),
                stripBackground: KeyboardColorToken(hex: 0xF5EFE6),
                keySurface: KeyboardColorToken(hex: 0xFFFDF9),
                keyPressed: KeyboardColorToken(hex: 0xD4CBBF),
                functionKeySurface: KeyboardColorToken(hex: 0xDED6C9),
                functionKeyPressed: KeyboardColorToken(hex: 0xC2B7A6),
                keyText: KeyboardColorToken(hex: 0x2A231D),
                secondaryText: KeyboardColorToken(hex: 0x6A5E52),
                accent: KeyboardColorToken(hex: 0x0D9488),
                accentPressed: KeyboardColorToken(hex: 0x0F766E),
                accentText: KeyboardColorToken(hex: 0xFFFFFF),
                returnKeySurface: KeyboardColorToken(hex: 0x0D9488),
                returnKeyPressed: KeyboardColorToken(hex: 0x0F766E),
                returnKeyText: KeyboardColorToken(hex: 0xFFFFFF),
                popupSurface: KeyboardColorToken(hex: 0xFFFDF9),
                popupBorder: KeyboardColorToken(hex: 0x2A231D, alpha: 0.08),
                border: KeyboardColorToken(hex: 0xD7CEC0),
                keyShadow: KeyboardColorToken(hex: 0x3D2E1E, alpha: 0.18),
                cornerRadius: 9.2
            )

        case .mintSlate:
            return KeyboardPalette(
                background: KeyboardColorToken(hex: 0x162426),
                stripBackground: KeyboardColorToken(hex: 0x101B1D),
                keySurface: KeyboardColorToken(hex: 0x243A3E),
                keyPressed: KeyboardColorToken(hex: 0x192A2D),
                functionKeySurface: KeyboardColorToken(hex: 0x1C2E31),
                functionKeyPressed: KeyboardColorToken(hex: 0x355358),
                keyText: KeyboardColorToken(hex: 0xEBF7F6),
                secondaryText: KeyboardColorToken(hex: 0x92B5B3),
                accent: KeyboardColorToken(hex: 0x2DD4BF),
                accentPressed: KeyboardColorToken(hex: 0x14B8A6),
                accentText: KeyboardColorToken(hex: 0x082F2C),
                returnKeySurface: KeyboardColorToken(hex: 0x2DD4BF),
                returnKeyPressed: KeyboardColorToken(hex: 0x14B8A6),
                returnKeyText: KeyboardColorToken(hex: 0x082F2C),
                popupSurface: KeyboardColorToken(hex: 0x324F54),
                popupBorder: KeyboardColorToken(hex: 0xEBF7F6, alpha: 0.14),
                border: KeyboardColorToken(hex: 0x22383B),
                keyShadow: KeyboardColorToken(hex: 0x060E0F, alpha: 0.45),
                cornerRadius: 9.0
            )
        }
    }
}
