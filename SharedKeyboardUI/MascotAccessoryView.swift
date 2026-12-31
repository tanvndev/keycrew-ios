import UIKit
import KeyCrewCore

/// Quiet mascot accessory strip attached to the system keyboard inside KeyCrew's comparison screen.
/// It intentionally does NOT attempt to detect or simulate which key was pressed on the iOS system keyboard.
public final class MascotAccessoryView: UIView {
    private let captionLabel = UILabel()
    private let overlayView = UIView()
    private var mascotLayer: any MascotLayerProtocol
    private let divider = UIView()

    public init(characterID: String = CharacterCatalog.mucID) {
        self.mascotLayer = MascotRegistry.makeMascot(for: characterID)
        super.init(frame: CGRect(x: 0, y: 0, width: 390, height: 52))
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setup() {
        clipsToBounds = true
        captionLabel.text = "Bàn phím hệ thống • không theo dõi phím"
        captionLabel.font = .systemFont(ofSize: 12, weight: .medium)
        captionLabel.numberOfLines = 1
        addSubview(captionLabel)

        divider.frame = CGRect(x: 0, y: 51.5, width: bounds.width, height: 0.5)
        addSubview(divider)

        overlayView.isUserInteractionEnabled = false
        overlayView.clipsToBounds = true
        overlayView.layer.addSublayer(mascotLayer.rootLayer)
        addSubview(overlayView)

        applyAppearance()
    }

    public func updateCharacter(id: String) {
        guard mascotLayer.profileID != id else { return }
        mascotLayer.stopAllAnimations()
        mascotLayer.rootLayer.removeFromSuperlayer()
        mascotLayer = MascotRegistry.makeMascot(for: id)
        overlayView.layer.addSublayer(mascotLayer.rootLayer)
        mascotLayer.layoutMascot(in: overlayView.bounds, stripHeight: bounds.height)
        mascotLayer.setIdleRunning(true, reduceMotion: UIAccessibility.isReduceMotionEnabled)
        applyAppearance()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        captionLabel.frame = CGRect(x: 14, y: 0, width: max(120, bounds.width - 120), height: bounds.height)
        divider.frame = CGRect(x: 0, y: bounds.height - 0.5, width: bounds.width, height: 0.5)
        overlayView.frame = bounds
        mascotLayer.layoutMascot(in: overlayView.bounds, stripHeight: bounds.height)
        if bounds.width > 0 && bounds.height > 0 {
            mascotLayer.setIdleRunning(true, reduceMotion: UIAccessibility.isReduceMotionEnabled)
        }
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle {
            applyAppearance()
        }
    }

    private func applyAppearance() {
        let isDark = traitCollection.userInterfaceStyle == .dark
        let palette = KeyboardThemeID.system.palette(isDark: isDark)
        backgroundColor = UIColor(token: palette.stripBackground)
        captionLabel.textColor = UIColor(token: palette.secondaryText)
        divider.backgroundColor = UIColor(token: palette.border)
        mascotLayer.updateAppearance(isDark: isDark)
    }

    deinit {
        mascotLayer.stopAllAnimations()
    }
}
