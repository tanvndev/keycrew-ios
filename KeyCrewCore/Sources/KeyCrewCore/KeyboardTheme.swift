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
        case .system: return "Theo hệ thống"
        case .warmCream: return "Kem dịu"
        case .mintSlate: return "Ngọc trầm"
        }
    }

    public func palette(isDark: Bool) -> KeyboardPalette {
        switch self {
        case .system:
            if isDark {
                return KeyboardPalette(
                    background: KeyboardColorToken(hex: 0x1B1F22),
                    stripBackground: KeyboardColorToken(hex: 0x14181B),
                    keySurface: KeyboardColorToken(hex: 0x343B40),
                    keyPressed: KeyboardColorToken(hex: 0x465057),
                    functionKeySurface: KeyboardColorToken(hex: 0x262C31),
                    functionKeyPressed: KeyboardColorToken(hex: 0x363F46),
                    keyText: KeyboardColorToken(hex: 0xF3F6F7),
                    secondaryText: KeyboardColorToken(hex: 0xAAB6BC),
                    accent: KeyboardColorToken(hex: 0x14B8A6),
                    accentPressed: KeyboardColorToken(hex: 0x0D9488),
                    accentText: KeyboardColorToken(hex: 0xFFFFFF),
                    border: KeyboardColorToken(hex: 0x2F373C),
                    keyShadow: KeyboardColorToken(hex: 0x090C0E, alpha: 0.45),
                    cornerRadius: 8.5
                )
            }
            return KeyboardPalette(
                background: KeyboardColorToken(hex: 0xE7ECEB),
                stripBackground: KeyboardColorToken(hex: 0xF5F8F7),
                keySurface: KeyboardColorToken(hex: 0xFFFFFF),
                keyPressed: KeyboardColorToken(hex: 0xDCE8E6),
                functionKeySurface: KeyboardColorToken(hex: 0xCFD8D7),
                functionKeyPressed: KeyboardColorToken(hex: 0xBDC9C8),
                keyText: KeyboardColorToken(hex: 0x152224),
                secondaryText: KeyboardColorToken(hex: 0x516466),
                accent: KeyboardColorToken(hex: 0x0D9488),
                accentPressed: KeyboardColorToken(hex: 0x0F766E),
                accentText: KeyboardColorToken(hex: 0xFFFFFF),
                border: KeyboardColorToken(hex: 0xD2DCDA),
                keyShadow: KeyboardColorToken(hex: 0x1A2E2E, alpha: 0.16),
                cornerRadius: 8.5
            )

        case .warmCream:
            if isDark {
                return KeyboardPalette(
                    background: KeyboardColorToken(hex: 0x241F1B),
                    stripBackground: KeyboardColorToken(hex: 0x1C1815),
                    keySurface: KeyboardColorToken(hex: 0x3D352E),
                    keyPressed: KeyboardColorToken(hex: 0x50463C),
                    functionKeySurface: KeyboardColorToken(hex: 0x2F2923),
                    functionKeyPressed: KeyboardColorToken(hex: 0x413830),
                    keyText: KeyboardColorToken(hex: 0xFAF3E8),
                    secondaryText: KeyboardColorToken(hex: 0xC4B6A4),
                    accent: KeyboardColorToken(hex: 0x0F9D9B),
                    accentPressed: KeyboardColorToken(hex: 0x0C7D7B),
                    accentText: KeyboardColorToken(hex: 0xFFFFFF),
                    border: KeyboardColorToken(hex: 0x3A322B),
                    keyShadow: KeyboardColorToken(hex: 0x0F0B08, alpha: 0.45),
                    cornerRadius: 9.0
                )
            }
            return KeyboardPalette(
                background: KeyboardColorToken(hex: 0xEAE4D9),
                stripBackground: KeyboardColorToken(hex: 0xF8F4EC),
                keySurface: KeyboardColorToken(hex: 0xFFFDF9),
                keyPressed: KeyboardColorToken(hex: 0xEDE2D1),
                functionKeySurface: KeyboardColorToken(hex: 0xD9D0C2),
                functionKeyPressed: KeyboardColorToken(hex: 0xC8BDAC),
                keyText: KeyboardColorToken(hex: 0x2A231D),
                secondaryText: KeyboardColorToken(hex: 0x6A5E52),
                accent: KeyboardColorToken(hex: 0x0D9488),
                accentPressed: KeyboardColorToken(hex: 0x0F766E),
                accentText: KeyboardColorToken(hex: 0xFFFFFF),
                border: KeyboardColorToken(hex: 0xD7CEC0),
                keyShadow: KeyboardColorToken(hex: 0x3D2E1E, alpha: 0.14),
                cornerRadius: 9.0
            )

        case .mintSlate:
            return KeyboardPalette(
                background: KeyboardColorToken(hex: 0x162426),
                stripBackground: KeyboardColorToken(hex: 0x101B1D),
                keySurface: KeyboardColorToken(hex: 0x243A3E),
                keyPressed: KeyboardColorToken(hex: 0x324F54),
                functionKeySurface: KeyboardColorToken(hex: 0x1C2E31),
                functionKeyPressed: KeyboardColorToken(hex: 0x284145),
                keyText: KeyboardColorToken(hex: 0xEBF7F6),
                secondaryText: KeyboardColorToken(hex: 0x92B5B3),
                accent: KeyboardColorToken(hex: 0x2DD4BF),
                accentPressed: KeyboardColorToken(hex: 0x14B8A6),
                accentText: KeyboardColorToken(hex: 0x082F2C),
                border: KeyboardColorToken(hex: 0x22383B),
                keyShadow: KeyboardColorToken(hex: 0x060E0F, alpha: 0.45),
                cornerRadius: 8.0
            )
        }
    }
}
