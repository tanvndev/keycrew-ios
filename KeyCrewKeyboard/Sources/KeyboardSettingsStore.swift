import Foundation
import KeyCrewCore

/// Stores only non-sensitive keyboard extension preferences inside the extension's own sandbox.
/// Does NOT use App Groups, does NOT request Full Access, and never stores typed text.
final class KeyboardSettingsStore: PreferencesStoring {
    private let defaults: UserDefaults
    private let storageKey = "keycrew.extension.preferences.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadPreferences() -> KeyboardPreferences {
        guard let data = defaults.data(forKey: storageKey) else {
            return KeyboardPreferences()
        }
        guard let decoded = try? JSONDecoder().decode(KeyboardPreferences.self, from: data) else {
            return KeyboardPreferences()
        }
        return decoded
    }

    func savePreferences(_ preferences: KeyboardPreferences) {
        guard let data = try? JSONEncoder().encode(preferences) else {
            return
        }
        defaults.set(data, forKey: storageKey)
    }
}
