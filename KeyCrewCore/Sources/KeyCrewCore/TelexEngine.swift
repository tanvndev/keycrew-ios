import Foundation

/// Pure-Swift Vietnamese Telex engine operating on NFC-normalized `Character` units.
///
/// Supported rules:
/// - Vowel / consonant transforms: `aa → â`, `aw → ă`, `ee → ê`, `oo → ô`, `ow → ơ`, `uw → ư`, `dd → đ`
/// - Compound horn: `uow → ươ` and `uwow → ươ` (plus `oaw → oă`)
/// - Tone marks: `s` (sắc), `f` (huyền), `r` (hỏi), `x` (ngã), `j` (nặng)
/// - Tone removal: `z` removes tone mark while preserving vowel mods (`â`, `ê`, `đ`, etc.);
///   when no tone is present, `z` inserts literal `z`.
/// - Free-order marks: modifiers and tones can be entered before or after valid codas (`c, ch, m, n, ng, nh, p, t`).
/// - Repeat-key escape: repeating the transforming key undoes the transform and inserts the literal key
///   (`aaa → aa`, `eee → ee`, `ooo → oo`, `aww → aw`, `oww → ow`, `uww → uw`, `ddd → dd`, `ass → as`).
/// - Modern tone placement (kiểu mới): `oà/oá/oè/uý` when open; respects `qu` and `gi` onsets and `ươ` nucleus.
/// - Standalone `w` stays literal `w` so common loanwords/URLs are less disrupted.
public struct TelexEngine: Sendable {

    public enum VowelMod: UInt8, Sendable {
        case none = 0
        case circumflex = 1 // â, ê, ô
        case breve = 2      // ă
        case horn = 3       // ơ, ư
    }

    public enum Tone: UInt8, Sendable, CaseIterable {
        case none = 0
        case sac = 1   // s
        case huyen = 2 // f
        case hoi = 3   // r
        case nga = 4   // x
        case nang = 5  // j

        public init?(telexKey: Character) {
            switch telexKey.lowercased() {
            case "s": self = .sac
            case "f": self = .huyen
            case "r": self = .hoi
            case "x": self = .nga
            case "j": self = .nang
            default: return nil
            }
        }

        public var telexKey: Character {
            switch self {
            case .none: return "z"
            case .sac: return "s"
            case .huyen: return "f"
            case .hoi: return "r"
            case .nga: return "x"
            case .nang: return "j"
            }
        }
    }

    public enum EscapeKind: Hashable, Sendable {
        case circumflexA
        case circumflexE
        case circumflexO
        case wModifier
        case strokeD
        case tone(Tone)
    }

    /// Ephemeral in-memory state for the single word currently being composed.
    public struct WordState: Equatable, Sendable {
        public var text: String
        public var escaped: Set<EscapeKind>
        public var lastWModifiedIndices: [Int]
        public var lastToneKey: Tone?

        public init(
            text: String = "",
            escaped: Set<EscapeKind> = [],
            lastWModifiedIndices: [Int] = [],
            lastToneKey: Tone? = nil
        ) {
            self.text = text.precomposedStringWithCanonicalMapping
            self.escaped = escaped
            self.lastWModifiedIndices = lastWModifiedIndices
            self.lastToneKey = lastToneKey
        }

        public var isEmpty: Bool { text.isEmpty }
    }

    private struct LetterInfo: Equatable {
        var base: Character // Lowercase ASCII a-z (or original non-VN char)
        var isUpper: Bool
        var mod: VowelMod
        var tone: Tone
        var isStrokedD: Bool
        var isVietnameseLetter: Bool

        var isVowel: Bool {
            isVietnameseLetter && !isStrokedD && Self.asciiVowels.contains(base)
        }

        static let asciiVowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]
    }

    private static let validCodas: Set<String> = ["", "c", "ch", "m", "n", "ng", "nh", "p", "t"]

    private static let vowelTable: [Character: [VowelMod: [Tone: Character]]] = {
        // Indexed by [base][mod][tone] -> lowercase precomposed NFC Character
        var table: [Character: [VowelMod: [Tone: Character]]] = [:]

        func register(_ base: Character, _ mod: VowelMod, _ chars: [Character]) {
            var toneMap: [Tone: Character] = [:]
            for (idx, tone) in Tone.allCases.enumerated() where idx < chars.count {
                toneMap[tone] = chars[idx]
            }
            table[base, default: [:]][mod] = toneMap
        }

        register("a", .none,       ["a", "á", "à", "ả", "ã", "ạ"])
        register("a", .breve,      ["ă", "ắ", "ằ", "ẳ", "ẵ", "ặ"])
        register("a", .circumflex, ["â", "ấ", "ầ", "ẩ", "ẫ", "ậ"])
        register("e", .none,       ["e", "é", "è", "ẻ", "ẽ", "ẹ"])
        register("e", .circumflex, ["ê", "ế", "ề", "ể", "ễ", "ệ"])
        register("i", .none,       ["i", "í", "ì", "ỉ", "ĩ", "ị"])
        register("o", .none,       ["o", "ó", "ò", "ỏ", "õ", "ọ"])
        register("o", .circumflex, ["ô", "ố", "ồ", "ổ", "ỗ", "ộ"])
        register("o", .horn,       ["ơ", "ớ", "ờ", "ở", "ỡ", "ợ"])
        register("u", .none,       ["u", "ú", "ù", "ủ", "ũ", "ụ"])
        register("u", .horn,       ["ư", "ứ", "ừ", "ử", "ữ", "ự"])
        register("y", .none,       ["y", "ý", "ỳ", "ỷ", "ỹ", "ỵ"])
        return table
    }()

    private static let reverseLookup: [Character: LetterInfo] = {
        var map: [Character: LetterInfo] = [:]
        for (base, modMap) in vowelTable {
            for (mod, toneMap) in modMap {
                for (tone, lowerChar) in toneMap {
                    let nfcLower = Character(String(lowerChar).precomposedStringWithCanonicalMapping)
                    map[nfcLower] = LetterInfo(
                        base: base,
                        isUpper: false,
                        mod: mod,
                        tone: tone,
                        isStrokedD: false,
                        isVietnameseLetter: true
                    )
                    if let upperScalar = String(nfcLower).uppercased().first {
                        let nfcUpper = Character(String(upperScalar).precomposedStringWithCanonicalMapping)
                        map[nfcUpper] = LetterInfo(
                            base: base,
                            isUpper: true,
                            mod: mod,
                            tone: tone,
                            isStrokedD: false,
                            isVietnameseLetter: true
                        )
                    }
                }
            }
        }
        map["đ"] = LetterInfo(base: "d", isUpper: false, mod: .none, tone: .none, isStrokedD: true, isVietnameseLetter: true)
        map["Đ"] = LetterInfo(base: "d", isUpper: true, mod: .none, tone: .none, isStrokedD: true, isVietnameseLetter: true)
        for ascii in "bcdfghjklmnpqrstvwxz" {
            map[ascii] = LetterInfo(base: ascii, isUpper: false, mod: .none, tone: .none, isStrokedD: false, isVietnameseLetter: true)
            if let upper = String(ascii).uppercased().first {
                map[upper] = LetterInfo(base: ascii, isUpper: true, mod: .none, tone: .none, isStrokedD: false, isVietnameseLetter: true)
            }
        }
        return map
    }()

    public init() {}

    /// Returns true if `character` is an ASCII letter that can participate in a Vietnamese Telex word.
    public static func isWordLetter(_ character: Character) -> Bool {
        let normalized = String(character).precomposedStringWithCanonicalMapping
        guard normalized.count == 1, let ch = normalized.first else { return false }
        return reverseLookup[ch] != nil
    }

    /// Transforms an entire raw ASCII Telex sequence into NFC Vietnamese text (useful for batch tests).
    public func convert(_ input: String) -> String {
        var result = ""
        var state = WordState()
        for ch in input {
            if Self.isWordLetter(ch) {
                state = apply(ch, to: state)
            } else {
                result.append(state.text)
                state = WordState()
                result.append(ch)
            }
        }
        result.append(state.text)
        return result.precomposedStringWithCanonicalMapping
    }

    /// Applies one newly typed letter to the current word state.
    /// Non-letter characters commit the word and should be handled by the session controller.
    public func apply(_ rawCharacter: Character, to previousState: WordState) -> WordState {
        let normalizedInput = String(rawCharacter).precomposedStringWithCanonicalMapping
        guard normalizedInput.count == 1, let ch = normalizedInput.first,
              let inputInfo = Self.reverseLookup[ch] else {
            return WordState(text: previousState.text + normalizedInput)
        }

        // If the input already carries diacritics (e.g., pasted or long-press accented char), append literally.
        if inputInfo.mod != .none || inputInfo.tone != .none || inputInfo.isStrokedD {
            var next = previousState
            next.text = (next.text + normalizedInput).precomposedStringWithCanonicalMapping
            next.lastWModifiedIndices = []
            next.lastToneKey = nil
            return next
        }

        var state = previousState
        var letters = Self.decompose(state.text)
        let key = inputInfo.base

        // 1. Handle `dd → đ` and `ddd → dd` at syllable start.
        if key == "d" && !letters.isEmpty {
            if let handled = applyDStroke(inputInfo: inputInfo, letters: &letters, state: &state) {
                return handled
            }
        }

        // 2. Handle circumflex keys `a`, `e`, `o` when a matching vowel already exists in a valid syllable.
        if (key == "a" || key == "e" || key == "o") && !letters.isEmpty {
            if let handled = applyCircumflex(key: key, inputInfo: inputInfo, letters: &letters, state: &state) {
                return handled
            }
        }

        // 3. Handle `w` modifier (`aw → ă`, `ow → ơ`, `uw → ư`, `uow/uwow → ươ`, `oaw → oă`, `uaw → ưa` except `qu`).
        if key == "w" && !letters.isEmpty {
            if let handled = applyWModifier(inputInfo: inputInfo, letters: &letters, state: &state) {
                return handled
            }
        }

        // 4. Handle tone removal `z`.
        if key == "z" && !letters.isEmpty {
            if let handled = applyRemoveTone(inputInfo: inputInfo, letters: &letters, state: &state) {
                return handled
            }
        }

        // 5. Handle tone keys `s, f, r, x, j` when syllable contains a vowel nucleus.
        if let tone = Tone(telexKey: key), !letters.isEmpty {
            if let handled = applyTone(tone, inputInfo: inputInfo, letters: &letters, state: &state) {
                return handled
            }
        }

        // 6. Default: append the character literally and re-evaluate tone placement if a tone is already active.
        letters.append(inputInfo)
        state.lastWModifiedIndices = []
        state.lastToneKey = nil
        repositionActiveTone(in: &letters)
        state.text = Self.compose(letters)
        return state
    }

    /// Removes the last visible grapheme cluster from `state` and keeps escape metadata consistent.
    public func deleteLastCharacter(from previousState: WordState) -> WordState {
        guard !previousState.text.isEmpty else { return WordState() }
        let nfc = previousState.text.precomposedStringWithCanonicalMapping
        let dropped = String(nfc.dropLast())
        if dropped.isEmpty {
            return WordState()
        }
        return WordState(text: dropped)
    }

    // MARK: - Rule Handlers

    private func applyDStroke(
        inputInfo: LetterInfo,
        letters: inout [LetterInfo],
        state: inout WordState
    ) -> WordState? {
        guard letters.count == 1, letters[0].base == "d", !state.escaped.contains(.strokeD) else {
            return nil
        }

        if !letters[0].isStrokedD {
            letters[0].isStrokedD = true
            state.lastWModifiedIndices = []
            state.lastToneKey = nil
            state.text = Self.compose(letters)
            return state
        } else {
            // `ddd → dd`
            letters[0].isStrokedD = false
            letters.append(inputInfo)
            state.escaped.insert(.strokeD)
            state.lastWModifiedIndices = []
            state.lastToneKey = nil
            state.text = Self.compose(letters)
            return state
        }
    }

    private func applyCircumflex(
        key: Character,
        inputInfo: LetterInfo,
        letters: inout [LetterInfo],
        state: inout WordState
    ) -> WordState? {
        let escapeKind: EscapeKind
        switch key {
        case "a": escapeKind = .circumflexA
        case "e": escapeKind = .circumflexE
        case "o": escapeKind = .circumflexO
        default: return nil
        }

        guard !state.escaped.contains(escapeKind),
              let analysis = analyzeSyllable(letters),
              Self.validCodas.contains(analysis.coda) else {
            return nil
        }

        // Prefer the last matching vowel in the nucleus.
        guard let targetIdx = analysis.nucleusIndices.last(where: { letters[$0].base == key }) else {
            return nil
        }

        if letters[targetIdx].mod == .circumflex {
            // Repeat circumflex key undoes transform and appends literal key (`aaa → aa`, `eee → ee`, `ooo → oo`).
            letters[targetIdx].mod = .none
            letters.append(inputInfo)
            state.escaped.insert(escapeKind)
            state.lastWModifiedIndices = []
            state.lastToneKey = nil
            repositionActiveTone(in: &letters)
            state.text = Self.compose(letters)
            return state
        }

        // Do not overwrite an existing breve/horn (`ă` + `a` or `ơ` + `o`).
        guard letters[targetIdx].mod == .none else { return nil }

        letters[targetIdx].mod = .circumflex
        state.lastWModifiedIndices = []
        state.lastToneKey = nil
        repositionActiveTone(in: &letters)
        state.text = Self.compose(letters)
        return state
    }

    private func applyWModifier(
        inputInfo: LetterInfo,
        letters: inout [LetterInfo],
        state: inout WordState
    ) -> WordState? {
        guard !state.escaped.contains(.wModifier),
              let analysis = analyzeSyllable(letters),
              Self.validCodas.contains(analysis.coda) else {
            return nil
        }

        // Undo the immediately preceding `w` transform when user presses `w` again (`aww → aw`, `oww → ow`, `uww → uw`, `uoww → uow`).
        if !state.lastWModifiedIndices.isEmpty {
            for idx in state.lastWModifiedIndices where idx < letters.count {
                letters[idx].mod = .none
            }
            letters.append(inputInfo)
            state.escaped.insert(.wModifier)
            state.lastWModifiedIndices = []
            state.lastToneKey = nil
            repositionActiveTone(in: &letters)
            state.text = Self.compose(letters)
            return state
        }

        let nucleus = analysis.nucleusIndices
        let bases = nucleus.map { letters[$0].base }

        // Check `uo` / `ưo` / `uơ` pair -> `ươ` (supports `nguwowif`, `nguowif`, `dduwowngf`, `nuowcs`).
        if nucleus.count >= 2 {
            for pos in 0..<(nucleus.count - 1) {
                let uIdx = nucleus[pos]
                let oIdx = nucleus[pos + 1]
                if letters[uIdx].base == "u" && letters[oIdx].base == "o" {
                    let uMod = letters[uIdx].mod
                    let oMod = letters[oIdx].mod
                    var modified: [Int] = []
                    if uMod == .none && oMod == .none {
                        letters[uIdx].mod = .horn
                        letters[oIdx].mod = .horn
                        modified = [uIdx, oIdx]
                    } else if uMod == .horn && oMod == .none {
                        letters[oIdx].mod = .horn
                        modified = [oIdx]
                    } else if uMod == .none && oMod == .horn {
                        letters[uIdx].mod = .horn
                        modified = [uIdx]
                    }
                    if !modified.isEmpty {
                        state.lastWModifiedIndices = modified
                        state.lastToneKey = nil
                        repositionActiveTone(in: &letters)
                        state.text = Self.compose(letters)
                        return state
                    }
                }
            }
        }

        // Check `oa` -> `oă` (`hoặc`, `xoắn`, `ngoặt`).
        if nucleus.count >= 2 {
            for pos in 0..<(nucleus.count - 1) {
                let oIdx = nucleus[pos]
                let aIdx = nucleus[pos + 1]
                if letters[oIdx].base == "o" && letters[oIdx].mod == .none
                    && letters[aIdx].base == "a" && letters[aIdx].mod == .none {
                    letters[aIdx].mod = .breve
                    state.lastWModifiedIndices = [aIdx]
                    state.lastToneKey = nil
                    repositionActiveTone(in: &letters)
                    state.text = Self.compose(letters)
                    return state
                }
            }
        }

        // Check `ua` -> `ưa` when not preceded by `qu` (`mưa`, `chưa`, `lửa`); for `qu`, `quaw → quă` (`quăng`).
        if bases.count >= 2 && bases[0] == "u" && bases[1] == "a" {
            let uIdx = nucleus[0]
            if letters[uIdx].mod == .none {
                letters[uIdx].mod = .horn
                state.lastWModifiedIndices = [uIdx]
                state.lastToneKey = nil
                repositionActiveTone(in: &letters)
                state.text = Self.compose(letters)
                return state
            }
        }

        // Fallback: modify the last eligible plain vowel (`a → ă`, `o → ơ`, `u → ư`).
        if let targetIdx = nucleus.last(where: { idx in
            let info = letters[idx]
            return info.mod == .none && (info.base == "a" || info.base == "o" || info.base == "u")
        }) {
            letters[targetIdx].mod = (letters[targetIdx].base == "a") ? .breve : .horn
            state.lastWModifiedIndices = [targetIdx]
            state.lastToneKey = nil
            repositionActiveTone(in: &letters)
            state.text = Self.compose(letters)
            return state
        }

        return nil
    }

    private func applyRemoveTone(
        inputInfo: LetterInfo,
        letters: inout [LetterInfo],
        state: inout WordState
    ) -> WordState? {
        guard let analysis = analyzeSyllable(letters),
              analysis.nucleusIndices.contains(where: { letters[$0].tone != .none }) else {
            return nil
        }

        for idx in analysis.nucleusIndices {
            letters[idx].tone = .none
        }
        state.lastWModifiedIndices = []
        state.lastToneKey = nil
        state.text = Self.compose(letters)
        return state
    }

    private func applyTone(
        _ tone: Tone,
        inputInfo: LetterInfo,
        letters: inout [LetterInfo],
        state: inout WordState
    ) -> WordState? {
        guard let analysis = analyzeSyllable(letters),
              !analysis.nucleusIndices.isEmpty,
              Self.validCodas.contains(analysis.coda) else {
            return nil
        }

        let currentTone = analysis.nucleusIndices.compactMap { idx -> Tone? in
            let t = letters[idx].tone
            return t == .none ? nil : t
        }.first ?? .none

        // Repeating the same tone key undoes the tone and inserts the literal letter (`ass → as`).
        if currentTone == tone && !state.escaped.contains(.tone(tone)) {
            for idx in analysis.nucleusIndices {
                letters[idx].tone = .none
            }
            letters.append(inputInfo)
            state.escaped.insert(.tone(tone))
            state.lastWModifiedIndices = []
            state.lastToneKey = nil
            state.text = Self.compose(letters)
            return state
        }

        if state.escaped.contains(.tone(tone)) && currentTone == .none {
            return nil
        }

        guard let targetIdx = toneTargetIndex(in: letters, analysis: analysis) else {
            return nil
        }

        for idx in analysis.nucleusIndices {
            letters[idx].tone = .none
        }
        letters[targetIdx].tone = tone
        state.lastWModifiedIndices = []
        state.lastToneKey = tone
        state.text = Self.compose(letters)
        return state
    }

    // MARK: - Syllable Analysis & Tone Placement

    private struct SyllableAnalysis {
        let onsetEnd: Int
        let nucleusIndices: [Int]
        let coda: String
    }

    private func analyzeSyllable(_ letters: [LetterInfo]) -> SyllableAnalysis? {
        guard !letters.isEmpty else { return nil }

        // Ensure all characters are Vietnamese-compatible letters (no punctuation/digits inside nucleus calc).
        guard letters.allSatisfy({ $0.isVietnameseLetter }) else {
            return nil
        }

        var onsetEnd = 0
        // Handle `qu` onset (keep `u` out of vowel nucleus when followed by another vowel or at end of `qu`).
        if letters.count >= 2 && letters[0].base == "q" && !letters[0].isStrokedD && letters[1].base == "u" && letters[1].mod == .none {
            onsetEnd = 2
        } else if letters.count >= 3
                    && letters[0].base == "g" && !letters[0].isStrokedD
                    && letters[1].base == "i" && letters[1].mod == .none
                    && letters[2].isVowel {
            // `gi` is only a digraph onset when followed by another vowel (`giá`, `giải`, `giường`).
            // For `gì` or `gìn`, `i` remains the vowel nucleus.
            onsetEnd = 2
        } else {
            while onsetEnd < letters.count && !letters[onsetEnd].isVowel {
                onsetEnd += 1
            }
        }

        // If `qu` has no vowel after it yet, treat syllable as having no nucleus for Telex transforms.
        if onsetEnd >= letters.count {
            return nil
        }

        var nucleusIndices: [Int] = []
        var cursor = onsetEnd
        while cursor < letters.count && letters[cursor].isVowel {
            nucleusIndices.append(cursor)
            cursor += 1
        }

        guard !nucleusIndices.isEmpty else { return nil }

        let codaChars = letters[cursor...].map { String($0.base) }.joined()
        return SyllableAnalysis(onsetEnd: onsetEnd, nucleusIndices: nucleusIndices, coda: codaChars)
    }

    private func repositionActiveTone(in letters: inout [LetterInfo]) {
        guard let analysis = analyzeSyllable(letters), !analysis.nucleusIndices.isEmpty else { return }
        guard let existingTone = analysis.nucleusIndices.compactMap({ idx -> Tone? in
            letters[idx].tone == .none ? nil : letters[idx].tone
        }).first else {
            return
        }
        guard let targetIdx = toneTargetIndex(in: letters, analysis: analysis) else { return }
        for idx in analysis.nucleusIndices {
            letters[idx].tone = .none
        }
        letters[targetIdx].tone = existingTone
    }

    /// Computes canonical modern Vietnamese tone placement (kiểu mới).
    private func toneTargetIndex(in letters: [LetterInfo], analysis: SyllableAnalysis) -> Int? {
        let v = analysis.nucleusIndices
        guard !v.isEmpty else { return nil }

        // 1. Special rule for `ươ` cluster (`đường`, `người`, `hươu`, `nước`): always place tone on `ơ`.
        if v.count >= 2 {
            for pos in 0..<(v.count - 1) {
                let first = letters[v[pos]]
                let second = letters[v[pos + 1]]
                if first.base == "u" && first.mod == .horn && second.base == "o" && second.mod == .horn {
                    return v[pos + 1]
                }
            }
        }

        // 2. Any modified vowel (`ă, â, ê, ô, ơ, ư`) takes the tone (last one if multiple).
        let modified = v.filter { letters[$0].mod != .none }
        if let lastModified = modified.last {
            return lastModified
        }

        // 3. Plain vowel clusters.
        if v.count == 1 {
            return v[0]
        }

        let hasFinalConsonant = !analysis.coda.isEmpty
        if v.count == 2 {
            if hasFinalConsonant {
                return v[1]
            }
            let b0 = letters[v[0]].base
            let b1 = letters[v[1]].base
            // Modern placement for open `oa`, `oe`, `uy`: tone on second vowel (`hoà`, `hoá`, `hoè`, `thuý`).
            if (b0 == "o" && b1 == "a") || (b0 == "o" && b1 == "e") || (b0 == "u" && b1 == "y") {
                return v[1]
            }
            return v[0]
        }

        // 3+ plain vowels (`oai`, `oay`, `uay`, `uyu`, etc.): middle vowel (`v[1]`).
        return v[1]
    }

    // MARK: - Decomposition / Composition

    private static func decompose(_ text: String) -> [LetterInfo] {
        let nfc = text.precomposedStringWithCanonicalMapping
        return nfc.map { ch in
            if let info = reverseLookup[ch] {
                return info
            }
            return LetterInfo(
                base: ch,
                isUpper: false,
                mod: .none,
                tone: .none,
                isStrokedD: false,
                isVietnameseLetter: false
            )
        }
    }

    private static func compose(_ letters: [LetterInfo]) -> String {
        var output = ""
        output.reserveCapacity(letters.count)
        for info in letters {
            if !info.isVietnameseLetter {
                output.append(info.base)
                continue
            }
            if info.isStrokedD {
                output.append(info.isUpper ? "Đ" : "đ")
                continue
            }
            if let modMap = vowelTable[info.base],
               let toneMap = modMap[info.mod],
               let lowerChar = toneMap[info.tone] {
                if info.isUpper {
                    output.append(contentsOf: String(lowerChar).uppercased())
                } else {
                    output.append(lowerChar)
                }
            } else {
                if info.isUpper {
                    output.append(contentsOf: String(info.base).uppercased())
                } else {
                    output.append(info.base)
                }
            }
        }
        return output.precomposedStringWithCanonicalMapping
    }
}
