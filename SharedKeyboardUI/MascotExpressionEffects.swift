import UIKit

/// Tracks rapid typing cadence to drive organic fatigue cues (droopy eyelids,
/// sweat drops, heavier breathing) that recover smoothly once typing slows down.
public final class TypingFatigueTracker {
    private var timestamps: [TimeInterval] = []
    private let window: TimeInterval = 2.0
    private let fatigueStartCount = 5
    private let fullFatigueCount = 11

    public init() {}

    /// Registers one physical key touch and returns normalized fatigue (`0.0...1.0`).
    public func registerTap(now: TimeInterval = CACurrentMediaTime()) -> CGFloat {
        timestamps.append(now)
        let cutoff = now - window
        timestamps.removeAll { $0 < cutoff }
        let count = timestamps.count
        if count <= fatigueStartCount {
            return 0.0
        }
        let ratio = CGFloat(count - fatigueStartCount) / CGFloat(fullFatigueCount - fatigueStartCount)
        return min(1.0, max(0.0, ratio))
    }

    public func currentFatigue(now: TimeInterval = CACurrentMediaTime()) -> CGFloat {
        let cutoff = now - window
        timestamps.removeAll { $0 < cutoff }
        let count = timestamps.count
        if count <= fatigueStartCount {
            return 0.0
        }
        let ratio = CGFloat(count - fatigueStartCount) / CGFloat(fullFatigueCount - fatigueStartCount)
        return min(1.0, max(0.0, ratio))
    }

    public func reset() {
        timestamps.removeAll(keepingCapacity: true)
    }
}

/// Reused sky-blue sweat droplets perched near a mascot's temples when typing fast.
public final class SweatDropsEffect {
    public let containerLayer = CALayer()
    private let drops: [CAShapeLayer]
    private var nextDropIndex = 0
    private let origins: [CGPoint] = [
        CGPoint(x: -17, y: -22),
        CGPoint(x: 18, y: -23),
        CGPoint(x: -13, y: -29)
    ]
    private let driftVectors: [CGPoint] = [
        CGPoint(x: -12, y: 10),
        CGPoint(x: 13, y: 9),
        CGPoint(x: -7, y: -8)
    ]

    public init() {
        var built: [CAShapeLayer] = []
        let teardrop = Self.makeTeardropPath()
        for origin in origins {
            let drop = CAShapeLayer()
            drop.path = teardrop
            drop.fillColor = UIColor(hex: 0x56B4F7).cgColor
            drop.strokeColor = UIColor(hex: 0xE6F6FF, alpha: 0.9).cgColor
            drop.lineWidth = 0.8
            drop.bounds = CGRect(x: -4, y: -5, width: 8, height: 10)
            drop.position = origin
            drop.opacity = 0
            containerLayer.addSublayer(drop)
            built.append(drop)
        }
        self.drops = built
    }

    public func emitIfTired(fatigue: CGFloat, reduceMotion: Bool) {
        guard !reduceMotion, fatigue >= 0.35 else { return }
        let idx = nextDropIndex
        nextDropIndex = (nextDropIndex + 1) % drops.count
        let drop = drops[idx]
        let origin = origins[idx]
        let drift = driftVectors[idx]

        drop.removeAllAnimations()

        let endPoint = CGPoint(x: origin.x + drift.x, y: origin.y + drift.y)
        let move = CABasicAnimation(keyPath: "position")
        move.fromValue = origin
        move.toValue = endPoint

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0.0, Double(min(0.95, 0.55 + fatigue * 0.4)), 0.0]
        fade.keyTimes = [0.0, 0.25, 1.0]

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.6, 1.15, 0.7]
        scale.keyTimes = [0.0, 0.3, 1.0]

        let group = CAAnimationGroup()
        group.animations = [move, fade, scale]
        group.duration = 0.58
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        drop.add(group, forKey: "sweatDrop")
    }

    public func stopAll() {
        for drop in drops {
            drop.removeAllAnimations()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            drop.opacity = 0
            CATransaction.commit()
        }
    }

    private static func makeTeardropPath() -> CGPath {
        let p = UIBezierPath()
        p.move(to: CGPoint(x: 0, y: -4.5))
        p.addQuadCurve(to: CGPoint(x: 3.4, y: 1.5), controlPoint: CGPoint(x: 3.5, y: -1.0))
        p.addArc(withCenter: CGPoint(x: 0, y: 1.5), radius: 3.4, startAngle: 0, endAngle: .pi, clockwise: true)
        p.addQuadCurve(to: CGPoint(x: 0, y: -4.5), controlPoint: CGPoint(x: -3.5, y: -1.0))
        p.close()
        return p.cgPath
    }
}

/// Shared helpers for fluid eye tracking, top-down eyelids, and body lunge toward distant keys.
public enum MascotMotionHelpers {
    /// Computes how far the mascot body should slide left along the strip rail to reach distant keys.
    public static func lungeX(
        targetX: CGFloat,
        homeX: CGFloat,
        overlayWidth: CGFloat
    ) -> (x: CGFloat, isFar: Bool) {
        let dx = targetX - homeX
        let distance = abs(dx)
        let farThreshold = max(90, overlayWidth * 0.28)
        guard distance > farThreshold else {
            return (homeX, false)
        }
        let excess = distance - farThreshold
        let slideAmount = min(overlayWidth * 0.34, excess * 0.56)
        let signedSlide = dx < 0 ? -slideAmount : slideAmount
        // Keep mascot safely inside overlay and avoid covering the left-most VI/EN chip excessively.
        let minSafeX = max(84, overlayWidth * 0.44)
        let maxSafeX = max(minSafeX, overlayWidth - 42)
        let clampedX = min(maxSafeX, max(minSafeX, homeX + signedSlide))
        return (clampedX, true)
    }

    /// Configures an eyelid layer anchored cleanly at its top edge so `transform.scale.y`
    /// opens (`0.01`), droops sleepy (`0.48...0.60`), or blinks shut (`1.0`) accurately.
    public static func configureTopAnchoredEyelid(
        _ layer: CAShapeLayer,
        eyeRect: CGRect,
        color: CGColor,
        cornerRadius: CGFloat
    ) {
        layer.bounds = CGRect(x: 0, y: 0, width: eyeRect.width, height: eyeRect.height)
        layer.anchorPoint = CGPoint(x: 0.5, y: 0.0)
        layer.position = CGPoint(x: eyeRect.midX, y: eyeRect.minY)
        layer.path = UIBezierPath(
            roundedRect: CGRect(x: 0, y: 0, width: eyeRect.width, height: eyeRect.height),
            cornerRadius: cornerRadius
        ).cgPath
        layer.fillColor = color
        layer.opacity = 1.0
        layer.transform = CATransform3DMakeScale(1.0, 0.01, 1.0)
    }

    /// Smoothly redirects pupil + specular shine together from their current presentation
    /// offset to the new gaze target (no snapping on rapid typing).
    public static func animateGaze(
        layers: [CALayer],
        to offset: CGSize,
        duration: CFTimeInterval = 0.16
    ) {
        let targetTransform = CATransform3DMakeTranslation(offset.width, offset.height, 0)
        for layer in layers {
            let current = layer.presentation()?.transform ?? layer.transform
            layer.removeAnimation(forKey: "smoothGaze")
            let anim = CABasicAnimation(keyPath: "transform")
            anim.fromValue = NSValue(caTransform3D: current)
            anim.toValue = NSValue(caTransform3D: targetTransform)
            anim.duration = duration
            anim.timingFunction = CAMediaTimingFunction(name: .easeOut)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer.transform = targetTransform
            CATransaction.commit()
            layer.add(anim, forKey: "smoothGaze")
        }
    }

    /// Smoothly sets eyelid openness (`0.01` wide awake, `0.55` tired half-closed, `1.0` shut).
    public static func setEyelidDroop(
        layers: [CALayer],
        amount: CGFloat,
        duration: CFTimeInterval = 0.22
    ) {
        let clamped = max(0.01, min(1.0, amount))
        let target = CATransform3DMakeScale(1.0, clamped, 1.0)
        for layer in layers {
            let current = layer.presentation()?.transform ?? layer.transform
            layer.removeAnimation(forKey: "lidDroop")
            let anim = CABasicAnimation(keyPath: "transform")
            anim.fromValue = NSValue(caTransform3D: current)
            anim.toValue = NSValue(caTransform3D: target)
            anim.duration = duration
            anim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer.transform = target
            CATransaction.commit()
            layer.add(anim, forKey: "lidDroop")
        }
    }
}
