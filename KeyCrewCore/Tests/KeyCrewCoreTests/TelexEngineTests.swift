import XCTest
@testable import KeyCrewCore

final class TelexEngineTests: XCTestCase {
    private let engine = TelexEngine()

    func testRequiredAcceptancePhrases() {
        XCTAssertEqual(engine.convert("tieengs Vieetj"), "tiếng Việt")
        XCTAssertEqual(engine.convert("Tooi yeeu Vieetj Nam"), "Tôi yêu Việt Nam")
        XCTAssertEqual(engine.convert("ddawng"), "đăng")
        XCTAssertEqual(engine.convert("dduwowngf"), "đường")
        XCTAssertEqual(engine.convert("nguwowif"), "người")
        XCTAssertEqual(engine.convert("quas"), "quá")
        XCTAssertEqual(engine.convert("giair"), "giải")
        XCTAssertEqual(engine.convert("chaof"), "chào")
        XCTAssertEqual(engine.convert("xin chaof, anh Taan!"), "xin chào, anh Tân!")
    }

    func testVowelAndConsonantModifiers() {
        XCTAssertEqual(engine.convert("aa"), "â")
        XCTAssertEqual(engine.convert("aw"), "ă")
        XCTAssertEqual(engine.convert("ee"), "ê")
        XCTAssertEqual(engine.convert("oo"), "ô")
        XCTAssertEqual(engine.convert("ow"), "ơ")
        XCTAssertEqual(engine.convert("uw"), "ư")
        XCTAssertEqual(engine.convert("dd"), "đ")
        XCTAssertEqual(engine.convert("nguowif"), "người")
        XCTAssertEqual(engine.convert("nuowcs"), "nước")
        XCTAssertEqual(engine.convert("hoawcj"), "hoặc")
        XCTAssertEqual(engine.convert("muaw"), "mưa")
        XCTAssertEqual(engine.convert("quawng"), "quăng")
    }

    func testToneMarksAndReplacement() {
        XCTAssertEqual(engine.convert("as"), "á")
        XCTAssertEqual(engine.convert("af"), "à")
        XCTAssertEqual(engine.convert("ar"), "ả")
        XCTAssertEqual(engine.convert("ax"), "ã")
        XCTAssertEqual(engine.convert("aj"), "ạ")
        // Replace existing tone.
        XCTAssertEqual(engine.convert("hoafs"), "hoá")
        XCTAssertEqual(engine.convert("tieengsf"), "tiềng")
        XCTAssertEqual(engine.convert("tieengsr"), "tiểng")
        XCTAssertEqual(engine.convert("tieengsx"), "tiễng")
        XCTAssertEqual(engine.convert("tieengsj"), "tiệng")
    }

    func testToneRemovalWithZ() {
        XCTAssertEqual(engine.convert("hoafz"), "hoa")
        XCTAssertEqual(engine.convert("tieengsz"), "tiêng")
        XCTAssertEqual(engine.convert("ddawngsz"), "đăng")
        XCTAssertEqual(engine.convert("tieengszz"), "tiêngz")
        XCTAssertEqual(engine.convert("hoaz"), "hoaz")
    }

    func testFreeOrderModifiersAndTones() {
        XCTAssertEqual(engine.convert("tiengse"), "tiếng")
        XCTAssertEqual(engine.convert("Vieejt"), "Việt")
        XCTAssertEqual(engine.convert("ngufowi"), "người")
        XCTAssertEqual(engine.convert("ngufowif"), "ngươif")
        XCTAssertEqual(engine.convert("duowcj"), "dược")
    }

    func testOnsetsQuAndGi() {
        XCTAssertEqual(engine.convert("quys"), "quý")
        XCTAssertEqual(engine.convert("quos"), "quó")
        XCTAssertEqual(engine.convert("quw"), "quw")
        XCTAssertEqual(engine.convert("gif"), "gì")
        XCTAssertEqual(engine.convert("ginf"), "gìn")
        XCTAssertEqual(engine.convert("gias"), "giá")
        XCTAssertEqual(engine.convert("gieets"), "giết")
        XCTAssertEqual(engine.convert("giuowngf"), "giường")
        XCTAssertEqual(engine.convert("giups"), "giúp")
    }

    func testRepeatKeyEscape() {
        XCTAssertEqual(engine.convert("aaa"), "aa")
        XCTAssertEqual(engine.convert("aaaa"), "aaa")
        XCTAssertEqual(engine.convert("eee"), "ee")
        XCTAssertEqual(engine.convert("ooo"), "oo")
        XCTAssertEqual(engine.convert("aww"), "aw")
        XCTAssertEqual(engine.convert("oww"), "ow")
        XCTAssertEqual(engine.convert("uww"), "uw")
        XCTAssertEqual(engine.convert("ddd"), "dd")
        XCTAssertEqual(engine.convert("dddd"), "ddd")
        XCTAssertEqual(engine.convert("ass"), "as")
        XCTAssertEqual(engine.convert("aff"), "af")
        XCTAssertEqual(engine.convert("arr"), "ar")
        XCTAssertEqual(engine.convert("axx"), "ax")
        XCTAssertEqual(engine.convert("ajj"), "aj")
        XCTAssertEqual(engine.convert("dduwoww"), "đưow")
    }

    func testUppercaseAndMixedCase() {
        XCTAssertEqual(engine.convert("TIEENGS VIEETJ"), "TIẾNG VIỆT")
        XCTAssertEqual(engine.convert("DDAWNG"), "ĐĂNG")
        XCTAssertEqual(engine.convert("DDUWOWNGF"), "ĐƯỜNG")
        XCTAssertEqual(engine.convert("NGUWOWIF"), "NGƯỜI")
        XCTAssertEqual(engine.convert("Ddawng"), "Đăng")
        XCTAssertEqual(engine.convert("Taan"), "Tân")
        XCTAssertEqual(engine.convert("DDd"), "Dd")
    }

    func testPunctuationNumbersAndStandaloneW() {
        XCTAssertEqual(engine.convert("1234567890"), "1234567890")
        XCTAssertEqual(engine.convert("Ngayf 31/12/2026!"), "Ngày 31/12/2026!")
        XCTAssertEqual(engine.convert("wi"), "wi")
        XCTAssertEqual(engine.convert("web"), "web")
        XCTAssertEqual(engine.convert("dad"), "dad")
    }

    func testUnicodeNFCNormalizationAndCharacterDeletion() {
        let output = engine.convert("tieengs")
        XCTAssertEqual(output, output.precomposedStringWithCanonicalMapping)
        XCTAssertEqual(output.count, 5) // t, i, ế, n, g

        var state = TelexEngine.WordState(text: output)
        state = engine.deleteLastCharacter(from: state)
        XCTAssertEqual(state.text, "tiến")
        state = engine.deleteLastCharacter(from: state)
        XCTAssertEqual(state.text, "tiế")
        state = engine.apply("t", to: state)
        XCTAssertEqual(state.text, "tiết")
    }
}
