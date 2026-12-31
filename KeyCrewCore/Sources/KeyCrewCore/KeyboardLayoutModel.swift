import Foundation

public enum KeyboardPage: String, Codable, CaseIterable, Sendable {
    case letters
    case numbers
    case symbols
}

public enum ShiftMode: Equatable, Sendable {
    case lower
    case shifted
    case capsLock

    public var isUppercased: Bool {
        self != .lower
    }
}

public enum KeyKind: Equatable, Sendable {
    case character(String)
    case shift
    case backspace
    case switchPage(KeyboardPage, label: String)
    case globe
    case space
    case returnKey
}

public struct KeyDescriptor: Equatable, Sendable, Identifiable {
    public let id: String
    public let kind: KeyKind
    public let label: String
    public let accessibilityLabel: String
    /// Relative width weight within the row (1.0 == standard letter key).
    public let widthWeight: Double
    /// True if key represents a primary non-character utility key.
    public let isFunctionKey: Bool

    public init(
        id: String,
        kind: KeyKind,
        label: String,
        accessibilityLabel: String,
        widthWeight: Double = 1.0,
        isFunctionKey: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.label = label
        self.accessibilityLabel = accessibilityLabel
        self.widthWeight = widthWeight
        self.isFunctionKey = isFunctionKey
    }
}

/// Pure geometry rectangle (independent of CoreGraphics / UIKit).
public struct KeyRect: Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var midX: Double { x + width * 0.5 }
    public var midY: Double { y + height * 0.5 }
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }

    public func contains(x px: Double, y py: Double) -> Bool {
        px >= x && px <= maxX && py >= y && py <= maxY
    }
}

public struct PlacedKey: Equatable, Sendable {
    public let descriptor: KeyDescriptor
    public let frame: KeyRect
    /// Expanded hit target to avoid missed taps between adjacent keys.
    public let hitFrame: KeyRect

    public init(descriptor: KeyDescriptor, frame: KeyRect, hitFrame: KeyRect) {
        self.descriptor = descriptor
        self.frame = frame
        self.hitFrame = hitFrame
    }
}

public struct KeyboardLayoutMetrics: Equatable, Sendable {
    public let horizontalInset: Double
    public let topPadding: Double
    public let bottomPadding: Double
    public let keyHorizontalGap: Double
    public let rowVerticalGap: Double
    public let rowHeight: Double
    public let totalKeyAreaHeight: Double

    public init(containerWidth: Double, isCompactHeight: Bool) {
        let clampedWidth = max(280, containerWidth)
        self.horizontalInset = isCompactHeight ? 6 : 4
        self.topPadding = isCompactHeight ? 4 : 6
        self.bottomPadding = isCompactHeight ? 4 : 6
        self.keyHorizontalGap = clampedWidth < 360 ? 4.5 : (isCompactHeight ? 5.0 : 5.5)
        self.rowVerticalGap = isCompactHeight ? 6.0 : 10.0
        self.rowHeight = isCompactHeight ? 32.0 : (clampedWidth >= 414 ? 45.0 : 42.0)
        self.totalKeyAreaHeight = topPadding + (rowHeight * 4) + (rowVerticalGap * 3) + bottomPadding
    }
}

/// Generates familiar iPhone-proportioned QWERTY / numbers / symbols layouts
/// dynamically from any container width and orientation.
public struct KeyboardLayoutModel: Sendable {
    public init() {}

    public func rows(
        page: KeyboardPage,
        shiftMode: ShiftMode,
        needsInputModeSwitchKey: Bool,
        returnKeyKind: KeyboardReturnKeyKind,
        contentType: KeyboardContentType = .default
    ) -> [[KeyDescriptor]] {
        switch page {
        case .letters:
            return letterRows(
                shiftMode: shiftMode,
                needsInputModeSwitchKey: needsInputModeSwitchKey,
                returnKeyKind: returnKeyKind,
                contentType: contentType
            )
        case .numbers:
            return numberRows(
                needsInputModeSwitchKey: needsInputModeSwitchKey,
                returnKeyKind: returnKeyKind
            )
        case .symbols:
            return symbolRows(
                needsInputModeSwitchKey: needsInputModeSwitchKey,
                returnKeyKind: returnKeyKind
            )
        }
    }

    public func computePlacedKeys(
        containerWidth: Double,
        isCompactHeight: Bool,
        page: KeyboardPage,
        shiftMode: ShiftMode,
        needsInputModeSwitchKey: Bool,
        returnKeyKind: KeyboardReturnKeyKind,
        contentType: KeyboardContentType = .default
    ) -> (metrics: KeyboardLayoutMetrics, keys: [PlacedKey]) {
        let metrics = KeyboardLayoutMetrics(containerWidth: containerWidth, isCompactHeight: isCompactHeight)
        let rowDefs = rows(
            page: page,
            shiftMode: shiftMode,
            needsInputModeSwitchKey: needsInputModeSwitchKey,
            returnKeyKind: returnKeyKind,
            contentType: contentType
        )
        let usableWidth = max(240, containerWidth - metrics.horizontalInset * 2)
        let standardKeyWidth = (usableWidth - metrics.keyHorizontalGap * 9.0) / 10.0

        var placed: [PlacedKey] = []
        for (rowIndex, row) in rowDefs.enumerated() {
            let y = metrics.topPadding + Double(rowIndex) * (metrics.rowHeight + metrics.rowVerticalGap)
            let gap = metrics.keyHorizontalGap

            // Row 2 of letters is centered and indented by half a key relative to Row 1.
            let isIndentedLetterRow = (page == .letters && rowIndex == 1)
            if isIndentedLetterRow {
                let rowWidth = standardKeyWidth * Double(row.count) + gap * Double(row.count - 1)
                let startX = metrics.horizontalInset + (usableWidth - rowWidth) * 0.5
                appendRow(
                    row,
                    rowIndex: rowIndex,
                    y: y,
                    height: metrics.rowHeight,
                    startX: startX,
                    widths: row.map { _ in standardKeyWidth },
                    gap: gap,
                    verticalGap: metrics.rowVerticalGap,
                    containerWidth: containerWidth,
                    into: &placed
                )
                continue
            }

            // Row 3 of letters: Shift + 7 centered letters + Backspace (mirrors familiar iPhone finger reach).
            if page == .letters && rowIndex == 2 {
                let middleCount = 7
                let middleWidth = standardKeyWidth * Double(middleCount) + gap * Double(middleCount - 1)
                let sideSpace = (usableWidth - middleWidth) * 0.5 - gap * 1.4
                let sideWidth = max(standardKeyWidth * 1.25, sideSpace)
                let letterStartX = metrics.horizontalInset + (usableWidth - middleWidth) * 0.5

                let shiftFrame = KeyRect(x: metrics.horizontalInset, y: y, width: sideWidth, height: metrics.rowHeight)
                let shiftHit = KeyRect(
                    x: 0,
                    y: y - metrics.rowVerticalGap * 0.5,
                    width: letterStartX - gap * 0.5,
                    height: metrics.rowHeight + metrics.rowVerticalGap
                )
                placed.append(PlacedKey(descriptor: row[0], frame: shiftFrame, hitFrame: shiftHit))

                let middleKeys = Array(row[1...7])
                appendRow(
                    middleKeys,
                    rowIndex: rowIndex,
                    y: y,
                    height: metrics.rowHeight,
                    startX: letterStartX,
                    widths: middleKeys.map { _ in standardKeyWidth },
                    gap: gap,
                    verticalGap: metrics.rowVerticalGap,
                    containerWidth: containerWidth,
                    into: &placed,
                    expandOuterEdges: false
                )

                let backX = metrics.horizontalInset + usableWidth - sideWidth
                let lastLetterMaxX = letterStartX + middleWidth
                let backFrame = KeyRect(x: backX, y: y, width: sideWidth, height: metrics.rowHeight)
                let backHit = KeyRect(
                    x: lastLetterMaxX + gap * 0.5,
                    y: y - metrics.rowVerticalGap * 0.5,
                    width: containerWidth - (lastLetterMaxX + gap * 0.5),
                    height: metrics.rowHeight + metrics.rowVerticalGap
                )
                placed.append(PlacedKey(descriptor: row[8], frame: backFrame, hitFrame: backHit))
                continue
            }

            // Proportional width allocation for all other rows.
            let totalWeight = row.reduce(0.0) { $0 + $1.widthWeight }
            let totalGaps = gap * Double(max(0, row.count - 1))
            let availForKeys = max(1, usableWidth - totalGaps)
            let widths = row.map { availForKeys * ($0.widthWeight / totalWeight) }
            appendRow(
                row,
                rowIndex: rowIndex,
                y: y,
                height: metrics.rowHeight,
                startX: metrics.horizontalInset,
                widths: widths,
                gap: gap,
                verticalGap: metrics.rowVerticalGap,
                containerWidth: containerWidth,
                into: &placed
            )
        }

        return (metrics, placed)
    }

    public func hitTest(x: Double, y: Double, in keys: [PlacedKey]) -> PlacedKey? {
        if let direct = keys.first(where: { $0.frame.contains(x: x, y: y) }) {
            return direct
        }
        return keys.first(where: { $0.hitFrame.contains(x: x, y: y) })
    }

    // MARK: - Private Row Definitions

    private func letterRows(
        shiftMode: ShiftMode,
        needsInputModeSwitchKey: Bool,
        returnKeyKind: KeyboardReturnKeyKind,
        contentType: KeyboardContentType
    ) -> [[KeyDescriptor]] {
        let makeChar: (String) -> KeyDescriptor = { lower in
            let display = shiftMode.isUppercased ? lower.uppercased() : lower
            return KeyDescriptor(
                id: "letter_\(lower)",
                kind: .character(display),
                label: display,
                accessibilityLabel: shiftMode.isUppercased ? "Chữ hoa \(display)" : display
            )
        }

        let row1 = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"].map(makeChar)
        let row2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l"].map(makeChar)

        let shiftAccessibility: String
        switch shiftMode {
        case .lower: shiftAccessibility = "Viết hoa ký tự tiếp theo"
        case .shifted: shiftAccessibility = "Đang bật viết hoa một ký tự, chạm đúp để khóa chữ hoa"
        case .capsLock: shiftAccessibility = "Đang khóa chữ hoa, chạm để tắt"
        }

        var row3: [KeyDescriptor] = [
            KeyDescriptor(
                id: "shift",
                kind: .shift,
                label: "",
                accessibilityLabel: shiftAccessibility,
                widthWeight: 1.35,
                isFunctionKey: true
            )
        ]
        row3.append(contentsOf: ["z", "x", "c", "v", "b", "n", "m"].map(makeChar))
        row3.append(
            KeyDescriptor(
                id: "backspace",
                kind: .backspace,
                label: "",
                accessibilityLabel: "Xóa",
                widthWeight: 1.35,
                isFunctionKey: true
            )
        )

        let row4 = bottomRow(
            pageSwitchTarget: .numbers,
            pageSwitchLabel: "123",
            pageSwitchAccessibility: "Chuyển sang số và ký hiệu",
            needsInputModeSwitchKey: needsInputModeSwitchKey,
            returnKeyKind: returnKeyKind,
            contentType: contentType
        )
        return [row1, row2, row3, row4]
    }

    private func numberRows(
        needsInputModeSwitchKey: Bool,
        returnKeyKind: KeyboardReturnKeyKind
    ) -> [[KeyDescriptor]] {
        let makeSym: (String, String) -> KeyDescriptor = { sym, spoken in
            KeyDescriptor(id: "num_\(sym)", kind: .character(sym), label: sym, accessibilityLabel: spoken)
        }

        let row1: [KeyDescriptor] = [
            ("1", "1"), ("2", "2"), ("3", "3"), ("4", "4"), ("5", "5"),
            ("6", "6"), ("7", "7"), ("8", "8"), ("9", "9"), ("0", "0")
        ].map(makeSym)

        let row2: [KeyDescriptor] = [
            ("-", "Dấu gạch ngang"), ("/", "Dấu gạch chéo"), (":", "Dấu hai chấm"),
            (";", "Dấu chấm phẩy"), ("(", "Mở ngoặc đơn"), (")", "Đóng ngoặc đơn"),
            ("₫", "Đồng"), ("&", "Và"), ("@", "A còng"), ("\"", "Dấu ngoặc kép")
        ].map(makeSym)

        var row3: [KeyDescriptor] = [
            KeyDescriptor(
                id: "to_symbols",
                kind: .switchPage(.symbols, label: "#+="),
                label: "#+=",
                accessibilityLabel: "Thêm ký hiệu",
                widthWeight: 1.4,
                isFunctionKey: true
            )
        ]
        let punctuation: [(String, String)] = [
            (".", "Dấu chấm"), (",", "Dấu phẩy"), ("?", "Dấu hỏi"),
            ("!", "Dấu chấm than"), ("'", "Dấu nháy đơn")
        ]
        row3.append(contentsOf: punctuation.map { sym, spoken in
            KeyDescriptor(
                id: "num_\(sym)",
                kind: .character(sym),
                label: sym,
                accessibilityLabel: spoken,
                widthWeight: 1.35
            )
        })
        row3.append(
            KeyDescriptor(
                id: "backspace",
                kind: .backspace,
                label: "",
                accessibilityLabel: "Xóa",
                widthWeight: 1.4,
                isFunctionKey: true
            )
        )

        let row4 = bottomRow(
            pageSwitchTarget: .letters,
            pageSwitchLabel: "ABC",
            pageSwitchAccessibility: "Chuyển về bàn phím chữ",
            needsInputModeSwitchKey: needsInputModeSwitchKey,
            returnKeyKind: returnKeyKind,
            contentType: .default
        )
        return [row1, row2, row3, row4]
    }

    private func symbolRows(
        needsInputModeSwitchKey: Bool,
        returnKeyKind: KeyboardReturnKeyKind
    ) -> [[KeyDescriptor]] {
        let makeSym: (String, String) -> KeyDescriptor = { sym, spoken in
            KeyDescriptor(id: "sym_\(sym)", kind: .character(sym), label: sym, accessibilityLabel: spoken)
        }

        let row1: [KeyDescriptor] = [
            ("[", "Mở ngoặc vuông"), ("]", "Đóng ngoặc vuông"), ("{", "Mở ngoặc nhọn"),
            ("}", "Đóng ngoặc nhọn"), ("#", "Dấu thăng"), ("%", "Phần trăm"),
            ("^", "Dấu mũ"), ("*", "Dấu sao"), ("+", "Dấu cộng"), ("=", "Dấu bằng")
        ].map(makeSym)

        let row2: [KeyDescriptor] = [
            ("_", "Gạch dưới"), ("\\", "Gạch chéo ngược"), ("|", "Thanh dọc"),
            ("~", "Dấu ngã"), ("<", "Nhỏ hơn"), (">", "Lớn hơn"),
            ("$", "Đô la"), ("€", "Euro"), ("£", "Bảng Anh"), ("•", "Dấu chấm tròn")
        ].map(makeSym)

        var row3: [KeyDescriptor] = [
            KeyDescriptor(
                id: "to_numbers",
                kind: .switchPage(.numbers, label: "123"),
                label: "123",
                accessibilityLabel: "Chuyển sang số",
                widthWeight: 1.4,
                isFunctionKey: true
            )
        ]
        let punctuation: [(String, String)] = [
            (".", "Dấu chấm"), (",", "Dấu phẩy"), ("?", "Dấu hỏi"),
            ("!", "Dấu chấm than"), ("'", "Dấu nháy đơn")
        ]
        row3.append(contentsOf: punctuation.map { sym, spoken in
            KeyDescriptor(
                id: "sym_\(sym)",
                kind: .character(sym),
                label: sym,
                accessibilityLabel: spoken,
                widthWeight: 1.35
            )
        })
        row3.append(
            KeyDescriptor(
                id: "backspace",
                kind: .backspace,
                label: "",
                accessibilityLabel: "Xóa",
                widthWeight: 1.4,
                isFunctionKey: true
            )
        )

        let row4 = bottomRow(
            pageSwitchTarget: .letters,
            pageSwitchLabel: "ABC",
            pageSwitchAccessibility: "Chuyển về bàn phím chữ",
            needsInputModeSwitchKey: needsInputModeSwitchKey,
            returnKeyKind: returnKeyKind,
            contentType: .default
        )
        return [row1, row2, row3, row4]
    }

    private func bottomRow(
        pageSwitchTarget: KeyboardPage,
        pageSwitchLabel: String,
        pageSwitchAccessibility: String,
        needsInputModeSwitchKey: Bool,
        returnKeyKind: KeyboardReturnKeyKind,
        contentType: KeyboardContentType
    ) -> [KeyDescriptor] {
        var row: [KeyDescriptor] = [
            KeyDescriptor(
                id: "page_switch",
                kind: .switchPage(pageSwitchTarget, label: pageSwitchLabel),
                label: pageSwitchLabel,
                accessibilityLabel: pageSwitchAccessibility,
                widthWeight: 1.35,
                isFunctionKey: true
            )
        ]

        if needsInputModeSwitchKey {
            row.append(
                KeyDescriptor(
                    id: "globe",
                    kind: .globe,
                    label: "",
                    accessibilityLabel: "Chuyển bàn phím",
                    widthWeight: 1.2,
                    isFunctionKey: true
                )
            )
        }

        switch contentType {
        case .email:
            row.append(KeyDescriptor(id: "space", kind: .space, label: "Dấu cách", accessibilityLabel: "Dấu cách, giữ và kéo để di chuyển con trỏ", widthWeight: needsInputModeSwitchKey ? 3.2 : 4.1))
            row.append(KeyDescriptor(id: "email_at", kind: .character("@"), label: "@", accessibilityLabel: "A còng", widthWeight: 0.95))
            row.append(KeyDescriptor(id: "email_dot", kind: .character("."), label: ".", accessibilityLabel: "Dấu chấm", widthWeight: 0.95))
        case .url:
            row.append(KeyDescriptor(id: "space", kind: .space, label: "Dấu cách", accessibilityLabel: "Dấu cách, giữ và kéo để di chuyển con trỏ", widthWeight: needsInputModeSwitchKey ? 3.1 : 4.0))
            row.append(KeyDescriptor(id: "url_dot", kind: .character("."), label: ".", accessibilityLabel: "Dấu chấm", widthWeight: 0.95))
            row.append(KeyDescriptor(id: "url_slash", kind: .character("/"), label: "/", accessibilityLabel: "Dấu gạch chéo", widthWeight: 0.95))
        default:
            row.append(
                KeyDescriptor(
                    id: "space",
                    kind: .space,
                    label: "Dấu cách",
                    accessibilityLabel: "Dấu cách, giữ và kéo để di chuyển con trỏ",
                    widthWeight: needsInputModeSwitchKey ? 4.95 : 6.15
                )
            )
        }

        row.append(
            KeyDescriptor(
                id: "return",
                kind: .returnKey,
                label: returnKeyKind.compactTitle,
                accessibilityLabel: returnKeyKind.vietnameseLabel,
                widthWeight: 2.35,
                isFunctionKey: true
            )
        )
        return row
    }

    private func appendRow(
        _ row: [KeyDescriptor],
        rowIndex: Int,
        y: Double,
        height: Double,
        startX: Double,
        widths: [Double],
        gap: Double,
        verticalGap: Double,
        containerWidth: Double,
        into placed: inout [PlacedKey],
        expandOuterEdges: Bool = true
    ) {
        var cursorX = startX
        for (idx, desc) in row.enumerated() {
            let w = widths[idx]
            let frame = KeyRect(x: cursorX, y: y, width: w, height: height)
            let leftEdge: Double
            if idx == 0 && expandOuterEdges {
                leftEdge = 0
            } else {
                leftEdge = cursorX - gap * 0.5
            }
            let rightEdge: Double
            if idx == row.count - 1 && expandOuterEdges {
                rightEdge = containerWidth
            } else {
                rightEdge = cursorX + w + gap * 0.5
            }
            let hitY = (rowIndex == 0) ? y - 4 : y - verticalGap * 0.5
            let hitHeight = height + verticalGap + (rowIndex == 0 ? 4 : 0)
            let hitFrame = KeyRect(x: leftEdge, y: hitY, width: max(0, rightEdge - leftEdge), height: hitHeight)
            placed.append(PlacedKey(descriptor: desc, frame: frame, hitFrame: hitFrame))
            cursorX += w + gap
        }
    }
}
