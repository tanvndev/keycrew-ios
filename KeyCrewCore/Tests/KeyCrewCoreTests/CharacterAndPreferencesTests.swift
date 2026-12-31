import XCTest
@testable import KeyCrewCore

final class CharacterAndPreferencesTests: XCTestCase {
    func testCatalogContainsMucTiDeoAndLuffy() {
        XCTAssertGreaterThanOrEqual(CharacterCatalog.all.count, 3)
        XCTAssertEqual(CharacterCatalog.profile(for: CharacterCatalog.mucID).name, "Mực")
        XCTAssertEqual(CharacterCatalog.profile(for: CharacterCatalog.tiDeoID).name, "Tí Dẻo")
        XCTAssertEqual(CharacterCatalog.profile(for: CharacterCatalog.luffyID).name, "Luffy")
        XCTAssertEqual(CharacterCatalog.profile(for: "unknown-id").id, CharacterCatalog.mucID)
    }

    func testReactionEventNormalizesCoordinatesAndSide() {
        let left = MascotReactionEvent(kind: .tapKey, normalizedX: -0.2, normalizedY: 0.5)
        XCTAssertEqual(left.normalizedX, 0.0)
        XCTAssertTrue(left.isLeftSide)

        let right = MascotReactionEvent(kind: .tapKey, normalizedX: 1.5, normalizedY: 2.0)
        XCTAssertEqual(right.normalizedX, 1.0)
        XCTAssertEqual(right.normalizedY, 1.0)
        XCTAssertFalse(right.isLeftSide)
    }

    func testPreferencesBackwardCompatibleDecoding() throws {
        let partialJSON = Data(#"{"selectedCharacterID":"ti-deo"}"#.utf8)
        let decoded = try JSONDecoder().decode(KeyboardPreferences.self, from: partialJSON)
        XCTAssertEqual(decoded.selectedCharacterID, CharacterCatalog.tiDeoID)
        XCTAssertEqual(decoded.themeID, .system)
        XCTAssertEqual(decoded.language, .vietnamese)
        XCTAssertTrue(decoded.animationsEnabled)
        XCTAssertFalse(decoded.isMascotStripCollapsed)
        XCTAssertTrue(decoded.hapticsEnabled)

        let unknownJSON = Data(#"{"selectedCharacterID":"future-pet","themeID":"neon"}"#.utf8)
        let fallback = try JSONDecoder().decode(KeyboardPreferences.self, from: unknownJSON)
        XCTAssertEqual(fallback.selectedCharacterID, CharacterCatalog.mucID)
        XCTAssertEqual(fallback.themeID, .system)
    }

    func testNextCharacterCycles() {
        var prefs = KeyboardPreferences(selectedCharacterID: CharacterCatalog.mucID)
        XCTAssertEqual(prefs.nextCharacter().id, CharacterCatalog.tiDeoID)
        prefs.selectedCharacterID = CharacterCatalog.tiDeoID
        XCTAssertEqual(prefs.nextCharacter().id, CharacterCatalog.luffyID)
        prefs.selectedCharacterID = CharacterCatalog.luffyID
        XCTAssertEqual(prefs.nextCharacter().id, CharacterCatalog.mucID)
    }
}
