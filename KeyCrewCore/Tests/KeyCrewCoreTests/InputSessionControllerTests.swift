import XCTest
@testable import KeyCrewCore

private final class MockTextDocumentProxy: TextDocumentProxyLike {
    var buffer: String
    var cursorOffsetFromStart: Int
    var selectedRange: Range<Int>?
    var forceNilBeforeContext: Bool = false
    var maxBeforeContextLength: Int?
    var keyboardType: KeyboardContentType = .default
    var returnKeyKind: KeyboardReturnKeyKind = .default

    private(set) var deleteCallCount = 0
    private(set) var insertLog: [String] = []

    init(initial: String = "") {
        self.buffer = initial.precomposedStringWithCanonicalMapping
        self.cursorOffsetFromStart = self.buffer.count
    }

    var documentContextBeforeInput: String? {
        if forceNilBeforeContext { return nil }
        let chars = Array(buffer)
        let clamped = min(max(cursorOffsetFromStart, 0), chars.count)
        var slice = String(chars[0..<clamped])
        if let maxLen = maxBeforeContextLength, slice.count > maxLen {
            slice = String(slice.suffix(maxLen))
        }
        return slice
    }

    var documentContextAfterInput: String? {
        let chars = Array(buffer)
        let clamped = min(max(cursorOffsetFromStart, 0), chars.count)
        return String(chars[clamped...])
    }

    var selectedText: String? {
        guard let range = selectedRange else { return nil }
        let chars = Array(buffer)
        let lower = max(0, min(range.lowerBound, chars.count))
        let upper = max(lower, min(range.upperBound, chars.count))
        guard upper > lower else { return nil }
        return String(chars[lower..<upper])
    }

    func insertText(_ text: String) {
        insertLog.append(text)
        var chars = Array(buffer)
        if let range = selectedRange {
            let lower = max(0, min(range.lowerBound, chars.count))
            let upper = max(lower, min(range.upperBound, chars.count))
            chars.replaceSubrange(lower..<upper, with: Array(text))
            cursorOffsetFromStart = lower + text.count
            selectedRange = nil
        } else {
            let clamped = min(max(cursorOffsetFromStart, 0), chars.count)
            chars.insert(contentsOf: Array(text), at: clamped)
            cursorOffsetFromStart = clamped + text.count
        }
        buffer = String(chars).precomposedStringWithCanonicalMapping
    }

    func deleteBackward() {
        deleteCallCount += 1
        var chars = Array(buffer)
        if let range = selectedRange {
            let lower = max(0, min(range.lowerBound, chars.count))
            let upper = max(lower, min(range.upperBound, chars.count))
            chars.removeSubrange(lower..<upper)
            cursorOffsetFromStart = lower
            selectedRange = nil
        } else if cursorOffsetFromStart > 0 && cursorOffsetFromStart <= chars.count {
            chars.remove(at: cursorOffsetFromStart - 1)
            cursorOffsetFromStart -= 1
        }
        buffer = String(chars).precomposedStringWithCanonicalMapping
    }

    func adjustTextPosition(byCharacterOffset offset: Int) {
        let target = cursorOffsetFromStart + offset
        cursorOffsetFromStart = min(max(target, 0), buffer.count)
        selectedRange = nil
    }
}

final class InputSessionControllerTests: XCTestCase {
    private func type(_ text: String, session: InputSessionController, proxy: MockTextDocumentProxy) {
        for ch in text {
            session.insertText(String(ch), proxy: proxy)
        }
    }

    func testFullVietnameseSentenceTyping() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .vietnamese)
        type("tieengs Vieetj", session: session, proxy: proxy)
        XCTAssertEqual(proxy.buffer, "tiếng Việt")
    }

    func testEnglishModeLeavesInputUntouched() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .english)
        type("tieengs Vieetj ddawng", session: session, proxy: proxy)
        XCTAssertEqual(proxy.buffer, "tieengs Vieetj ddawng")
    }

    func testSwitchingLanguagePreservesExistingWord() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .vietnamese)
        type("chaof ", session: session, proxy: proxy)
        session.setLanguage(.english)
        type("developer", session: session, proxy: proxy)
        XCTAssertEqual(proxy.buffer, "chào developer")
        session.setLanguage(.vietnamese)
        type(" nhes!", session: session, proxy: proxy)
        XCTAssertEqual(proxy.buffer, "chào developer nhé!")
    }

    func testContinuousDeletionUpdatesComposition() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .vietnamese)
        type("tieengs", session: session, proxy: proxy)
        XCTAssertEqual(proxy.buffer, "tiếng")
        session.deleteBackward(proxy: proxy)
        session.deleteBackward(proxy: proxy)
        XCTAssertEqual(proxy.buffer, "tiế")
        session.insertText("t", proxy: proxy)
        XCTAssertEqual(proxy.buffer, "tiết")
    }

    func testCursorMovePreventsDestructiveDeletion() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .vietnamese)
        type("Tooi ", session: session, proxy: proxy)
        type("yeeu", session: session, proxy: proxy)
        // Simulate external cursor move to beginning.
        proxy.cursorOffsetFromStart = 0
        let deletesBefore = proxy.deleteCallCount
        session.insertText("a", proxy: proxy)
        XCTAssertEqual(proxy.deleteCallCount, deletesBefore)
        XCTAssertEqual(proxy.buffer, "aTôi yêu")
    }

    func testSelectedTextReplacesSafely() {
        let proxy = MockTextDocumentProxy(initial: "xin chào")
        let session = InputSessionController(language: .vietnamese)
        type(" ", session: session, proxy: proxy)
        // Select "chào" (indices 4..<8)
        proxy.selectedRange = 4..<8
        let deletesBefore = proxy.deleteCallCount
        type("anh", session: session, proxy: proxy)
        XCTAssertEqual(proxy.deleteCallCount, deletesBefore)
        XCTAssertEqual(proxy.buffer, "xin anh ")
    }

    func testNilContextNeverDeletesBlindly() {
        let proxy = MockTextDocumentProxy(initial: "Giữ nguyên ")
        let session = InputSessionController(language: .vietnamese)
        session.insertText("t", proxy: proxy)
        proxy.forceNilBeforeContext = true
        let deletesBefore = proxy.deleteCallCount
        session.insertText("e", proxy: proxy)
        XCTAssertEqual(proxy.deleteCallCount, deletesBefore)
        XCTAssertEqual(proxy.buffer, "Giữ nguyên te")
    }

    func testTruncatedContextResetsCompositionSafely() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .vietnamese)
        type("tieeng", session: session, proxy: proxy)
        // Host only reports the last 2 characters before cursor.
        proxy.maxBeforeContextLength = 2
        let deletesBefore = proxy.deleteCallCount
        session.insertText("s", proxy: proxy)
        XCTAssertEqual(proxy.deleteCallCount, deletesBefore)
        XCTAssertEqual(proxy.buffer, "tiêngs")
    }

    func testMoveCursorResetsComposition() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .vietnamese)
        type("chaof", session: session, proxy: proxy)
        session.moveCursor(byCharacterOffset: -1, proxy: proxy)
        XCTAssertEqual(session.currentComposingText, "")
        XCTAssertEqual(proxy.cursorOffsetFromStart, 3)
    }

    func testMoveCursorAndEditInMiddle() {
        let proxy = MockTextDocumentProxy()
        let session = InputSessionController(language: .vietnamese)
        type("tieengs Vieetj", session: session, proxy: proxy)
        XCTAssertEqual(proxy.buffer, "tiếng Việt")
        // Move cursor left 5 chars -> between "tiếng" and " Việt"
        session.moveCursor(byCharacterOffset: -5, proxy: proxy)
        XCTAssertEqual(proxy.cursorOffsetFromStart, 5)
        type(" cuar", session: session, proxy: proxy)
        XCTAssertEqual(proxy.buffer, "tiếng của Việt")
    }
}
