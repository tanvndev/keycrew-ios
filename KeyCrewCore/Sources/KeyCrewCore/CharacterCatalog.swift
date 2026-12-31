import Foundation

/// Extensible reaction event emitted once per physical key touch (never duplicated by Telex replacements).
public enum MascotReactionKind: String, Equatable, Sendable {
    case tapKey
    case deleteKey
    case spaceKey
    case returnKey
    case utilityKey
}

public struct MascotReactionEvent: Equatable, Sendable {
    public let kind: MascotReactionKind
    /// Key center normalized inside keyboard container bounds (0...1).
    public let normalizedX: Double
    public let normalizedY: Double
    /// Physical key label for optional subtle styling cues (never stored or logged).
    public let keyWidthRatio: Double

    public init(
        kind: MascotReactionKind,
        normalizedX: Double,
        normalizedY: Double,
        keyWidthRatio: Double = 0.1
    ) {
        self.kind = kind
        self.normalizedX = min(max(normalizedX, 0.0), 1.0)
        self.normalizedY = min(max(normalizedY, 0.0), 1.0)
        self.keyWidthRatio = keyWidthRatio
    }

    public var isLeftSide: Bool {
        normalizedX < 0.5
    }
}

/// Pure descriptor of an original KeyCrew character. Adding a new character only
/// requires registering a `CharacterProfile` and a renderer—no Telex edits needed.
public struct CharacterProfile: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public let name: String
    public let shortTagline: String
    public let description: String
    public let signatureColorHex: String
    public let idleStyle: String
    public let reactionStyle: String

    public init(
        id: String,
        name: String,
        shortTagline: String,
        description: String,
        signatureColorHex: String,
        idleStyle: String,
        reactionStyle: String
    ) {
        self.id = id
        self.name = name
        self.shortTagline = shortTagline
        self.description = description
        self.signatureColorHex = signatureColorHex
        self.idleStyle = idleStyle
        self.reactionStyle = reactionStyle
    }
}

public enum CharacterCatalog {
    public static let mucID = "muc-cat"
    public static let tiDeoID = "ti-deo"
    public static let luffyID = "luffy"

    public static let muc = CharacterProfile(
        id: mucID,
        name: "Mực",
        shortTagline: "Mèo đen khăn xanh ngọc",
        description: "Đặt hai chân lên mép bàn phím, chớp mắt, vẫy đuôi và vươn chân trái hoặc phải theo phím bạn chạm.",
        signatureColorHex: "#0F9D9B",
        idleStyle: "Chớp mắt dịu nhẹ, đuôi đung đưa và hai chân gác mép phím",
        reactionStyle: "Vươn chân trái/phải gõ nhịp, nhún nhẹ khi nhấn Space hoặc Xóa"
    )

    public static let tiDeo = CharacterProfile(
        id: tiDeoID,
        name: "Tí Dẻo",
        shortTagline: "Nhà thám hiểm tay co giãn",
        description: "Đội băng đô kem và đeo ba lô nhỏ, vươn cánh tay co giãn từ vai tới đúng tâm phím vừa bấm rồi thu về tức thì.",
        signatureColorHex: "#F58229",
        idleStyle: "Nhịp thở đàn hồi nhẹ nhàng cùng mái tóc nhọn vui mắt",
        reactionStyle: "Phóng cánh tay co giãn đến tâm phím và bật về không làm trễ phím sau"
    )

    public static let luffy = CharacterProfile(
        id: luffyID,
        name: "Luffy",
        shortTagline: "Mũ rơm tay cao su",
        description: "Đội mũ rơm dải đỏ, khoác áo ghi-lê đỏ và tung nắm đấm co giãn tới đúng tâm phím vừa bấm rồi bật về tức thì.",
        signatureColorHex: "#D63333",
        idleStyle: "Nhún nhẹ đầy năng lượng trên mép trên bàn phím",
        reactionStyle: "Phóng cánh tay cao su kèm nắm đấm hướng thẳng về tâm phím rồi thu về ngay"
    )

    public static let all: [CharacterProfile] = [muc, tiDeo, luffy]

    public static func profile(for id: String) -> CharacterProfile {
        all.first(where: { $0.id == id }) ?? muc
    }
}
