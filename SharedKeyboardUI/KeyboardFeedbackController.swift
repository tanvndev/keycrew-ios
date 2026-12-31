import UIKit

/// Pre-warmed tactile & audio feedback controller matching the native iOS keyboard feel.
///
/// Note on iOS Sandbox: Inside a Custom Keyboard Extension, iOS only delivers
/// `UIImpactFeedbackGenerator` / `UIDevice.current.playInputClick()` events to hardware
/// when Full Access (`hasOpenAccess`) is available; inside the main app preview it works always.
public final class KeyboardFeedbackController {
    private let characterImpact = UIImpactFeedbackGenerator(style: .light)
    private let functionImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let selectionGenerator = UISelectionFeedbackGenerator()

    public var isHapticHardwareAllowed: Bool = true

    public init() {}

    public func prepare() {
        guard isHapticHardwareAllowed else { return }
        characterImpact.prepare()
        functionImpact.prepare()
        selectionGenerator.prepare()
    }

    public func keyDown(isFunctionKey: Bool, hapticsEnabled: Bool) {
        UIDevice.current.playInputClick()
        guard hapticsEnabled, isHapticHardwareAllowed else { return }
        if isFunctionKey {
            functionImpact.impactOccurred(intensity: 0.58)
            functionImpact.prepare()
        } else {
            characterImpact.impactOccurred(intensity: 0.72)
            characterImpact.prepare()
        }
    }

    public func repeatDeleteTick(hapticsEnabled: Bool) {
        UIDevice.current.playInputClick()
        guard hapticsEnabled, isHapticHardwareAllowed else { return }
        functionImpact.impactOccurred(intensity: 0.42)
        functionImpact.prepare()
    }

    public func trackpadActivated(hapticsEnabled: Bool) {
        guard hapticsEnabled, isHapticHardwareAllowed else { return }
        functionImpact.impactOccurred(intensity: 0.75)
        selectionGenerator.prepare()
    }

    public func cursorMovedStep(hapticsEnabled: Bool) {
        guard hapticsEnabled, isHapticHardwareAllowed else { return }
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }
}
