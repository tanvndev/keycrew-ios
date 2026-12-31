import UIKit
import KeyCrewCore

/// Multi-layer Core Animation vector mascot for "Luffy":
/// straw hat with red ribbon, spiky dark hair, wide expressive eyes, scar under left eye,
/// open red vest, and a snappy rubber-stretching arm with a directional clenched fist
/// that punches straight to the tapped key center and snaps right back.
public final class LuffyMascotLayer: MascotLayerProtocol {
    public let profileID = CharacterCatalog.luffyID
    public let rootLayer = CALayer()

    private let bodyGroup = CALayer()
    private let hatBackBrimLayer = CAShapeLayer()
    private let hatWeaveLayer = CAShapeLayer()
    private let hairBackLayer = CAShapeLayer()
    private let chestSkinLayer = CAShapeLayer()
    private let vestLayer = CAShapeLayer()
    private let vestButtonsLayer = CAShapeLayer()
    private let neckLayer = CAShapeLayer()
    private let faceLayer = CAShapeLayer()
    private let leftEyeWhiteLayer = CAShapeLayer()
    private let rightEyeWhiteLayer = CAShapeLayer()
    private let leftPupilLayer = CAShapeLayer()
    private let rightPupilLayer = CAShapeLayer()
    private let leftShineLayer = CAShapeLayer()
    private let rightShineLayer = CAShapeLayer()
    private let browsAndScarLayer = CAShapeLayer()
    private let smileLayer = CAShapeLayer()
    private let bangsLayer = CAShapeLayer()
    private let hatCrownLayer = CAShapeLayer()
    private let hatRibbonLayer = CAShapeLayer()
    private let restLeftArmLayer = CAShapeLayer()
    private let restRightArmLayer = CAShapeLayer()

    // Reused rubber-stretching arm + directional fist + impact ring (no per-tap allocations).
    private let armOutlineLayer = CAShapeLayer()
    private let armFillLayer = CAShapeLayer()
    private let fistGroup = CALayer()
    private let fistPalmLayer = CAShapeLayer()
    private let fistKnucklesLayer = CAShapeLayer()
    private let impactRingLayer = CAShapeLayer()
    private let stampPool = TapStampPool(style: .strawSandal)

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
        let skin = UIColor(hex: 0xF6C8A0).cgColor
        let skinOutline = UIColor(hex: 0x5A3B28).cgColor
        let hairBlack = UIColor(hex: 0x1B1B1F).cgColor
        let strawBase = UIColor(hex: 0xE7B85A).cgColor
        let strawDark = UIColor(hex: 0xB8852E).cgColor
        let strawOutline = UIColor(hex: 0x5F3D19).cgColor
        let vestRed = UIColor(hex: 0xD63333).cgColor
        let vestOutline = UIColor(hex: 0x6E1616).cgColor
        let buttonGold = UIColor(hex: 0xF4C44E).cgColor
        let eyeDark = UIColor(hex: 0x141418).cgColor

        // Subtle impact ring at target key center
        impactRingLayer.path = UIBezierPath(ovalIn: CGRect(x: -16, y: -16, width: 32, height: 32)).cgPath
        impactRingLayer.fillColor = UIColor.clear.cgColor
        impactRingLayer.strokeColor = UIColor(hex: 0xD63333, alpha: 0.72).cgColor
        impactRingLayer.lineWidth = 2.6
        impactRingLayer.opacity = 0
        rootLayer.addSublayer(impactRingLayer)

        // 1. Straw hat brim (wide oval framing behind head)
        let brimPath = UIBezierPath(ovalIn: CGRect(x: -25, y: -33, width: 50, height: 22))
        hatBackBrimLayer.path = brimPath.cgPath
        hatBackBrimLayer.fillColor = strawBase
        hatBackBrimLayer.strokeColor = strawOutline
        hatBackBrimLayer.lineWidth = 1.2
        hatBackBrimLayer.transform = CATransform3DMakeRotation(-0.07, 0, 0, 1)
        bodyGroup.addSublayer(hatBackBrimLayer)

        // Subtle woven straw lines on brim
        let weave = UIBezierPath()
        for dx in stride(from: -18, through: 18, by: 6) {
            weave.move(to: CGPoint(x: CGFloat(dx), y: -23))
            weave.addLine(to: CGPoint(x: CGFloat(dx) * 1.15, y: -31))
        }
        hatWeaveLayer.path = weave.cgPath
        hatWeaveLayer.strokeColor = strawDark
        hatWeaveLayer.lineWidth = 0.8
        hatWeaveLayer.transform = CATransform3DMakeRotation(-0.07, 0, 0, 1)
        bodyGroup.addSublayer(hatWeaveLayer)

        // 2. Back hair volume behind ears
        let hairBack = UIBezierPath()
        hairBack.move(to: CGPoint(x: -17, y: -10))
        hairBack.addLine(to: CGPoint(x: -20, y: -15))
        hairBack.addLine(to: CGPoint(x: -16, y: -21))
        hairBack.addLine(to: CGPoint(x: 16, y: -21))
        hairBack.addLine(to: CGPoint(x: 20, y: -15))
        hairBack.addLine(to: CGPoint(x: 17, y: -10))
        hairBack.close()
        hairBackLayer.path = hairBack.cgPath
        hairBackLayer.fillColor = hairBlack
        bodyGroup.addSublayer(hairBackLayer)

        // 3. Chest skin visible through open vest
        chestSkinLayer.path = UIBezierPath(roundedRect: CGRect(x: -8, y: -1, width: 16, height: 14), cornerRadius: 5).cgPath
        chestSkinLayer.fillColor = skin
        chestSkinLayer.strokeColor = skinOutline
        chestSkinLayer.lineWidth = 0.9
        bodyGroup.addSublayer(chestSkinLayer)

        // 4. Red open vest (left + right panels)
        let vest = UIBezierPath()
        // Left panel
        vest.move(to: CGPoint(x: -12, y: 0))
        vest.addLine(to: CGPoint(x: -3.5, y: 1))
        vest.addLine(to: CGPoint(x: -4.5, y: 13))
        vest.addLine(to: CGPoint(x: -12.5, y: 13))
        vest.close()
        // Right panel
        vest.move(to: CGPoint(x: 12, y: 0))
        vest.addLine(to: CGPoint(x: 3.5, y: 1))
        vest.addLine(to: CGPoint(x: 4.5, y: 13))
        vest.addLine(to: CGPoint(x: 12.5, y: 13))
        vest.close()
        vestLayer.path = vest.cgPath
        vestLayer.fillColor = vestRed
        vestLayer.strokeColor = vestOutline
        vestLayer.lineWidth = 1.1
        bodyGroup.addSublayer(vestLayer)

        // Small gold buttons on vest edge
        let buttons = UIBezierPath()
        buttons.append(UIBezierPath(ovalIn: CGRect(x: 5.5, y: 4.0, width: 2.6, height: 2.6)))
        buttons.append(UIBezierPath(ovalIn: CGRect(x: 5.8, y: 8.6, width: 2.6, height: 2.6)))
        vestButtonsLayer.path = buttons.cgPath
        vestButtonsLayer.fillColor = buttonGold
        bodyGroup.addSublayer(vestButtonsLayer)

        // Resting right arm folded on keyboard rim
        let rightArm = UIBezierPath()
        rightArm.move(to: CGPoint(x: 11, y: 2))
        rightArm.addQuadCurve(to: CGPoint(x: 17, y: 9), controlPoint: CGPoint(x: 20, y: 4))
        rightArm.addLine(to: CGPoint(x: 8, y: 11))
        rightArm.addQuadCurve(to: CGPoint(x: 8, y: 6), controlPoint: CGPoint(x: 5, y: 8))
        rightArm.close()
        restRightArmLayer.path = rightArm.cgPath
        restRightArmLayer.fillColor = skin
        restRightArmLayer.strokeColor = skinOutline
        restRightArmLayer.lineWidth = 1.1
        bodyGroup.addSublayer(restRightArmLayer)

        // Resting left shoulder/hand (fades gently when rubber arm punches)
        let leftArm = UIBezierPath(roundedRect: CGRect(x: -16, y: 1.5, width: 9, height: 10), cornerRadius: 4.5)
        restLeftArmLayer.path = leftArm.cgPath
        restLeftArmLayer.fillColor = skin
        restLeftArmLayer.strokeColor = skinOutline
        restLeftArmLayer.lineWidth = 1.1
        bodyGroup.addSublayer(restLeftArmLayer)

        // 5. Neck
        neckLayer.path = UIBezierPath(roundedRect: CGRect(x: -3.8, y: -4.5, width: 7.6, height: 6.5), cornerRadius: 2).cgPath
        neckLayer.fillColor = skin
        neckLayer.strokeColor = skinOutline
        neckLayer.lineWidth = 0.8
        bodyGroup.addSublayer(neckLayer)

        // 6. Face + small ears
        let face = UIBezierPath(ovalIn: CGRect(x: -14, y: -24, width: 28, height: 22))
        face.append(UIBezierPath(ovalIn: CGRect(x: -16.8, y: -15.5, width: 5, height: 6.5)))
        face.append(UIBezierPath(ovalIn: CGRect(x: 11.8, y: -15.5, width: 5, height: 6.5)))
        faceLayer.path = face.cgPath
        faceLayer.fillColor = skin
        faceLayer.strokeColor = skinOutline
        faceLayer.lineWidth = 1.1
        bodyGroup.addSublayer(faceLayer)

        // 7. Big round expressive eyes
        leftEyeWhiteLayer.path = UIBezierPath(ovalIn: CGRect(x: -9.8, y: -16.5, width: 7.4, height: 7.2)).cgPath
        leftEyeWhiteLayer.fillColor = UIColor.white.cgColor
        leftEyeWhiteLayer.strokeColor = eyeDark
        leftEyeWhiteLayer.lineWidth = 1.0
        bodyGroup.addSublayer(leftEyeWhiteLayer)

        rightEyeWhiteLayer.path = UIBezierPath(ovalIn: CGRect(x: 2.4, y: -16.5, width: 7.4, height: 7.2)).cgPath
        rightEyeWhiteLayer.fillColor = UIColor.white.cgColor
        rightEyeWhiteLayer.strokeColor = eyeDark
        rightEyeWhiteLayer.lineWidth = 1.0
        bodyGroup.addSublayer(rightEyeWhiteLayer)

        leftPupilLayer.path = UIBezierPath(ovalIn: CGRect(x: -7.1, y: -14.2, width: 2.9, height: 2.9)).cgPath
        leftPupilLayer.fillColor = eyeDark
        bodyGroup.addSublayer(leftPupilLayer)

        rightPupilLayer.path = UIBezierPath(ovalIn: CGRect(x: 4.2, y: -14.2, width: 2.9, height: 2.9)).cgPath
        rightPupilLayer.fillColor = eyeDark
        bodyGroup.addSublayer(rightPupilLayer)

        leftShineLayer.path = UIBezierPath(ovalIn: CGRect(x: -7.6, y: -14.8, width: 1.4, height: 1.4)).cgPath
        leftShineLayer.fillColor = UIColor.white.cgColor
        bodyGroup.addSublayer(leftShineLayer)

        rightShineLayer.path = UIBezierPath(ovalIn: CGRect(x: 3.7, y: -14.8, width: 1.4, height: 1.4)).cgPath
        rightShineLayer.fillColor = UIColor.white.cgColor
        bodyGroup.addSublayer(rightShineLayer)

        // 8. Eyebrows, nose hint, and iconic scar under left eye
        let details = UIBezierPath()
        // Left & right eyebrows
        details.move(to: CGPoint(x: -10, y: -17.6)); details.addQuadCurve(to: CGPoint(x: -3, y: -17.4), controlPoint: CGPoint(x: -6.5, y: -19.2))
        details.move(to: CGPoint(x: 3, y: -17.4)); details.addQuadCurve(to: CGPoint(x: 10, y: -17.6), controlPoint: CGPoint(x: 6.5, y: -19.2))
        // Tiny nose line
        details.move(to: CGPoint(x: -0.6, y: -11.4)); details.addLine(to: CGPoint(x: 0.7, y: -10.5))
        // Scar under viewer's right (character's left) eye + 2 tiny stitch ticks
        details.move(to: CGPoint(x: 3.5, y: -8.6)); details.addQuadCurve(to: CGPoint(x: 9.2, y: -8.2), controlPoint: CGPoint(x: 6.4, y: -7.5))
        details.move(to: CGPoint(x: 5.0, y: -9.3)); details.addLine(to: CGPoint(x: 4.8, y: -7.4))
        details.move(to: CGPoint(x: 7.4, y: -9.2)); details.addLine(to: CGPoint(x: 7.2, y: -7.3))
        browsAndScarLayer.path = details.cgPath
        browsAndScarLayer.strokeColor = skinOutline
        browsAndScarLayer.fillColor = UIColor.clear.cgColor
        browsAndScarLayer.lineWidth = 1.0
        browsAndScarLayer.lineCap = .round
        bodyGroup.addSublayer(browsAndScarLayer)

        // Wide cheerful grin
        let smile = UIBezierPath()
        smile.move(to: CGPoint(x: -6.0, y: -6.6))
        smile.addQuadCurve(to: CGPoint(x: 6.0, y: -6.6), controlPoint: CGPoint(x: 0, y: -2.2))
        smileLayer.path = smile.cgPath
        smileLayer.strokeColor = skinOutline
        smileLayer.fillColor = UIColor.clear.cgColor
        smileLayer.lineWidth = 1.3
        smileLayer.lineCap = .round
        bodyGroup.addSublayer(smileLayer)

        // 9. Spiky messy black bangs across forehead
        let bangs = UIBezierPath()
        bangs.move(to: CGPoint(x: -16.5, y: -17))
        bangs.addLine(to: CGPoint(x: -13.5, y: -24.5))
        bangs.addLine(to: CGPoint(x: 13.5, y: -24.5))
        bangs.addLine(to: CGPoint(x: 16.5, y: -17))
        bangs.addLine(to: CGPoint(x: 11.5, y: -14.5))
        bangs.addLine(to: CGPoint(x: 8.5, y: -19.2))
        bangs.addLine(to: CGPoint(x: 4.8, y: -14.2))
        bangs.addLine(to: CGPoint(x: 1.8, y: -18.8))
        bangs.addLine(to: CGPoint(x: -1.5, y: -13.6))
        bangs.addLine(to: CGPoint(x: -5.2, y: -18.6))
        bangs.addLine(to: CGPoint(x: -8.6, y: -14.4))
        bangs.addLine(to: CGPoint(x: -12.0, y: -19.0))
        bangs.close()
        bangsLayer.path = bangs.cgPath
        bangsLayer.fillColor = hairBlack
        bodyGroup.addSublayer(bangsLayer)

        // 10. Straw hat front crown dome
        let crown = UIBezierPath()
        crown.move(to: CGPoint(x: -16.5, y: -23.5))
        crown.addCurve(
            to: CGPoint(x: 16.5, y: -23.5),
            controlPoint1: CGPoint(x: -15.5, y: -39),
            controlPoint2: CGPoint(x: 15.5, y: -39)
        )
        crown.close()
        hatCrownLayer.path = crown.cgPath
        hatCrownLayer.fillColor = strawBase
        hatCrownLayer.strokeColor = strawOutline
        hatCrownLayer.lineWidth = 1.2
        hatCrownLayer.transform = CATransform3DMakeRotation(-0.07, 0, 0, 1)
        bodyGroup.addSublayer(hatCrownLayer)

        // Iconic red ribbon band around crown
        let ribbon = UIBezierPath(roundedRect: CGRect(x: -16.8, y: -26.2, width: 33.6, height: 4.2), cornerRadius: 1.6)
        hatRibbonLayer.path = ribbon.cgPath
        hatRibbonLayer.fillColor = vestRed
        hatRibbonLayer.strokeColor = vestOutline
        hatRibbonLayer.lineWidth = 0.8
        hatRibbonLayer.transform = CATransform3DMakeRotation(-0.07, 0, 0, 1)
        bodyGroup.addSublayer(hatRibbonLayer)

        rootLayer.addSublayer(bodyGroup)

        // 11. Rubber-stretching arm layers (drawn above keys, strictly non-interactive)
        armOutlineLayer.fillColor = UIColor.clear.cgColor
        armOutlineLayer.strokeColor = skinOutline
        armOutlineLayer.lineWidth = 11.6
        armOutlineLayer.lineCap = .round
        armOutlineLayer.opacity = 0
        rootLayer.addSublayer(armOutlineLayer)

        armFillLayer.fillColor = UIColor.clear.cgColor
        armFillLayer.strokeColor = skin
        armFillLayer.lineWidth = 8.8
        armFillLayer.lineCap = .round
        armFillLayer.opacity = 0
        rootLayer.addSublayer(armFillLayer)

        // 12. Directional clenched cartoon fist (knuckles lead along +X in local space)
        let fistPath = UIBezierPath(roundedRect: CGRect(x: -9, y: -8.5, width: 20, height: 17), cornerRadius: 7.2)
        fistPalmLayer.path = fistPath.cgPath
        fistPalmLayer.fillColor = skin
        fistPalmLayer.strokeColor = skinOutline
        fistPalmLayer.lineWidth = 1.4
        fistGroup.addSublayer(fistPalmLayer)

        let knuckles = UIBezierPath()
        // Finger divider lines at leading knuckle side (+X)
        knuckles.move(to: CGPoint(x: 3.5, y: -7.5)); knuckles.addLine(to: CGPoint(x: 3.5, y: 7.5))
        knuckles.move(to: CGPoint(x: 3.5, y: -3.2)); knuckles.addLine(to: CGPoint(x: 10.2, y: -3.2))
        knuckles.move(to: CGPoint(x: 3.5, y: 0.2)); knuckles.addLine(to: CGPoint(x: 10.6, y: 0.2))
        knuckles.move(to: CGPoint(x: 3.5, y: 3.6)); knuckles.addLine(to: CGPoint(x: 10.0, y: 3.6))
        // Tucked thumb silhouette
        knuckles.move(to: CGPoint(x: -3.0, y: 6.5)); knuckles.addQuadCurve(to: CGPoint(x: 4.5, y: 5.5), controlPoint: CGPoint(x: 1.0, y: 2.0))
        fistKnucklesLayer.path = knuckles.cgPath
        fistKnucklesLayer.strokeColor = skinOutline
        fistKnucklesLayer.fillColor = UIColor.clear.cgColor
        fistKnucklesLayer.lineWidth = 1.2
        fistKnucklesLayer.lineCap = .round
        fistGroup.addSublayer(fistKnucklesLayer)

        fistGroup.opacity = 0
        rootLayer.addSublayer(fistGroup)
    }

    public func layoutMascot(in overlayBounds: CGRect, stripHeight: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rootLayer.frame = overlayBounds
        stampPool.layout(in: overlayBounds)

        guard stripHeight >= 28 else {
            bodyGroup.opacity = 0
            hideRubberArmImmediately()
            CATransaction.commit()
            return
        }

        bodyGroup.opacity = 1
        scaleFactor = min(1.06, max(0.68, stripHeight / 50.0))
        let x = min(overlayBounds.width - 52 * scaleFactor, max(overlayBounds.width * 0.78, overlayBounds.width - 68))
        let y = stripHeight - 11 * scaleFactor
        anchorPointInOverlay = CGPoint(x: x, y: y)
        shoulderPointInOverlay = CGPoint(x: x - 11 * scaleFactor, y: y + 4 * scaleFactor)

        bodyGroup.transform = CATransform3DMakeScale(scaleFactor, scaleFactor, 1)
        bodyGroup.position = anchorPointInOverlay
        CATransaction.commit()
    }

    public func setIdleRunning(_ running: Bool, reduceMotion: Bool) {
        bodyGroup.removeAnimation(forKey: "idleBob")
        guard running, !reduceMotion else {
            return
        }

        let bob = CABasicAnimation(keyPath: "position.y")
        bob.fromValue = anchorPointInOverlay.y
        bob.toValue = anchorPointInOverlay.y - 2.2
        bob.duration = 1.5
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
        fistGroup.removeAllAnimations()
        bodyGroup.removeAnimation(forKey: "bodyRecoil")
        leftPupilLayer.removeAnimation(forKey: "pupilLook")
        rightPupilLayer.removeAnimation(forKey: "pupilLook")

        let start = shoulderPointInOverlay
        let dx = targetPoint.x - start.x
        let dy = targetPoint.y - start.y
        let angle = atan2(dy, dx)

        // Subtle Gomu-style arc so the punch feels dynamic and elastic.
        let control = CGPoint(
            x: start.x * 0.52 + targetPoint.x * 0.48,
            y: min(start.y, targetPoint.y) + abs(dy) * 0.12
        )
        let armPath = UIBezierPath()
        armPath.move(to: start)
        armPath.addQuadCurve(to: targetPoint, controlPoint: control)

        let armWidth: CGFloat = event.kind == .spaceKey ? 9.8 : 8.2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        armOutlineLayer.path = armPath.cgPath
        armFillLayer.path = armPath.cgPath
        armOutlineLayer.lineWidth = armWidth + 3.0
        armFillLayer.lineWidth = armWidth
        armOutlineLayer.strokeStart = 0
        armFillLayer.strokeStart = 0
        armOutlineLayer.strokeEnd = 1
        armFillLayer.strokeEnd = 1
        armOutlineLayer.opacity = 0.96
        armFillLayer.opacity = 0.98
        fistGroup.position = targetPoint
        fistGroup.transform = CATransform3DMakeRotation(angle, 0, 0, 1)
        fistGroup.opacity = 0.99
        restLeftArmLayer.opacity = 0.2
        CATransaction.commit()

        let extend = CABasicAnimation(keyPath: "strokeEnd")
        extend.fromValue = 0.0
        extend.toValue = 1.0
        extend.duration = 0.065
        extend.timingFunction = CAMediaTimingFunction(name: .easeOut)
        armOutlineLayer.add(extend, forKey: "extend")
        armFillLayer.add(extend, forKey: "extend")

        let fistPop = CAKeyframeAnimation(keyPath: "transform.scale")
        fistPop.values = [0.68, 1.22, 1.0]
        fistPop.keyTimes = [0.0, 0.5, 1.0]
        fistPop.duration = 0.11
        fistGroup.add(fistPop, forKey: "fistPop")

        // Subtle body lean and pupil glance toward the target key.
        let tilt: CGFloat = targetPoint.x < anchorPointInOverlay.x ? -0.10 : 0.08
        let recoil = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        recoil.values = [0.0, tilt, 0.0]
        recoil.keyTimes = [0.0, 0.28, 1.0]
        recoil.duration = 0.21
        bodyGroup.add(recoil, forKey: "bodyRecoil")

        let glanceX = max(-1.6, min(1.6, (targetPoint.x - anchorPointInOverlay.x) / 140.0))
        let glanceY = max(-0.6, min(1.2, (targetPoint.y - anchorPointInOverlay.y) / 150.0))
        let look = CAKeyframeAnimation(keyPath: "transform.translation")
        look.values = [CGSize.zero, CGSize(width: glanceX, height: glanceY), CGSize.zero]
        look.keyTimes = [0.0, 0.25, 1.0]
        look.duration = 0.28
        leftPupilLayer.add(look, forKey: "pupilLook")
        rightPupilLayer.add(look, forKey: "pupilLook")

        stampPool.emit(at: targetPoint, reduceMotion: false, scale: event.kind == .spaceKey ? 1.08 : 0.95)
        triggerImpactRing(at: targetPoint, duration: 0.22, maxScale: 1.32)

        retractTimer = Timer.scheduledTimer(withTimeInterval: 0.10, repeats: false) { [weak self] _ in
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
        fistGroup.removeAllAnimations()
        leftPupilLayer.removeAllAnimations()
        rightPupilLayer.removeAllAnimations()
        impactRingLayer.removeAllAnimations()
        hideRubberArmImmediately()
    }

    public func updateAppearance(isDark: Bool) {
        stampPool.updateAppearance(isDark: isDark)
        let outline = isDark ? UIColor(hex: 0x3D2618).cgColor : UIColor(hex: 0x5A3B28).cgColor
        faceLayer.strokeColor = outline
        armOutlineLayer.strokeColor = outline
        fistPalmLayer.strokeColor = outline
    }

    // MARK: - Private Helpers

    private func animateRetract() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        armOutlineLayer.opacity = 0.0
        armFillLayer.opacity = 0.0
        fistGroup.opacity = 0.0
        restLeftArmLayer.opacity = 1.0
        CATransaction.commit()

        let retract = CABasicAnimation(keyPath: "strokeEnd")
        retract.fromValue = 1.0
        retract.toValue = 0.0
        retract.duration = 0.13
        retract.timingFunction = CAMediaTimingFunction(name: .easeIn)

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.96
        fade.toValue = 0.0
        fade.duration = 0.13

        let group = CAAnimationGroup()
        group.animations = [retract, fade]
        group.duration = 0.13
        armOutlineLayer.add(group, forKey: "retract")
        armFillLayer.add(group, forKey: "retract")

        let fistBack = CABasicAnimation(keyPath: "position")
        fistBack.fromValue = fistGroup.position
        fistBack.toValue = shoulderPointInOverlay
        fistBack.duration = 0.13
        fistBack.timingFunction = CAMediaTimingFunction(name: .easeIn)

        let fistFade = CABasicAnimation(keyPath: "opacity")
        fistFade.fromValue = 0.99
        fistFade.toValue = 0.0
        fistFade.duration = 0.11

        let fistAnimGroup = CAAnimationGroup()
        fistAnimGroup.animations = [fistBack, fistFade]
        fistAnimGroup.duration = 0.13
        fistGroup.add(fistAnimGroup, forKey: "fistRetract")
    }

    private func hideRubberArmImmediately() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        armOutlineLayer.opacity = 0
        armFillLayer.opacity = 0
        fistGroup.opacity = 0
        impactRingLayer.opacity = 0
        restLeftArmLayer.opacity = 1.0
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
