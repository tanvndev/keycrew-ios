import Foundation
import KeyCrewCore

/// Holds in-app preview state ONLY. Because KeyCrew intentionally uses no App Group and
/// no Full Access, preferences changed here do not auto-sync to the keyboard extension.
@MainActor
final class PreviewStore: ObservableObject {
    @Published var preferences: KeyboardPreferences = KeyboardPreferences()
    @Published var previewDraft: String = ""
    @Published var previewCursorOffset: Int = 0
    @Published var isSpaceTrackpadActive: Bool = false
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

    func setTrackpadActive(_ active: Bool) {
        if isSpaceTrackpadActive != active {
            isSpaceTrackpadActive = active
        }
    }

    func insertFromPreview(_ text: String) {
        bufferProxy.sync(with: previewDraft)
        session.insertText(text, proxy: bufferProxy)
        previewDraft = bufferProxy.text
        previewCursorOffset = bufferProxy.cursorOffset
    }

    func deleteFromPreview() {
        bufferProxy.sync(with: previewDraft)
        session.deleteBackward(proxy: bufferProxy)
        previewDraft = bufferProxy.text
        previewCursorOffset = bufferProxy.cursorOffset
    }

    func returnFromPreview() {
        bufferProxy.sync(with: previewDraft)
        session.insertReturn(proxy: bufferProxy)
        previewDraft = bufferProxy.text
        previewCursorOffset = bufferProxy.cursorOffset
    }

    func movePreviewCursor(by offset: Int) {
        bufferProxy.sync(with: previewDraft)
        session.moveCursor(byCharacterOffset: offset, proxy: bufferProxy)
        previewDraft = bufferProxy.text
        previewCursorOffset = bufferProxy.cursorOffset
    }

    func setPreviewCursorToEnd() {
        session.resetComposition()
        bufferProxy.sync(with: previewDraft)
        bufferProxy.setCursorOffset(previewDraft.count)
        previewCursorOffset = bufferProxy.cursorOffset
    }

    func clearPreviewDraft() {
        session.resetComposition()
        previewDraft = ""
        previewCursorOffset = 0
        isSpaceTrackpadActive = false
        bufferProxy.sync(with: "")
    }
}

private final class InMemoryPreviewProxy: TextDocumentProxyLike {
    var text: String = ""
    private(set) var cursorOffset: Int = 0

    func sync(with external: String) {
        let nfc = external.precomposedStringWithCanonicalMapping
        if nfc != text {
            text = nfc
            cursorOffset = nfc.count
        }
    }

    func setCursorOffset(_ offset: Int) {
        cursorOffset = min(max(offset, 0), text.count)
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
