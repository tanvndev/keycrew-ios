import Foundation

/// Input language mode for KeyCrew typing.
public enum InputLanguage: String, Codable, CaseIterable, Sendable {
    case vietnamese = "vi"
    case english = "en"

    public var shortLabel: String {
        switch self {
        case .vietnamese: return "VI"
        case .english: return "EN"
        }
    }

    public var accessibilityLabel: String {
        switch self {
        case .vietnamese: return "Tiếng Việt Telex"
        case .english: return "Tiếng Anh nguyên văn"
        }
    }

    public func toggled() -> InputLanguage {
        self == .vietnamese ? .english : .vietnamese
    }
}

/// Manages active word composition against a `TextDocumentProxyLike` while enforcing
/// strict context safety so KeyCrew never deletes unrelated user text.
public final class InputSessionController {
    public private(set) var language: InputLanguage
    public private(set) var wordState: TelexEngine.WordState = .init()
    private let engine: TelexEngine

    public init(language: InputLanguage = .vietnamese, engine: TelexEngine = .init()) {
        self.language = language
        self.engine = engine
    }

    public var currentComposingText: String {
        wordState.text
    }

    /// Switches between VI and EN without losing already inserted characters.
    public func setLanguage(_ newLanguage: InputLanguage) {
        guard language != newLanguage else { return }
        language = newLanguage
        wordState = .init()
    }

    /// Clears the in-memory composing buffer after external cursor/field/selection changes.
    public func handleExternalContextChange() {
        wordState = .init()
    }

    /// Clears composing state explicitly when switching layouts or dismissing keyboard.
    public func resetComposition() {
        wordState = .init()
    }

    /// Handles a typed text payload (single letter, digit, punctuation, symbol, or space).
    /// Returns true if input was inserted.
    @discardableResult
    public func insertText(_ text: String, proxy: TextDocumentProxyLike) -> Bool {
        let normalized = text.precomposedStringWithCanonicalMapping
        guard !normalized.isEmpty else { return false }

        // If host has selected text, commit/discard previous composition so we only replace selection.
        if let selected = proxy.selectedText, !selected.isEmpty {
            wordState = .init()
        }

        // English mode, multi-character payloads, or non-letter characters always bypass Telex.
        guard language == .vietnamese,
              normalized.count == 1,
              let ch = normalized.first,
              TelexEngine.isWordLetter(ch) else {
            wordState = .init()
            proxy.insertText(normalized)
            return true
        }

        // Verify that the host's document context before the cursor still matches our in-memory word.
        if !wordState.isEmpty {
            guard let before = proxy.documentContextBeforeInput else {
                // Context is unavailable (nil): do not delete blindly to guess!
                wordState = .init()
                proxy.insertText(normalized)
                wordState = TelexEngine.WordState(text: normalized)
                return true
            }
            let normalizedBefore = before.precomposedStringWithCanonicalMapping
            if !normalizedBefore.hasSuffix(wordState.text) {
                // Cursor moved, host autocorrected, or context was truncated before our full word.
                wordState = .init()
            }
        }

        let previousText = wordState.text
        let nextState = engine.apply(ch, to: wordState)
        applyMinimalDiff(from: previousText, to: nextState.text, proxy: proxy)
        wordState = nextState
        return true
    }

    /// Deletes one visible character safely and updates composing state without risking mismatch.
    public func deleteBackward(proxy: TextDocumentProxyLike) {
        if let selected = proxy.selectedText, !selected.isEmpty {
            wordState = .init()
            proxy.deleteBackward()
            return
        }

        if !wordState.isEmpty {
            guard let before = proxy.documentContextBeforeInput else {
                wordState = .init()
                proxy.deleteBackward()
                return
            }
            let normalizedBefore = before.precomposedStringWithCanonicalMapping
            if normalizedBefore.hasSuffix(wordState.text) {
                wordState = engine.deleteLastCharacter(from: wordState)
            } else {
                wordState = .init()
            }
        }
        proxy.deleteBackward()
    }

    /// Moves cursor by character offset and ends active word composition.
    public func moveCursor(byCharacterOffset offset: Int, proxy: TextDocumentProxyLike) {
        guard offset != 0 else { return }
        wordState = .init()
        proxy.adjustTextPosition(byCharacterOffset: offset)
    }

    /// Performs a return action cleanly and resets active composition.
    public func insertReturn(proxy: TextDocumentProxyLike) {
        wordState = .init()
        proxy.insertText("\n")
    }

    // MARK: - Minimal Character Diff

    private func applyMinimalDiff(from oldText: String, to newText: String, proxy: TextDocumentProxyLike) {
        let oldChars = Array(oldText.precomposedStringWithCanonicalMapping)
        let newChars = Array(newText.precomposedStringWithCanonicalMapping)

        var commonPrefix = 0
        let maxPrefix = min(oldChars.count, newChars.count)
        while commonPrefix < maxPrefix && oldChars[commonPrefix] == newChars[commonPrefix] {
            commonPrefix += 1
        }

        let deletionsNeeded = oldChars.count - commonPrefix
        for _ in 0..<deletionsNeeded {
            proxy.deleteBackward()
        }

        if commonPrefix < newChars.count {
            let suffix = String(newChars[commonPrefix...])
            proxy.insertText(suffix)
        }
    }
}
