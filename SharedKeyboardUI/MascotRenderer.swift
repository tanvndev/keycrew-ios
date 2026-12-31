import UIKit
import KeyCrewCore

extension UIColor {
    convenience init(token: KeyboardColorToken) {
        self.init(
            red: CGFloat(token.red),
            green: CGFloat(token.green),
            blue: CGFloat(token.blue),
            alpha: CGFloat(token.alpha)
        )
    }

    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

/// Extensible contract for interactive keyboard mascots rendered with Core Animation.
/// Mascots are purely visual and must never intercept touches or depend on Telex internals.
public protocol MascotLayerProtocol: AnyObject {
    var profileID: String { get }
    var rootLayer: CALayer { get }

    func layoutMascot(in overlayBounds: CGRect, stripHeight: CGFloat)
    func setIdleRunning(_ running: Bool, reduceMotion: Bool)
    func react(
        to event: MascotReactionEvent,
        targetPoint: CGPoint,
        overlayBounds: CGRect,
        reduceMotion: Bool
    )
    func updateHoldAction(
        active: Bool,
        targetPoint: CGPoint,
        overlayBounds: CGRect,
        reduceMotion: Bool
    )
    func stopAllAnimations()
    func updateAppearance(isDark: Bool)
}

public extension MascotLayerProtocol {
    func updateHoldAction(
        active: Bool,
        targetPoint: CGPoint,
        overlayBounds: CGRect,
        reduceMotion: Bool
    ) {
        _ = (active, targetPoint, overlayBounds, reduceMotion)
    }
}

/// Registry mapping character IDs to mascot layer factories.
/// Adding a new character only requires registering its factory here and adding metadata in `CharacterCatalog`.
public enum MascotRegistry {
    public typealias Factory = () -> any MascotLayerProtocol

    private static let factories: [String: Factory] = [
        CharacterCatalog.mucID: { MucCatMascotLayer() },
        CharacterCatalog.tiDeoID: { TiDeoMascotLayer() },
        CharacterCatalog.luffyID: { LuffyMascotLayer() }
    ]

    public static func makeMascot(for characterID: String) -> any MascotLayerProtocol {
        if let factory = factories[characterID] {
            return factory()
        }
        return MucCatMascotLayer()
    }
}
