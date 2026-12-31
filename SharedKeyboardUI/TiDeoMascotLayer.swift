import UIKit
import KeyCrewCore

/// Original vector mascot: "Tí Dẻo" — friendly orange explorer with a swoopy hair tuft,
/// cream headband with knot, rosy cheeks, brown backpack with rolled sleeping mat,
/// and an elastic stretching arm that shoots straight to the tapped key center and snaps back.
public final class TiDeoMascotLayer: MascotLayerProtocol {
    public let profileID = CharacterCatalog.tiDeoID
    public let rootLayer = CALayer()

    private let bodyGroup = CALayer()
    private let backpackLayer = CAShapeLayer()
    private let rolledMatLayer = CAShapeLayer()
    private let torsoLayer = CAShapeLayer()
    private let strapLayer = CAShapeLayer()
    private let headLayer = CAShapeLayer()
    private let headbandLayer = CAShapeLayer()
    private let bowLayer = CAShapeLayer()
    private let leftEyeLayer = CAShapeLayer()
    private let rightEyeLayer = CAShapeLayer()
    private let leftShineLayer = CAShapeLayer()
    private let rightShineLayer = CAShapeLayer()
    private let leftCheekLayer = CAShapeLayer()
    private let rightCheekLayer = CAShapeLayer()
    private let mouthLayer = CAShapeLayer()
    private let restLeftHandLayer = CAShapeLayer()
    private let restRightHandLayer = CAShapeLayer()

    // Elastic arm + hand layers (reused on every key press; never allocated per tap).
    private let armOutlineLayer = CAShapeLayer()
    private let armFillLayer = CAShapeLayer()
    private let activeHandLayer = CAShapeLayer()
    private let impactRingLayer = CAShapeLayer()
    private let stampPool = TapStampPool(style: .explorerBoot)

    private var anchorPointInOverlay: CGPoint = .zero
    private var shoulderPointInOverlay: CGPoint = .zero
    private var scaleFactor: CGFloat = 1.0
    private var retractTimer: Timer?

    public init() {
        rootLayer.masksToBounds = true
        buildLayers()
    }

    deinit {
        retractTimer?.invalidate()
    }

    private func buildLayers() {
        rootLayer.addSublayer(stampPool.containerLayer)
        let orange = UIColor(hex: 0xF58229).cgColor
        let orangeDark = UIColor(hex: 0xC85A12).cgColor
        let cream = UIColor(hex: 0xF4E6C8).cgColor
        let creamDark = UIColor(hex: 0xD3BE97).cgColor
        let brown = UIColor(hex: 0x6F4A32).cgColor
        let blush = UIColor(hex: 0xD9614F, alpha: 0.78).cgColor
        let eyeDark = UIColor(hex: 0x261B16).cgColor
        let mouthRed = UIColor(hex: 0xC84D47).cgColor

        // Impact ring at tapped key center
        impactRingLayer.path = UIBezierPath(ovalIn: CGRect(x: -16, y: -16, width: 32, height: 32)).cgPath
        impactRingLayer.fillColor = UIColor.clear.cgColor
        impactRingLayer.strokeColor = UIColor(hex: 0xF58229, alpha: 0.75).cgColor
        impactRingLayer.lineWidth = 2.6
        impactRingLayer.opacity = 0
        rootLayer.addSublayer(impactRingLayer)

        // Backpack & rolled mat peeking behind body
        backpackLayer.path = UIBezierPath(roundedRect: CGRect(x: 4, y: -6, width: 20, height: 22), cornerRadius: 6).cgPath
        backpackLayer.fillColor = brown
        bodyGroup.addSublayer(backpackLayer)

        rolledMatLayer.path = UIBezierPath(roundedRect: CGRect(x: 11, y: -13, width: 13, height: 9), cornerRadius: 4.5).cgPath
        rolledMatLayer.fillColor = cream
        rolledMatLayer.strokeColor = creamDark
        rolledMatLayer.lineWidth = 1.0
        bodyGroup.addSublayer(rolledMatLayer)

        // Torso
        torsoLayer.path = UIBezierPath(roundedRect: CGRect(x: -13, y: -1, width: 26, height: 18), cornerRadius: 9).cgPath
        torsoLayer.fillColor = orange
        torsoLayer.strokeColor = orangeDark
        torsoLayer.lineWidth = 1.2
        bodyGroup.addSublayer(torsoLayer)

        // Backpack strap
        let strap = UIBezierPath()
        strap.move(to: CGPoint(x: -8, y: 0)); strap.addLine(to: CGPoint(x: -5, y: 15))
        strap.move(to: CGPoint(x: 8, y: 0)); strap.addLine(to: CGPoint(x: 5, y: 15))
        strapLayer.path = strap.cgPath
        strapLayer.strokeColor = brown
        strapLayer.lineWidth = 2.8
        strapLayer.lineCap = .round
        bodyGroup.addSublayer(strapLayer)

        // Round friendly head with signature orange tuft on top
        let ovalHead = UIBezierPath(ovalIn: CGRect(x: -16.5, y: -26, width: 33, height: 28))
        let tuft = UIBezierPath()
        tuft.move(to: CGPoint(x: -6, y: -24))
        tuft.addQuadCurve(to: CGPoint(x: 6, y: -33), controlPoint: CGPoint(x: -4, y: -34))
        tuft.addQuadCurve(to: CGPoint(x: 5, y: -24), controlPoint: CGPoint(x: 4, y: -29))
        tuft.close()
        ovalHead.append(tuft)
        headLayer.path = ovalHead.cgPath
        headLayer.fillColor = orange
        headLayer.strokeColor = orangeDark
        headLayer.lineWidth = 1.2
        bodyGroup.addSublayer(headLayer)

        // Cream adventure headband
        headbandLayer.path = UIBezierPath(roundedRect: CGRect(x: -17.5, y: -21.5, width: 35, height: 6.2), cornerRadius: 3.1).cgPath
        headbandLayer.fillColor = cream
        headbandLayer.strokeColor = creamDark
        headbandLayer.lineWidth = 1.0
        bodyGroup.addSublayer(headbandLayer)

        // Cute headband bow on the right
        let bow = UIBezierPath()
        bow.move(to: CGPoint(x: 16, y: -18.5))
        bow.addLine(to: CGPoint(x: 23.5, y: -22))
        bow.addLine(to: CGPoint(x: 22.5, y: -16))
        bow.close()
        bow.move(to: CGPoint(x: 16, y: -18.5))
        bow.addLine(to: CGPoint(x: 23.0, y: -13.5))
        bow.addLine(to: CGPoint(x: 20.0, y: -11.5))
        bow.close()
        bowLayer.path = bow.cgPath
        bowLayer.fillColor = cream
        bowLayer.strokeColor = creamDark
        bowLayer.lineWidth = 0.8
        bodyGroup.addSublayer(bowLayer)

        // Cheeks
        leftCheekLayer.path = UIBezierPath(ovalIn: CGRect(x: -12.5, y: -9.5, width: 5.5, height: 3.8)).cgPath
        leftCheekLayer.fillColor = blush
        bodyGroup.addSublayer(leftCheekLayer)

        rightCheekLayer.path = UIBezierPath(ovalIn: CGRect(x: 7.0, y: -9.5, width: 5.5, height: 3.8)).cgPath
        rightCheekLayer.fillColor = blush
        bodyGroup.addSublayer(rightCheekLayer)

        // Eyes
        leftEyeLayer.path = UIBezierPath(ovalIn: CGRect(x: -9.0, y: -14.8, width: 4.8, height: 6.2)).cgPath
        leftEyeLayer.fillColor = eyeDark
        bodyGroup.addSublayer(leftEyeLayer)

        rightEyeLayer.path = UIBezierPath(ovalIn: CGRect(x: 4.2, y: -14.8, width: 4.8, height: 6.2)).cgPath
        rightEyeLayer.fillColor = eyeDark
        bodyGroup.addSublayer(rightEyeLayer)

        leftShineLayer.path = UIBezierPath(ovalIn: CGRect(x: -8.0, y: -13.8, width: 1.9, height: 2.2)).cgPath
        leftShineLayer.fillColor = UIColor.white.cgColor
        bodyGroup.addSublayer(leftShineLayer)

        rightShineLayer.path = UIBezierPath(ovalIn: CGRect(x: 5.2, y: -13.8, width: 1.9, height: 2.2)).cgPath
        rightShineLayer.fillColor = UIColor.white.cgColor
        bodyGroup.addSublayer(rightShineLayer)

        // Open cheerful smile
        let smile = UIBezierPath()
        smile.move(to: CGPoint(x: -4.2, y: -8.0))
        smile.addLine(to: CGPoint(x: 4.2, y: -8.0))
        smile.addQuadCurve(to: CGPoint(x: -4.2, y: -8.0), controlPoint: CGPoint(x: 0, y: -1.8))
        smile.close()
        mouthLayer.path = smile.cgPath
        mouthLayer.fillColor = mouthRed
        bodyGroup.addSublayer(mouthLayer)

        // Resting hands
        restLeftHandLayer.path = UIBezierPath(ovalIn: CGRect(x: -16, y: 1, width: 11, height: 10)).cgPath
        restLeftHandLayer.fillColor = orange
        restLeftHandLayer.strokeColor = orangeDark
        restLeftHandLayer.lineWidth = 1.0
        bodyGroup.addSublayer(restLeftHandLayer)

        restRightHandLayer.path = UIBezierPath(ovalIn: CGRect(x: 5, y: 1, width: 11, height: 10)).cgPath
        restRightHandLayer.fillColor = orange
        restRightHandLayer.strokeColor = orangeDark
        restRightHandLayer.lineWidth = 1.0
        bodyGroup.addSublayer(restRightHandLayer)

        rootLayer.addSublayer(bodyGroup)

        // Elastic arm drawn over keyboard keys during active tap (non-interactive layer).
        armOutlineLayer.fillColor = UIColor.clear.cgColor
        armOutlineLayer.strokeColor = orangeDark
        armOutlineLayer.lineWidth = 11.5
        armOutlineLayer.lineCap = .round
        armOutlineLayer.opacity = 0
        rootLayer.addSublayer(armOutlineLayer)

        armFillLayer.fillColor = UIColor.clear.cgColor
        armFillLayer.strokeColor = orange
        armFillLayer.lineWidth = 8.4
        armFillLayer.lineCap = .round
        armFillLayer.opacity = 0
        rootLayer.addSublayer(armFillLayer)

        // Cute rounded hand / fist cap at tip of stretching arm
        let hand = UIBezierPath(ovalIn: CGRect(x: -10, y: -9, width: 20, height: 18))
        activeHandLayer.path = hand.cgPath
        activeHandLayer.fillColor = orange
        activeHandLayer.strokeColor = orangeDark
        activeHandLayer.lineWidth = 1.6
        activeHandLayer.opacity = 0
        rootLayer.addSublayer(activeHandLayer)
    }

    public func layoutMascot(in overlayBounds: CGRect, stripHeight: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rootLayer.frame = overlayBounds
        stampPool.layout(in: overlayBounds)

        guard stripHeight >= 28 else {
            bodyGroup.opacity = 0
            hideElasticArmImmediately()
            CATransaction.commit()
            return
        }

        bodyGroup.opacity = 1
        scaleFactor = min(1.06, max(0.72, stripHeight / 48.0))
        let x = min(overlayBounds.width - 52 * scaleFactor, max(overlayBounds.width * 0.78, overlayBounds.width - 70))
        let y = stripHeight - 10 * scaleFactor
        anchorPointInOverlay = CGPoint(x: x, y: y)
        shoulderPointInOverlay = CGPoint(x: x - 10 * scaleFactor, y: y + 4 * scaleFactor)

        bodyGroup.transform = CATransform3DMakeScale(scaleFactor, scaleFactor, 1)
        bodyGroup.position = anchorPointInOverlay
        CATransaction.commit()
    }

    public func setIdleRunning(_ running: Bool, reduceMotion: Bool) {
        guard running, !reduceMotion else {
            bodyGroup.removeAnimation(forKey: "idleBob")
            return
        }

        let bob = CABasicAnimation(keyPath: "position.y")
        bob.fromValue = anchorPointInOverlay.y
        bob.toValue = anchorPointInOverlay.y - 2.4
        bob.duration = 1.4
        bob.autoreverses = true
        bob.repeatCount = .infinity
        bob.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        bodyGroup.add(bob, forKey: "idleBob")
    }

    public func react(
        to event: MascotReactionEvent,
        targetPoint: CGPoint,
        overlayBounds: CGRect,
        reduceMotion: Bool
    ) {
        _ = overlayBounds
        if reduceMotion {
            stampPool.emit(at: targetPoint, reduceMotion: true, scale: 0.92)
            triggerImpactRing(at: targetPoint, duration: 0.16, maxScale: 1.0)
            return
        }

        retractTimer?.invalidate()
        armOutlineLayer.removeAllAnimations()
        armFillLayer.removeAllAnimations()
        activeHandLayer.removeAllAnimations()
        bodyGroup.removeAnimation(forKey: "bodyRecoil")

        let start = shoulderPointInOverlay
        // Curve gently so the stretching arm looks bouncy and elastic.
        let control = CGPoint(
            x: start.x * 0.55 + targetPoint.x * 0.45,
            y: min(start.y, targetPoint.y) + abs(targetPoint.y - start.y) * 0.18
        )
        let armPath = UIBezierPath()
        armPath.move(to: start)
        armPath.addQuadCurve(to: targetPoint, controlPoint: control)

        let armStrokeWidth: CGFloat = event.kind == .spaceKey ? 10.0 : 8.4
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        armOutlineLayer.path = armPath.cgPath
        armFillLayer.path = armPath.cgPath
        armOutlineLayer.lineWidth = armStrokeWidth + 3.0
        armFillLayer.lineWidth = armStrokeWidth
        armOutlineLayer.strokeStart = 0
        armFillLayer.strokeStart = 0
        armOutlineLayer.strokeEnd = 1
        armFillLayer.strokeEnd = 1
        armOutlineLayer.opacity = 0.94
        armFillLayer.opacity = 0.96
        activeHandLayer.position = targetPoint
        activeHandLayer.opacity = 0.98
        restLeftHandLayer.opacity = 0.25
        CATransaction.commit()

        // Snap arm out quickly so it tracks the exact key hit without delaying input.
        let extend = CABasicAnimation(keyPath: "strokeEnd")
        extend.fromValue = 0.0
        extend.toValue = 1.0
        extend.duration = 0.075
        extend.timingFunction = CAMediaTimingFunction(name: .easeOut)
        armOutlineLayer.add(extend, forKey: "extend")
        armFillLayer.add(extend, forKey: "extend")

        let handPop = CAKeyframeAnimation(keyPath: "transform.scale")
        handPop.values = [0.65, 1.18, 1.0]
        handPop.keyTimes = [0.0, 0.55, 1.0]
        handPop.duration = 0.12
        activeHandLayer.add(handPop, forKey: "handPop")

        // Subtle torso lean toward the tap direction.
        let tilt: CGFloat = targetPoint.x < anchorPointInOverlay.x ? -0.09 : 0.07
        let recoil = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        recoil.values = [0.0, tilt, 0.0]
        recoil.keyTimes = [0.0, 0.3, 1.0]
        recoil.duration = 0.22
        bodyGroup.add(recoil, forKey: "bodyRecoil")

        stampPool.emit(at: targetPoint, reduceMotion: false, scale: event.kind == .spaceKey ? 1.06 : 0.94)
        triggerImpactRing(at: targetPoint, duration: 0.24, maxScale: 1.3)

        // Retract promptly so letters are never obscured during reading or typing.
        retractTimer = Timer.scheduledTimer(withTimeInterval: 0.11, repeats: false) { [weak self] _ in
            self?.animateRetract()
        }
    }

    public func stopAllAnimations() {
        retractTimer?.invalidate()
        retractTimer = nil
        stampPool.stopAll()
        bodyGroup.removeAllAnimations()
        armOutlineLayer.removeAllAnimations()
        armFillLayer.removeAllAnimations()
        activeHandLayer.removeAllAnimations()
        impactRingLayer.removeAllAnimations()
        hideElasticArmImmediately()
    }

    public func updateAppearance(isDark: Bool) {
        stampPool.updateAppearance(isDark: isDark)
        let outline = isDark ? UIColor(hex: 0x9B3F0A).cgColor : UIColor(hex: 0xC85A12).cgColor
        headLayer.strokeColor = outline
        torsoLayer.strokeColor = outline
        armOutlineLayer.strokeColor = outline
        activeHandLayer.strokeColor = outline
    }

    // MARK: - Helpers

    private func animateRetract() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        armOutlineLayer.opacity = 0.0
        armFillLayer.opacity = 0.0
        activeHandLayer.opacity = 0.0
        restLeftHandLayer.opacity = 1.0
        CATransaction.commit()

        let retract = CABasicAnimation(keyPath: "strokeEnd")
        retract.fromValue = 1.0
        retract.toValue = 0.0
        retract.duration = 0.14
        retract.timingFunction = CAMediaTimingFunction(name: .easeIn)

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.95
        fade.toValue = 0.0
        fade.duration = 0.14

        let group = CAAnimationGroup()
        group.animations = [retract, fade]
        group.duration = 0.14
        armOutlineLayer.add(group, forKey: "retract")
        armFillLayer.add(group, forKey: "retract")

        let handBack = CABasicAnimation(keyPath: "position")
        handBack.fromValue = activeHandLayer.position
        handBack.toValue = shoulderPointInOverlay
        handBack.duration = 0.14
        handBack.timingFunction = CAMediaTimingFunction(name: .easeIn)

        let handFade = CABasicAnimation(keyPath: "opacity")
        handFade.fromValue = 0.98
        handFade.toValue = 0.0
        handFade.duration = 0.12

        let handGroup = CAAnimationGroup()
        handGroup.animations = [handBack, handFade]
        handGroup.duration = 0.14
        activeHandLayer.add(handGroup, forKey: "handRetract")
    }

    private func hideElasticArmImmediately() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        armOutlineLayer.opacity = 0
        armFillLayer.opacity = 0
        activeHandLayer.opacity = 0
        impactRingLayer.opacity = 0
        restLeftHandLayer.opacity = 1.0
        CATransaction.commit()
    }

    private func triggerImpactRing(at point: CGPoint, duration: CFTimeInterval, maxScale: CGFloat) {
        impactRingLayer.removeAnimation(forKey: "ring")
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        impactRingLayer.position = point
        CATransaction.commit()

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.55
        scale.toValue = maxScale

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.65
        fade.toValue = 0.0

        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = duration
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        impactRingLayer.add(group, forKey: "ring")
    }
}
