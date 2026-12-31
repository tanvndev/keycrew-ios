import XCTest
import KeyCrewCore
@testable import KeyCrew

final class KeyCrewIntegrationTests: XCTestCase {
    func testEmbeddedKeyboardExtensionInfoPlistContract() throws {
        let pluginsURL = Bundle.main.builtInPlugInsURL
        // On simulator unit tests hosted inside KeyCrew.app, verify extension bundle if present.
        if let appexURL = pluginsURL?.appendingPathComponent("KeyCrewKeyboard.appex"),
           let extBundle = Bundle(url: appexURL),
           let info = extBundle.infoDictionary {
            let mainID = Bundle.main.bundleIdentifier ?? ""
            let extID = info["CFBundleIdentifier"] as? String ?? ""
            XCTAssertTrue(extID.hasPrefix(mainID + "."), "Extension bundle ID must share main app prefix")

            let nsExtension = info["NSExtension"] as? [String: Any]
            XCTAssertEqual(nsExtension?["NSExtensionPointIdentifier"] as? String, "com.apple.keyboard-service")
            let attrs = nsExtension?["NSExtensionAttributes"] as? [String: Any]
            XCTAssertEqual(attrs?["RequestsOpenAccess"] as? Bool, false)
        } else {
            throw XCTSkip("KeyCrewKeyboard.appex not embedded in current test host bundle")
        }
    }

    func testSharedMascotRegistryAndKeyboardLayout() {
        let muc = MascotRegistry.makeMascot(for: CharacterCatalog.mucID)
        let tiDeo = MascotRegistry.makeMascot(for: CharacterCatalog.tiDeoID)
        let luffy = MascotRegistry.makeMascot(for: CharacterCatalog.luffyID)
        XCTAssertEqual(muc.profileID, CharacterCatalog.mucID)
        XCTAssertEqual(tiDeo.profileID, CharacterCatalog.tiDeoID)
        XCTAssertEqual(luffy.profileID, CharacterCatalog.luffyID)

        let view = KeyCrewKeyboardView(preferences: KeyboardPreferences())
        view.frame = CGRect(x: 0, y: 0, width: 393, height: 270)
        view.layoutIfNeeded()
        XCTAssertGreaterThan(view.preferredHeight, 180)
    }

    func testTelexIntegrationSmoke() {
        let engine = TelexEngine()
        XCTAssertEqual(engine.convert("tieengs Vieetj"), "tiếng Việt")
        XCTAssertEqual(engine.convert("dduwowngf"), "đường")
    }
}
