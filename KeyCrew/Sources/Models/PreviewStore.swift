import Foundation
import KeyCrewCore

/// Holds in-app preview state ONLY. Because KeyCrew intentionally uses no App Group and
/// no Full Access, preferences changed here do not auto-sync to the keyboard extension.
@MainActor
final class PreviewStore: ObservableObject {
    @Published var preferences: KeyboardPreferences = KeyboardPreferences()
    @Published var previewDraft: String = ""
    @Published var liveExtensionDraft: String = ""
    @Published var systemComparisonDraft: String = ""

    private let session = InputSessionController(language: .vietnamese)
    private let bufferProxy = InMemoryPreviewProxy()

    init() {
        session.setLanguage(preferences.language)
    }

    var selectedProfile: CharacterProfile {
        CharacterCatalog.profile(for: preferences.selectedCharacterID)
    }

    func updatePreferences(_ updated: KeyboardPreferences) {
        let langChanged = updated.language != preferences.language
        preferences = updated
        if langChanged {
            session.setLanguage(updated.language)
        }
    }

    func insertFromPreview(_ text: String) {
        bufferProxy.sync(with: previewDraft)
        session.insertText(text, proxy: bufferProxy)
        previewDraft = bufferProxy.text
    }

    func deleteFromPreview() {
        bufferProxy.sync(with: previewDraft)
        session.deleteBackward(proxy: bufferProxy)
        previewDraft = bufferProxy.text
    }

    func returnFromPreview() {
        bufferProxy.sync(with: previewDraft)
        session.insertReturn(proxy: bufferProxy)
        previewDraft = bufferProxy.text
    }

    func movePreviewCursor(by offset: Int) {
        bufferProxy.sync(with: previewDraft)
        session.moveCursor(byCharacterOffset: offset, proxy: bufferProxy)
        previewDraft = bufferProxy.text
    }

    func clearPreviewDraft() {
        session.resetComposition()
        previewDraft = ""
        bufferProxy.sync(with: "")
    }
}

private final class InMemoryPreviewProxy: TextDocumentProxyLike {
    var text: String = ""
    private var cursorOffset: Int = 0

    func sync(with external: String) {
        let nfc = external.precomposedStringWithCanonicalMapping
        if nfc != text {
            text = nfc
            cursorOffset = nfc.count
        }
    }

    var documentContextBeforeInput: String? {
        let chars = Array(text)
        let clamped = min(max(cursorOffset, 0), chars.count)
        return String(chars[0..<clamped])
    }

    var documentContextAfterInput: String? {
        let chars = Array(text)
        let clamped = min(max(cursorOffset, 0), chars.count)
        return String(chars[clamped...])
    }

    func insertText(_ inserted: String) {
        var chars = Array(text)
        let clamped = min(max(cursorOffset, 0), chars.count)
        chars.insert(contentsOf: Array(inserted), at: clamped)
        cursorOffset = clamped + inserted.count
        text = String(chars).precomposedStringWithCanonicalMapping
    }

    func deleteBackward() {
        var chars = Array(text)
        guard cursorOffset > 0 && cursorOffset <= chars.count else { return }
        chars.remove(at: cursorOffset - 1)
        cursorOffset -= 1
        text = String(chars).precomposedStringWithCanonicalMapping
    }

    func adjustTextPosition(byCharacterOffset offset: Int) {
        cursorOffset = min(max(cursorOffset + offset, 0), text.count)
    }
}
