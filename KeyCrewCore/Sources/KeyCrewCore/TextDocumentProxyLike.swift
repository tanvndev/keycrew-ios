import Foundation

/// Abstraction over `UITextDocumentProxy` so typing and safety logic can be
/// tested thoroughly on Linux without UIKit.
public protocol TextDocumentProxyLike: AnyObject {
    var documentContextBeforeInput: String? { get }
    var documentContextAfterInput: String? { get }
    var selectedText: String? { get }
    var keyboardType: KeyboardContentType { get }
    var returnKeyKind: KeyboardReturnKeyKind { get }

    func insertText(_ text: String)
    func deleteBackward()
    func adjustTextPosition(byCharacterOffset offset: Int)
}

public extension TextDocumentProxyLike {
    var documentContextAfterInput: String? { nil }
    var selectedText: String? { nil }
    var keyboardType: KeyboardContentType { .default }
    var returnKeyKind: KeyboardReturnKeyKind { .default }
    func adjustTextPosition(byCharacterOffset offset: Int) {
        _ = offset
    }
}

public enum KeyboardContentType: String, Codable, Sendable, Equatable {
    case `default`
    case email
    case url
    case number
    case ascii

    /// Suggests disabling Telex automatically when typing emails or URLs.
    public var prefersEnglishInput: Bool {
        switch self {
        case .email, .url, .number, .ascii:
            return true
        case .default:
            return false
        }
    }
}

public enum KeyboardReturnKeyKind: String, Codable, Sendable, Equatable {
    case `default`
    case go
    case join
    case next
    case route
    case search
    case send
    case done
    case continueAction

    public var vietnameseLabel: String {
        switch self {
        case .default: return "Xuống dòng"
        case .go: return "Đi"
        case .join: return "Tham gia"
        case .next: return "Tiếp"
        case .route: return "Chỉ đường"
        case .search: return "Tìm"
        case .send: return "Gửi"
        case .done: return "Xong"
        case .continueAction: return "Tiếp tục"
        }
    }

    public var compactTitle: String {
        switch self {
        case .default: return "Nhập"
        case .go: return "Đi"
        case .join: return "Vào"
        case .next: return "Tiếp"
        case .route: return "Đi"
        case .search: return "Tìm"
        case .send: return "Gửi"
        case .done: return "Xong"
        case .continueAction: return "Tiếp"
        }
    }

    public var usesAccentBackground: Bool {
        switch self {
        case .default:
            return false
        case .go, .join, .next, .route, .search, .send, .done, .continueAction:
            return true
        }
    }
}
