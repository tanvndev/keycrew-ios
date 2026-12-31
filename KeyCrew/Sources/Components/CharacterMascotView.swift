import SwiftUI
import UIKit
import KeyCrewCore

/// Reusable Core Animation mascot stage inside the main app so users can test
/// Mực and Tí Dẻo reactions before switching to the real keyboard extension.
struct MascotStageView: UIViewRepresentable {
    let characterID: String
    let animationsEnabled: Bool
    let reactionTrigger: ReactionPulse?

    struct ReactionPulse: Equatable {
        let id: UUID
        let kind: MascotReactionKind
        let normalizedX: Double
        let normalizedY: Double
    }

    func makeUIView(context: Context) -> StageHostView {
        StageHostView(characterID: characterID)
    }

    func updateUIView(_ uiView: StageHostView, context: Context) {
        uiView.configure(characterID: characterID, animationsEnabled: animationsEnabled)
        if let pulse = reactionTrigger, pulse.id != context.coordinator.lastPulseID {
            context.coordinator.lastPulseID = pulse.id
            uiView.trigger(pulse: pulse)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var lastPulseID: UUID?
    }

    final class StageHostView: UIView {
        private var mascotLayer: any MascotLayerProtocol
        private let stripDivider = UIView()
        private let hintBar = UIView()
        private var animationsEnabled = true

        init(characterID: String) {
            self.mascotLayer = MascotRegistry.makeMascot(for: characterID)
            super.init(frame: .zero)
            clipsToBounds = true
            layer.cornerRadius = 16
            addSubview(hintBar)
            addSubview(stripDivider)
            layer.addSublayer(mascotLayer.rootLayer)
            applyPalette()
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        func configure(characterID: String, animationsEnabled: Bool) {
            self.animationsEnabled = animationsEnabled
            if mascotLayer.profileID != characterID {
                mascotLayer.stopAllAnimations()
                mascotLayer.rootLayer.removeFromSuperlayer()
                mascotLayer = MascotRegistry.makeMascot(for: characterID)
                layer.addSublayer(mascotLayer.rootLayer)
                mascotLayer.layoutMascot(in: bounds, stripHeight: stripHeight)
                applyPalette()
            }
            if bounds.width > 0 {
                mascotLayer.setIdleRunning(animationsEnabled, reduceMotion: UIAccessibility.isReduceMotionEnabled)
            }
        }

        func trigger(pulse: ReactionPulse) {
            guard animationsEnabled, bounds.width > 0, bounds.height > 0 else { return }
            let target = CGPoint(
                x: bounds.width * CGFloat(pulse.normalizedX),
                y: stripHeight + (bounds.height - stripHeight) * CGFloat(pulse.normalizedY)
            )
            let event = MascotReactionEvent(
                kind: pulse.kind,
                normalizedX: pulse.normalizedX,
                normalizedY: pulse.normalizedY
            )
            mascotLayer.react(
                to: event,
                targetPoint: target,
                overlayBounds: bounds,
                reduceMotion: UIAccessibility.isReduceMotionEnabled
            )
        }

        private var stripHeight: CGFloat {
            max(48, bounds.height * 0.48)
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            let sH = stripHeight
            hintBar.frame = CGRect(x: 0, y: sH, width: bounds.width, height: max(0, bounds.height - sH))
            stripDivider.frame = CGRect(x: 0, y: sH - 0.5, width: bounds.width, height: 0.5)
            mascotLayer.layoutMascot(in: bounds, stripHeight: sH)
            mascotLayer.setIdleRunning(animationsEnabled, reduceMotion: UIAccessibility.isReduceMotionEnabled)
        }

        override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
            super.traitCollectionDidChange(previousTraitCollection)
            if previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle {
                applyPalette()
            }
        }

        private func applyPalette() {
            let isDark = traitCollection.userInterfaceStyle == .dark
            let palette = KeyboardThemeID.system.palette(isDark: isDark)
            backgroundColor = UIColor(token: palette.stripBackground)
            hintBar.backgroundColor = UIColor(token: palette.background)
            stripDivider.backgroundColor = UIColor(token: palette.border)
            mascotLayer.updateAppearance(isDark: isDark)
        }

        deinit {
            mascotLayer.stopAllAnimations()
        }
    }
}
