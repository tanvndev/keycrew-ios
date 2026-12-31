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

    public func registerHoldPulse(now: TimeInterval = CACurrentMediaTime()) -> CGFloat {
        registerTap(now: now)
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

/// Tiny floating combo counter badge (`×3`, `×12`, `×30`...) that appears during rapid
/// typing bursts or continuous Backspace holds. Stores only a numeric streak in memory.
public final class ComboBadgeLayer {
    public let textLayer = CATextLayer()
    private var streak = 0
    private var lastEventTime: TimeInterval = 0
    private var hideTimer: Timer?
    private let streakGap: TimeInterval = 1.15

    public init() {
        textLayer.alignmentMode = .right
        textLayer.font = UIFont.systemFont(ofSize: 12, weight: .heavy)
        textLayer.fontSize = 12
        textLayer.foregroundColor = UIColor(hex: 0xF59E0B).cgColor
        textLayer.shadowColor = UIColor(hex: 0x000000, alpha: 0.25).cgColor
        textLayer.shadowOffset = CGSize(width: 0, height: 1)
        textLayer.shadowRadius = 1.2
        textLayer.shadowOpacity = 1.0
        textLayer.bounds = CGRect(x: 0, y: 0, width: 46, height: 18)
        textLayer.contentsScale = 3.0
        textLayer.opacity = 0
    }

    deinit {
        hideTimer?.invalidate()
    }

    public func layout(relativeTo anchor: CGPoint, scale: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        textLayer.position = CGPoint(x: anchor.x - 38 * scale, y: max(12, anchor.y - 26 * scale))
        CATransaction.commit()
    }

    public func increment(reduceMotion: Bool, now: TimeInterval = CACurrentMediaTime()) {
        if now - lastEventTime > streakGap {
            streak = 0
        }
        lastEventTime = now
        streak += 1

        guard streak >= 3 else { return }

        hideTimer?.invalidate()
        let label = streak >= 99 ? "×99+" : "×\(streak)"
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        textLayer.string = label
        textLayer.opacity = 1.0
        textLayer.foregroundColor = (streak >= 15 ? UIColor(hex: 0xEA580C) : UIColor(hex: 0xF59E0B)).cgColor
        CATransaction.commit()

        textLayer.removeAnimation(forKey: "comboFade")
        if !reduceMotion {
            textLayer.removeAnimation(forKey: "comboPop")
            let pop = CAKeyframeAnimation(keyPath: "transform.scale")
            pop.values = [0.85, 1.26, 1.0]
            pop.keyTimes = [0.0, 0.42, 1.0]
            pop.duration = 0.16
            textLayer.add(pop, forKey: "comboPop")
        }

        hideTimer = Timer.scheduledTimer(withTimeInterval: 1.05, repeats: false) { [weak self] _ in
            self?.fadeOut()
        }
    }

    public func fadeOut() {
        hideTimer?.invalidate()
        hideTimer = nil
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = textLayer.presentation()?.opacity ?? textLayer.opacity
        fade.toValue = 0.0
        fade.duration = 0.25
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        textLayer.opacity = 0.0
        CATransaction.commit()
        textLayer.add(fade, forKey: "comboFade")
    }

    public func reset() {
        hideTimer?.invalidate()
        hideTimer = nil
        streak = 0
        lastEventTime = 0
        textLayer.removeAllAnimations()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        textLayer.opacity = 0.0
        CATransaction.commit()
    }
}

/// Shared helpers for fluid eye tracking, top-down eyelids, and subtle body lean toward distant keys.
public enum MascotMotionHelpers {
    /// Computes subtle body lean/slide along the upper-right rail toward distant keys without
    /// crowding left-side quick controls (`VI/EN`, character, theme, animation).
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
        let slideAmount = min(overlayWidth * 0.10, excess * 0.18)
        let signedSlide = dx < 0 ? -slideAmount : slideAmount
        let minSafeX = max(205, overlayWidth * 0.62)
        let maxSafeX = max(minSafeX, overlayWidth - 40)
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
