import UIKit

/// Visual footprint stamp style paired with each KeyCrew character.
public enum TapStampStyle {
    /// Mực: classic black-cat paw print with 4 toe beans.
    case catPaw
    /// Tí Dẻo: warm orange mini explorer footprint / boot tread.
    case explorerBoot
    /// Luffy: barefoot footprint with a tiny red sandal strap.
    case strawSandal
}

/// Bounded ring-buffer pool of reusable Core Animation footprint layers.
/// Leaves a soft fading trail on recently tapped keys without allocating layers
/// per keystroke, blocking touches, or exceeding the fixed layer budget.
public final class TapStampPool {
    public let containerLayer = CALayer()
    private let style: TapStampStyle
    private let slots: [StampSlot]
    private var nextIndex = 0
    private var isDark = false

    private struct StampSlot {
        let root: CALayer
        let primary: CAShapeLayer
        let accent: CAShapeLayer
    }

    private static let jitterOffsets: [CGPoint] = [
        CGPoint(x: -5, y: -3), CGPoint(x: 5, y: -4),
        CGPoint(x: -3, y: 4), CGPoint(x: 6, y: 2),
        CGPoint(x: -6, y: 1), CGPoint(x: 3, y: -5),
        CGPoint(x: -2, y: -6), CGPoint(x: 5, y: 5),
        CGPoint(x: -5, y: 4), CGPoint(x: 2, y: -2),
        CGPoint(x: -7, y: -2), CGPoint(x: 4, y: -6),
        CGPoint(x: 7, y: 1), CGPoint(x: -4, y: 6),
        CGPoint(x: 1, y: 5), CGPoint(x: -1, y: -4)
    ]

    private static let tiltAngles: [CGFloat] = [
        -0.32, 0.28, -0.18, 0.36, -0.26, 0.20, -0.38, 0.14,
        -0.12, 0.30, -0.22, 0.40, -0.35, 0.18, -0.28, 0.24
    ]

    public init(style: TapStampStyle, capacity: Int = 16) {
        self.style = style
        self.containerLayer.masksToBounds = true

        let count = max(1, capacity)
        var built: [StampSlot] = []
        built.reserveCapacity(count)

        let (primaryPath, accentPath) = Self.makePaths(for: style)
        for _ in 0..<count {
            let root = CALayer()
            root.opacity = 0
            root.bounds = CGRect(x: 0, y: 0, width: 28, height: 28)

            let primary = CAShapeLayer()
            primary.path = primaryPath
            primary.position = CGPoint(x: 14, y: 14)

            let accent = CAShapeLayer()
            accent.path = accentPath
            accent.position = CGPoint(x: 14, y: 14)

            root.addSublayer(primary)
            root.addSublayer(accent)
            containerLayer.addSublayer(root)
            built.append(StampSlot(root: root, primary: primary, accent: accent))
        }
        self.slots = built
        applyColors()
    }

    public func layout(in bounds: CGRect) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        containerLayer.frame = bounds
        CATransaction.commit()
    }

    public func updateAppearance(isDark: Bool) {
        guard self.isDark != isDark else { return }
        self.isDark = isDark
        applyColors()
    }

    public func emit(at targetPoint: CGPoint, reduceMotion: Bool, scale: CGFloat = 1.0) {
        let idx = nextIndex
        nextIndex = (nextIndex + 1) % slots.count
        let slot = slots[idx]

        slot.root.removeAllAnimations()

        let jitter = Self.jitterOffsets[idx % Self.jitterOffsets.count]
        let angle = Self.tiltAngles[idx % Self.tiltAngles.count]
        let placedPoint = CGPoint(x: targetPoint.x + jitter.x, y: targetPoint.y + jitter.y)

        let baseTransform = CATransform3DConcat(
            CATransform3DMakeScale(scale, scale, 1.0),
            CATransform3DMakeRotation(angle, 0, 0, 1)
        )

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        slot.root.position = placedPoint
        slot.root.transform = baseTransform
        slot.root.opacity = 0
        CATransaction.commit()

        if reduceMotion {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0.48
            fade.toValue = 0.0
            fade.duration = 0.45
            fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
            slot.root.add(fade, forKey: "stampFade")
            return
        }

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0.0, 0.90, 0.72, 0.0]
        fade.keyTimes = [0.0, 0.06, 0.50, 1.0]

        func scaledRotated(_ factor: CGFloat) -> NSValue {
            let t = CATransform3DConcat(
                CATransform3DMakeScale(scale * factor, scale * factor, 1.0),
                CATransform3DMakeRotation(angle, 0, 0, 1)
            )
            return NSValue(caTransform3D: t)
        }

        let pop = CAKeyframeAnimation(keyPath: "transform")
        pop.values = [scaledRotated(0.55), scaledRotated(1.14), scaledRotated(1.0), scaledRotated(0.90)]
        pop.keyTimes = [0.0, 0.10, 0.24, 1.0]

        let group = CAAnimationGroup()
        group.animations = [fade, pop]
        group.duration = 1.75
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        slot.root.add(group, forKey: "stampTrail")
    }

    public func stopAll() {
        for slot in slots {
            slot.root.removeAllAnimations()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            slot.root.opacity = 0
            CATransaction.commit()
        }
    }

    // MARK: - Appearance & Paths

    private func applyColors() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for slot in slots {
            switch style {
            case .catPaw:
                if isDark {
                    slot.primary.fillColor = UIColor(hex: 0xE6ECEB, alpha: 0.92).cgColor
                    slot.accent.fillColor = UIColor(hex: 0x14B8A6, alpha: 0.95).cgColor
                } else {
                    slot.primary.fillColor = UIColor(hex: 0x26242B, alpha: 0.90).cgColor
                    slot.accent.fillColor = UIColor(hex: 0x26242B, alpha: 0.90).cgColor
                }
                slot.accent.strokeColor = nil
                slot.accent.lineWidth = 0

            case .explorerBoot:
                slot.primary.fillColor = UIColor(hex: 0xF58229, alpha: isDark ? 0.92 : 0.88).cgColor
                slot.accent.fillColor = UIColor(hex: 0xF4E6C8, alpha: 0.92).cgColor
                slot.accent.strokeColor = nil
                slot.accent.lineWidth = 0

            case .strawSandal:
                slot.primary.fillColor = UIColor(hex: isDark ? 0xE4B584 : 0xB87D4B, alpha: 0.88).cgColor
                slot.accent.fillColor = UIColor.clear.cgColor
                slot.accent.strokeColor = UIColor(hex: 0xD63333, alpha: 0.95).cgColor
                slot.accent.lineWidth = 2.0
                slot.accent.lineCap = .round
            }
        }
        CATransaction.commit()
    }

    private static func makePaths(for style: TapStampStyle) -> (CGPath, CGPath) {
        switch style {
        case .catPaw:
            // Classic rounded main pad + 4 oval toe beans.
            let pad = UIBezierPath()
            pad.move(to: CGPoint(x: 0, y: -1.5))
            pad.addCurve(to: CGPoint(x: 5.8, y: 4.5), controlPoint1: CGPoint(x: 3.4, y: -1.5), controlPoint2: CGPoint(x: 6.4, y: 1.5))
            pad.addCurve(to: CGPoint(x: 0, y: 6.8), controlPoint1: CGPoint(x: 5.2, y: 7.4), controlPoint2: CGPoint(x: 1.8, y: 6.0))
            pad.addCurve(to: CGPoint(x: -5.8, y: 4.5), controlPoint1: CGPoint(x: -1.8, y: 6.0), controlPoint2: CGPoint(x: -5.2, y: 7.4))
            pad.addCurve(to: CGPoint(x: 0, y: -1.5), controlPoint1: CGPoint(x: -6.4, y: 1.5), controlPoint2: CGPoint(x: -3.4, y: -1.5))
            pad.close()

            let toes = UIBezierPath()
            toes.append(UIBezierPath(ovalIn: CGRect(x: -8.6, y: -4.4, width: 3.6, height: 4.6)))
            toes.append(UIBezierPath(ovalIn: CGRect(x: -4.2, y: -8.2, width: 3.6, height: 4.8)))
            toes.append(UIBezierPath(ovalIn: CGRect(x: 0.6, y: -8.2, width: 3.6, height: 4.8)))
            toes.append(UIBezierPath(ovalIn: CGRect(x: 5.0, y: -4.4, width: 3.6, height: 4.6)))
            return (pad.cgPath, toes.cgPath)

        case .explorerBoot:
            // Rounded mini adventure boot sole + heel pad + tread dots.
            let sole = UIBezierPath(ovalIn: CGRect(x: -5.2, y: -8.8, width: 10.4, height: 11.4))
            sole.append(UIBezierPath(roundedRect: CGRect(x: -4.0, y: 3.8, width: 8.0, height: 5.8), cornerRadius: 3.4))

            let tread = UIBezierPath()
            tread.append(UIBezierPath(ovalIn: CGRect(x: -2.4, y: -5.8, width: 1.9, height: 1.9)))
            tread.append(UIBezierPath(ovalIn: CGRect(x: 0.6, y: -5.8, width: 1.9, height: 1.9)))
            tread.append(UIBezierPath(ovalIn: CGRect(x: -1.0, y: -2.6, width: 2.0, height: 2.0)))
            return (sole.cgPath, tread.cgPath)

        case .strawSandal:
            // Barefoot sandal footprint: heel + curved forefoot + 5 toes + red V-strap.
            let foot = UIBezierPath(ovalIn: CGRect(x: -4.8, y: -3.2, width: 9.6, height: 8.4))
            foot.append(UIBezierPath(ovalIn: CGRect(x: -3.6, y: 4.2, width: 7.2, height: 5.6)))
            foot.append(UIBezierPath(ovalIn: CGRect(x: -5.8, y: -8.8, width: 3.1, height: 3.6))) // big toe
            foot.append(UIBezierPath(ovalIn: CGRect(x: -2.4, y: -9.2, width: 2.3, height: 2.8)))
            foot.append(UIBezierPath(ovalIn: CGRect(x: 0.1, y: -8.6, width: 2.1, height: 2.6)))
            foot.append(UIBezierPath(ovalIn: CGRect(x: 2.3, y: -7.6, width: 1.9, height: 2.4)))
            foot.append(UIBezierPath(ovalIn: CGRect(x: 4.2, y: -6.2, width: 1.7, height: 2.1)))

            let strap = UIBezierPath()
            strap.move(to: CGPoint(x: -5.0, y: -1.4))
            strap.addLine(to: CGPoint(x: -2.2, y: -4.6))
            strap.addLine(to: CGPoint(x: 4.6, y: 0.4))
            return (foot.cgPath, strap.cgPath)
        }
    }
}
