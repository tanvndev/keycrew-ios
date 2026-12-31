import XCTest
@testable import KeyCrewCore

final class KeyboardLayoutModelTests: XCTestCase {
    private let layout = KeyboardLayoutModel()

    func testQwertyRowCountsAndOrder() {
        let rows = layout.rows(
            page: .letters,
            shiftMode: .lower,
            needsInputModeSwitchKey: true,
            returnKeyKind: .default
        )
        XCTAssertEqual(rows.count, 4)
        XCTAssertEqual(rows[0].map(\.label), ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"])
        XCTAssertEqual(rows[1].map(\.label), ["a", "s", "d", "f", "g", "h", "j", "k", "l"])
        XCTAssertEqual(rows[2].first?.kind, .shift)
        XCTAssertEqual(rows[2].last?.kind, .backspace)
        XCTAssertEqual(rows[2].dropFirst().dropLast().map(\.label), ["z", "x", "c", "v", "b", "n", "m"])
        XCTAssertTrue(rows[3].contains(where: { $0.kind == .globe }))
    }

    func testGlobeHiddenWhenSystemProvidesIt() {
        let rows = layout.rows(
            page: .letters,
            shiftMode: .lower,
            needsInputModeSwitchKey: false,
            returnKeyKind: .search
        )
        XCTAssertFalse(rows[3].contains(where: { $0.kind == .globe }))
        XCTAssertEqual(rows[3].last?.label, "Tìm")
    }

    func testMiddleRowIsCenteredHalfKeyOffset() {
        let result = layout.computePlacedKeys(
            containerWidth: 393,
            isCompactHeight: false,
            page: .letters,
            shiftMode: .lower,
            needsInputModeSwitchKey: false,
            returnKeyKind: .default
        )
        guard let q = result.keys.first(where: { $0.descriptor.id == "letter_q" }),
              let w = result.keys.first(where: { $0.descriptor.id == "letter_w" }),
              let a = result.keys.first(where: { $0.descriptor.id == "letter_a" }),
              let l = result.keys.first(where: { $0.descriptor.id == "letter_l" }),
              let p = result.keys.first(where: { $0.descriptor.id == "letter_p" }) else {
            return XCTFail("Missing expected keys")
        }
        let expectedOffset = (w.frame.x - q.frame.x) * 0.5
        XCTAssertEqual(a.frame.x - q.frame.x, expectedOffset, accuracy: 0.5)
        XCTAssertEqual(p.frame.maxX - l.frame.maxX, expectedOffset, accuracy: 0.5)
    }

    func testCompactLandscapeAndLargeSizesStayInBounds() {
        for (width, compact) in [(320.0, false), (375.0, false), (430.0, false), (667.0, true), (852.0, true)] {
            let result = layout.computePlacedKeys(
                containerWidth: width,
                isCompactHeight: compact,
                page: .letters,
                shiftMode: .lower,
                needsInputModeSwitchKey: true,
                returnKeyKind: .send
            )
            for key in result.keys {
                XCTAssertGreaterThanOrEqual(key.frame.x, 0)
                XCTAssertLessThanOrEqual(key.frame.maxX, width + 0.01)
                XCTAssertGreaterThan(key.frame.width, 0)
                XCTAssertGreaterThan(key.frame.height, 0)
            }
        }
    }

    func testEmailAndURLBottomRows() {
        let emailRows = layout.rows(
            page: .letters,
            shiftMode: .lower,
            needsInputModeSwitchKey: false,
            returnKeyKind: .next,
            contentType: .email
        )
        XCTAssertTrue(emailRows[3].contains(where: { $0.label == "@" }))
        XCTAssertTrue(emailRows[3].contains(where: { $0.label == "." }))

        let urlRows = layout.rows(
            page: .letters,
            shiftMode: .lower,
            needsInputModeSwitchKey: false,
            returnKeyKind: .go,
            contentType: .url
        )
        XCTAssertTrue(urlRows[3].contains(where: { $0.label == "." }))
        XCTAssertTrue(urlRows[3].contains(where: { $0.label == "/" }))
    }

    func testNumbersAndSymbolsPages() {
        let numRows = layout.rows(page: .numbers, shiftMode: .lower, needsInputModeSwitchKey: false, returnKeyKind: .default)
        XCTAssertEqual(numRows[0].map(\.label), ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"])
        XCTAssertEqual(numRows[2].first?.label, "#+=")
        XCTAssertEqual(numRows[3].first?.label, "ABC")

        let symRows = layout.rows(page: .symbols, shiftMode: .lower, needsInputModeSwitchKey: false, returnKeyKind: .default)
        XCTAssertEqual(symRows[2].first?.label, "123")
        XCTAssertEqual(symRows[3].first?.label, "ABC")
    }
}
