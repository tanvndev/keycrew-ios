import Foundation

/// Non-sensitive keyboard UI preferences. Never stores typed text or secrets.
public struct KeyboardPreferences: Codable, Equatable, Sendable {
    public var selectedCharacterID: String
    public var themeID: KeyboardThemeID
    public var language: InputLanguage
    public var animationsEnabled: Bool
    public var isMascotStripCollapsed: Bool
    public var hapticsEnabled: Bool

    public init(
        selectedCharacterID: String = CharacterCatalog.mucID,
        themeID: KeyboardThemeID = .system,
        language: InputLanguage = .vietnamese,
        animationsEnabled: Bool = true,
        isMascotStripCollapsed: Bool = false,
        hapticsEnabled: Bool = true
    ) {
        self.selectedCharacterID = CharacterCatalog.profile(for: selectedCharacterID).id
        self.themeID = themeID
        self.language = language
        self.animationsEnabled = animationsEnabled
        self.isMascotStripCollapsed = isMascotStripCollapsed
        self.hapticsEnabled = hapticsEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case selectedCharacterID
        case themeID
        case language
        case animationsEnabled
        case isMascotStripCollapsed
        case hapticsEnabled
    }

    /// Backward-compatible decoder that tolerates missing or unknown future fields gracefully.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawChar = try container.decodeIfPresent(String.self, forKey: .selectedCharacterID) ?? CharacterCatalog.mucID
        self.selectedCharacterID = CharacterCatalog.profile(for: rawChar).id
        let rawTheme = try container.decodeIfPresent(String.self, forKey: .themeID) ?? KeyboardThemeID.system.rawValue
        self.themeID = KeyboardThemeID(rawValue: rawTheme) ?? .system
        let rawLang = try container.decodeIfPresent(String.self, forKey: .language) ?? InputLanguage.vietnamese.rawValue
        self.language = InputLanguage(rawValue: rawLang) ?? .vietnamese
        self.animationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .animationsEnabled) ?? true
        self.isMascotStripCollapsed = try container.decodeIfPresent(Bool.self, forKey: .isMascotStripCollapsed) ?? false
        self.hapticsEnabled = try container.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? true
    }

    public func nextCharacter() -> CharacterProfile {
        let list = CharacterCatalog.all
        guard let idx = list.firstIndex(where: { $0.id == selectedCharacterID }) else {
            return CharacterCatalog.muc
        }
        return list[(idx + 1) % list.count]
    }
}

public protocol PreferencesStoring: AnyObject {
    func loadPreferences() -> KeyboardPreferences
    func savePreferences(_ preferences: KeyboardPreferences)
}

/// Thread-safe-enough in-memory store for previews and tests.
public final class MemoryPreferencesStore: PreferencesStoring {
    private var value: KeyboardPreferences

    public init(initial: KeyboardPreferences = .init()) {
        self.value = initial
    }

    public func loadPreferences() -> KeyboardPreferences {
        value
    }

    public func savePreferences(_ preferences: KeyboardPreferences) {
        value = preferences
    }
}
