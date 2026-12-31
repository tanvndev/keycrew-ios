import UIKit
import KeyCrewCore

/// Original vector mascot: "Mực" — charcoal-black cat wearing a teal scarf,
/// golden eyes, pink inner ears, cream whiskers, blinking eyelids, wagging tail,
/// and paws that rest on the keyboard rim and reach left/right toward tapped keys.
public final class MucCatMascotLayer: MascotLayerProtocol {
    public let profileID = CharacterCatalog.mucID
    public let rootLayer = CALayer()

    private let catGroup = CALayer()
    private let tailLayer = CAShapeLayer()
    private let bodyLayer = CAShapeLayer()
    private let scarfBackLayer = CAShapeLayer()
    private let headLayer = CAShapeLayer()
    private let leftEarInnerLayer = CAShapeLayer()
    private let rightEarInnerLayer = CAShapeLayer()
    private let leftEyeLayer = CAShapeLayer()
    private let rightEyeLayer = CAShapeLayer()
    private let leftPupilLayer = CAShapeLayer()
    private let rightPupilLayer = CAShapeLayer()
    private let leftShineLayer = CAShapeLayer()
    private let rightShineLayer = CAShapeLayer()
    private let leftEyelidLayer = CAShapeLayer()
    private let rightEyelidLayer = CAShapeLayer()
    private let noseLayer = CAShapeLayer()
    private let mouthLayer = CAShapeLayer()
    private let whiskersLayer = CAShapeLayer()
    private let scarfFrontLayer = CAShapeLayer()
    private let leftPawLayer = CAShapeLayer()
    private let rightPawLayer = CAShapeLayer()
    private let leftToeLayer = CAShapeLayer()
    private let rightToeLayer = CAShapeLayer()
    private let rippleLayer = CAShapeLayer()
    private let stampPool = TapStampPool(style: .catPaw)

    private var anchorPointInOverlay: CGPoint = .zero
    private var leftPawRestCenter: CGPoint = .zero
    private var rightPawRestCenter: CGPoint = .zero
    private var scaleFactor: CGFloat = 1.0

    public init() {
        rootLayer.masksToBounds = true
        buildLayers()
    }

    private func buildLayers() {
        rootLayer.addSublayer(stampPool.containerLayer)
        let furColor = UIColor(hex: 0x2F2D34).cgColor
        let furOutline = UIColor(hex: 0x1D1B21).cgColor
        let pinkColor = UIColor(hex: 0xE59595).cgColor
        let eyeGold = UIColor(hex: 0xF4B829).cgColor
        let pupilColor = UIColor(hex: 0x1A181E).cgColor
        let whiskerColor = UIColor(hex: 0xF2E7CF).cgColor
        let tealColor = UIColor(hex: 0x0F9D9B).cgColor
        let tealHighlight = UIColor(hex: 0x14B8A6).cgColor

        // Subtle impact ripple drawn at key touch center (reused layer, no allocation per tap).
        rippleLayer.fillColor = UIColor.clear.cgColor
        rippleLayer.strokeColor = UIColor(hex: 0x14B8A6, alpha: 0.7).cgColor
        rippleLayer.lineWidth = 2.5
        rippleLayer.opacity = 0
        rippleLayer.path = UIBezierPath(ovalIn: CGRect(x: -14, y: -14, width: 28, height: 28)).cgPath
        rootLayer.addSublayer(rippleLayer)

        // Tail behind body
        tailLayer.fillColor = UIColor.clear.cgColor
        tailLayer.strokeColor = furColor
        tailLayer.lineWidth = 7.5
        tailLayer.lineCap = .round
        let tailPath = UIBezierPath()
        tailPath.move(to: CGPoint(x: 0, y: 0))
        tailPath.addCurve(
            to: CGPoint(x: 16, y: -26),
            controlPoint1: CGPoint(x: 14, y: -2),
            controlPoint2: CGPoint(x: 22, y: -14)
        )
        tailLayer.path = tailPath.cgPath
        tailLayer.anchorPoint = CGPoint(x: 0.1, y: 0.9)
        catGroup.addSublayer(tailLayer)

        // Body shoulders
        bodyLayer.fillColor = furColor
        bodyLayer.strokeColor = furOutline
        bodyLayer.lineWidth = 1.2
        bodyLayer.path = UIBezierPath(roundedRect: CGRect(x: -19, y: -2, width: 38, height: 20), cornerRadius: 10).cgPath
        catGroup.addSublayer(bodyLayer)

        // Scarf tail waving to the left
        scarfBackLayer.fillColor = tealHighlight
        scarfBackLayer.strokeColor = tealColor
        scarfBackLayer.lineWidth = 1.0
        let scarfTail = UIBezierPath()
        scarfTail.move(to: CGPoint(x: -10, y: 3))
        scarfTail.addQuadCurve(to: CGPoint(x: -24, y: 11), controlPoint: CGPoint(x: -19, y: 2))
        scarfTail.addLine(to: CGPoint(x: -21, y: 16))
        scarfTail.addQuadCurve(to: CGPoint(x: -8, y: 7), controlPoint: CGPoint(x: -15, y: 12))
        scarfTail.close()
        scarfBackLayer.path = scarfTail.cgPath
        catGroup.addSublayer(scarfBackLayer)

        // Head with cute ears
        let headPath = UIBezierPath()
        headPath.move(to: CGPoint(x: -18, y: -10))
        headPath.addLine(to: CGPoint(x: -16, y: -31))
        headPath.addQuadCurve(to: CGPoint(x: -7, y: -24), controlPoint: CGPoint(x: -12, y: -30))
        headPath.addQuadCurve(to: CGPoint(x: 7, y: -24), controlPoint: CGPoint(x: 0, y: -26))
        headPath.addQuadCurve(to: CGPoint(x: 16, y: -31), controlPoint: CGPoint(x: 12, y: -30))
        headPath.addLine(to: CGPoint(x: 18, y: -10))
        headPath.addCurve(
            to: CGPoint(x: -18, y: -10),
            controlPoint1: CGPoint(x: 18, y: 6),
            controlPoint2: CGPoint(x: -18, y: 6)
        )
        headPath.close()
        headLayer.path = headPath.cgPath
        headLayer.fillColor = furColor
        headLayer.strokeColor = furOutline
        headLayer.lineWidth = 1.2
        catGroup.addSublayer(headLayer)

        // Inner pink ears
        let leftInner = UIBezierPath()
        leftInner.move(to: CGPoint(x: -14.5, y: -19))
        leftInner.addLine(to: CGPoint(x: -13.8, y: -27))
        leftInner.addLine(to: CGPoint(x: -8.5, y: -22.5))
        leftInner.close()
        leftEarInnerLayer.path = leftInner.cgPath
        leftEarInnerLayer.fillColor = pinkColor
        catGroup.addSublayer(leftEarInnerLayer)

        let rightInner = UIBezierPath()
        rightInner.move(to: CGPoint(x: 14.5, y: -19))
        rightInner.addLine(to: CGPoint(x: 13.8, y: -27))
        rightInner.addLine(to: CGPoint(x: 8.5, y: -22.5))
        rightInner.close()
        rightEarInnerLayer.path = rightInner.cgPath
        rightEarInnerLayer.fillColor = pinkColor
        catGroup.addSublayer(rightEarInnerLayer)

        // Golden eyes
        leftEyeLayer.path = UIBezierPath(ovalIn: CGRect(x: -11.5, y: -16.5, width: 8.5, height: 8.0)).cgPath
        leftEyeLayer.fillColor = eyeGold
        catGroup.addSublayer(leftEyeLayer)

        rightEyeLayer.path = UIBezierPath(ovalIn: CGRect(x: 3.0, y: -16.5, width: 8.5, height: 8.0)).cgPath
        rightEyeLayer.fillColor = eyeGold
        catGroup.addSublayer(rightEyeLayer)

        // Pupils
        leftPupilLayer.path = UIBezierPath(ovalIn: CGRect(x: -9.0, y: -15.0, width: 4.5, height: 5.2)).cgPath
        leftPupilLayer.fillColor = pupilColor
        catGroup.addSublayer(leftPupilLayer)

        rightPupilLayer.path = UIBezierPath(ovalIn: CGRect(x: 4.5, y: -15.0, width: 4.5, height: 5.2)).cgPath
        rightPupilLayer.fillColor = pupilColor
        catGroup.addSublayer(rightPupilLayer)

        // Eye highlights
        leftShineLayer.path = UIBezierPath(ovalIn: CGRect(x: -8.2, y: -14.5, width: 2.0, height: 2.0)).cgPath
        leftShineLayer.fillColor = UIColor.white.cgColor
        catGroup.addSublayer(leftShineLayer)

        rightShineLayer.path = UIBezierPath(ovalIn: CGRect(x: 5.3, y: -14.5, width: 2.0, height: 2.0)).cgPath
        rightShineLayer.fillColor = UIColor.white.cgColor
        catGroup.addSublayer(rightShineLayer)

        // Blink eyelids
        leftEyelidLayer.path = UIBezierPath(roundedRect: CGRect(x: -12.0, y: -17.0, width: 9.5, height: 9.0), cornerRadius: 4).cgPath
        leftEyelidLayer.fillColor = furColor
        leftEyelidLayer.opacity = 0
        catGroup.addSublayer(leftEyelidLayer)

        rightEyelidLayer.path = UIBezierPath(roundedRect: CGRect(x: 2.5, y: -17.0, width: 9.5, height: 9.0), cornerRadius: 4).cgPath
        rightEyelidLayer.fillColor = furColor
        rightEyelidLayer.opacity = 0
        catGroup.addSublayer(rightEyelidLayer)

        // Nose & smile
        let nosePath = UIBezierPath()
        nosePath.move(to: CGPoint(x: -2.0, y: -8.8))
        nosePath.addLine(to: CGPoint(x: 2.0, y: -8.8))
        nosePath.addLine(to: CGPoint(x: 0, y: -6.3))
        nosePath.close()
        noseLayer.path = nosePath.cgPath
        noseLayer.fillColor = pinkColor
        catGroup.addSublayer(noseLayer)

        let mouthPath = UIBezierPath()
        mouthPath.move(to: CGPoint(x: -4.2, y: -4.8))
        mouthPath.addQuadCurve(to: CGPoint(x: 0, y: -6.0), controlPoint: CGPoint(x: -2.2, y: -2.8))
        mouthPath.addQuadCurve(to: CGPoint(x: 4.2, y: -4.8), controlPoint: CGPoint(x: 2.2, y: -2.8))
        mouthLayer.path = mouthPath.cgPath
        mouthLayer.strokeColor = pinkColor
        mouthLayer.fillColor = UIColor.clear.cgColor
        mouthLayer.lineWidth = 1.2
        mouthLayer.lineCap = .round
        catGroup.addSublayer(mouthLayer)

        // Whiskers
        let wPath = UIBezierPath()
        wPath.move(to: CGPoint(x: -13, y: -8.2)); wPath.addLine(to: CGPoint(x: -23, y: -9.8))
        wPath.move(to: CGPoint(x: -13, y: -5.8)); wPath.addLine(to: CGPoint(x: -23, y: -5.0))
        wPath.move(to: CGPoint(x: 13, y: -8.2)); wPath.addLine(to: CGPoint(x: 23, y: -9.8))
        wPath.move(to: CGPoint(x: 13, y: -5.8)); wPath.addLine(to: CGPoint(x: 23, y: -5.0))
        whiskersLayer.path = wPath.cgPath
        whiskersLayer.strokeColor = whiskerColor
        whiskersLayer.lineWidth = 1.2
        whiskersLayer.lineCap = .round
        catGroup.addSublayer(whiskersLayer)

        // Teal scarf band
        scarfFrontLayer.path = UIBezierPath(roundedRect: CGRect(x: -17, y: -0.8, width: 34, height: 7.2), cornerRadius: 3.6).cgPath
        scarfFrontLayer.fillColor = tealColor
        scarfFrontLayer.strokeColor = tealHighlight
        scarfFrontLayer.lineWidth = 0.8
        catGroup.addSublayer(scarfFrontLayer)

        rootLayer.addSublayer(catGroup)

        // Paws live in rootLayer so they can reach cleanly down over the keyboard rim.
        configurePaw(leftPawLayer, toeLayer: leftToeLayer, furColor: furColor, furOutline: furOutline, pinkColor: pinkColor)
        configurePaw(rightPawLayer, toeLayer: rightToeLayer, furColor: furColor, furOutline: furOutline, pinkColor: pinkColor)
        rootLayer.addSublayer(leftPawLayer)
        rootLayer.addSublayer(rightPawLayer)
    }

    private func configurePaw(
        _ paw: CAShapeLayer,
        toeLayer: CAShapeLayer,
        furColor: CGColor,
        furOutline: CGColor,
        pinkColor: CGColor
    ) {
        paw.path = UIBezierPath(roundedRect: CGRect(x: -8.5, y: -6.5, width: 17, height: 13), cornerRadius: 6.5).cgPath
        paw.fillColor = furColor
        paw.strokeColor = furOutline
        paw.lineWidth = 1.1

        let toes = UIBezierPath()
        toes.append(UIBezierPath(ovalIn: CGRect(x: -5.0, y: -0.5, width: 2.8, height: 2.8)))
        toes.append(UIBezierPath(ovalIn: CGRect(x: -1.4, y: 1.0, width: 2.8, height: 2.8)))
        toes.append(UIBezierPath(ovalIn: CGRect(x: 2.2, y: -0.5, width: 2.8, height: 2.8)))
        toeLayer.path = toes.cgPath
        toeLayer.fillColor = pinkColor
        paw.addSublayer(toeLayer)
    }

    public func layoutMascot(in overlayBounds: CGRect, stripHeight: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rootLayer.frame = overlayBounds
        stampPool.layout(in: overlayBounds)

        guard stripHeight >= 28 else {
            catGroup.opacity = 0
            leftPawLayer.opacity = 0
            rightPawLayer.opacity = 0
            CATransaction.commit()
            return
        }

        catGroup.opacity = 1
        leftPawLayer.opacity = 1
        rightPawLayer.opacity = 1

        scaleFactor = min(1.08, max(0.72, stripHeight / 48.0))
        // Keep Mực perched near the right edge above keys, clear of left-side controls.
        let x = min(overlayBounds.width - 48 * scaleFactor, max(overlayBounds.width * 0.78, overlayBounds.width - 68))
        let y = stripHeight - 10 * scaleFactor
        anchorPointInOverlay = CGPoint(x: x, y: y)

        catGroup.transform = CATransform3DMakeScale(scaleFactor, scaleFactor, 1)
        catGroup.position = anchorPointInOverlay
        tailLayer.position = CGPoint(x: 15, y: 12)

        leftPawRestCenter = CGPoint(x: x - 14 * scaleFactor, y: stripHeight - 1.5 * scaleFactor)
        rightPawRestCenter = CGPoint(x: x + 14 * scaleFactor, y: stripHeight - 1.5 * scaleFactor)

        leftPawLayer.transform = CATransform3DMakeScale(scaleFactor, scaleFactor, 1)
        rightPawLayer.transform = CATransform3DMakeScale(scaleFactor, scaleFactor, 1)
        leftPawLayer.position = leftPawRestCenter
        rightPawLayer.position = rightPawRestCenter
        CATransaction.commit()
    }

    public func setIdleRunning(_ running: Bool, reduceMotion: Bool) {
        removeIdleAnimations()
        guard running, !reduceMotion else {
            return
        }

        // Gentle tail wag
        let wag = CABasicAnimation(keyPath: "transform.rotation.z")
        wag.fromValue = -0.14
        wag.toValue = 0.22
        wag.duration = 1.65
        wag.autoreverses = true
        wag.repeatCount = .infinity
        wag.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        tailLayer.add(wag, forKey: "idleTail")

        // Subtle periodic blink
        let blink = CAKeyframeAnimation(keyPath: "opacity")
        blink.values = [0, 0, 0, 1, 0, 0]
        blink.keyTimes = [0, 0.72, 0.84, 0.88, 0.92, 1.0]
        blink.duration = 4.2
        blink.repeatCount = .infinity
        leftEyelidLayer.add(blink, forKey: "idleBlink")
        rightEyelidLayer.add(blink, forKey: "idleBlink")
    }

    public func react(
        to event: MascotReactionEvent,
        targetPoint: CGPoint,
        overlayBounds: CGRect,
        reduceMotion: Bool
    ) {
        if reduceMotion {
            // Minimal, non-vestibular visual cue only.
            stampPool.emit(at: targetPoint, reduceMotion: true, scale: 0.92)
            triggerRipple(at: targetPoint, duration: 0.16, maxScale: 1.0)
            return
        }

        // Cancel in-flight reactions so rapid typing never queues up laggy motion.
        leftPawLayer.removeAnimation(forKey: "pawTap")
        rightPawLayer.removeAnimation(forKey: "pawTap")
        catGroup.removeAnimation(forKey: "headReact")
        leftPupilLayer.removeAnimation(forKey: "pupilLook")
        rightPupilLayer.removeAnimation(forKey: "pupilLook")

        let dx = targetPoint.x - anchorPointInOverlay.x
        let dy = max(8, targetPoint.y - anchorPointInOverlay.y)
        let glanceX = max(-2.2, min(2.2, dx / 120.0))
        let glanceY = max(-0.8, min(1.5, dy / 140.0))
        animatePupilGlance(x: glanceX, y: glanceY)

        switch event.kind {
        case .spaceKey:
            animatePawTap(leftPawLayer, from: leftPawRestCenter, offsetX: -6, offsetY: 16)
            animatePawTap(rightPawLayer, from: rightPawRestCenter, offsetX: 6, offsetY: 16)
            animateHeadBounce(tilt: 0.0, dropY: 3.0, duration: 0.22)
        case .deleteKey:
            animatePawTap(rightPawLayer, from: rightPawRestCenter, offsetX: 12, offsetY: 12)
            animateHeadBounce(tilt: 0.11, dropY: 2.0, duration: 0.18)
        case .returnKey:
            animateHeadBounce(tilt: -0.06, dropY: 4.0, duration: 0.24)
            animatePawTap(rightPawLayer, from: rightPawRestCenter, offsetX: 8, offsetY: 14)
        case .tapKey, .utilityKey:
            let reachLeft = dx < 0
            let chosenPaw = reachLeft ? leftPawLayer : rightPawLayer
            let rest = reachLeft ? leftPawRestCenter : rightPawRestCenter
            // Keep paw reach lively and proportional without obscuring keys too long.
            let maxReachX: CGFloat = min(92, max(28, overlayBounds.width * 0.26))
            let maxReachY: CGFloat = min(46, overlayBounds.height * 0.24)
            let clampedDX = max(-maxReachX, min(maxReachX, (targetPoint.x - rest.x) * 0.55))
            let clampedDY = max(8, min(maxReachY, (targetPoint.y - rest.y) * 0.34))
            animatePawTap(chosenPaw, from: rest, offsetX: clampedDX, offsetY: clampedDY)
            animateHeadBounce(tilt: reachLeft ? -0.07 : 0.07, dropY: 1.8, duration: 0.18)
        }

        stampPool.emit(at: targetPoint, reduceMotion: false, scale: event.kind == .spaceKey ? 1.08 : 0.95)
        triggerRipple(at: targetPoint, duration: 0.22, maxScale: 1.25)
    }

    public func stopAllAnimations() {
        removeIdleAnimations()
        stampPool.stopAll()
        leftPawLayer.removeAllAnimations()
        rightPawLayer.removeAllAnimations()
        catGroup.removeAllAnimations()
        leftPupilLayer.removeAllAnimations()
        rightPupilLayer.removeAllAnimations()
        rippleLayer.removeAllAnimations()
        rippleLayer.opacity = 0
    }

    public func updateAppearance(isDark: Bool) {
        stampPool.updateAppearance(isDark: isDark)
        let rim = isDark ? UIColor(hex: 0x111518).cgColor : UIColor(hex: 0x1D1B21).cgColor
        headLayer.strokeColor = rim
        bodyLayer.strokeColor = rim
        leftPawLayer.strokeColor = rim
        rightPawLayer.strokeColor = rim
    }

    // MARK: - Private Animation Helpers

    private func removeIdleAnimations() {
        tailLayer.removeAnimation(forKey: "idleTail")
        leftEyelidLayer.removeAnimation(forKey: "idleBlink")
        rightEyelidLayer.removeAnimation(forKey: "idleBlink")
    }

    private func animatePawTap(_ paw: CALayer, from rest: CGPoint, offsetX: CGFloat, offsetY: CGFloat) {
        let target = CGPoint(x: rest.x + offsetX, y: rest.y + offsetY)
        let anim = CAKeyframeAnimation(keyPath: "position")
        anim.values = [rest, target, rest]
        anim.keyTimes = [0.0, 0.35, 1.0]
        anim.duration = 0.22
        anim.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut)
        ]
        paw.add(anim, forKey: "pawTap")
    }

    private func animateHeadBounce(tilt: CGFloat, dropY: CGFloat, duration: CFTimeInterval) {
        let group = CAAnimationGroup()
        group.duration = duration

        let rot = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        rot.values = [0, tilt, 0]
        rot.keyTimes = [0, 0.35, 1.0]

        let move = CAKeyframeAnimation(keyPath: "position.y")
        move.values = [anchorPointInOverlay.y, anchorPointInOverlay.y + dropY, anchorPointInOverlay.y]
        move.keyTimes = [0, 0.35, 1.0]

        group.animations = [rot, move]
        group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        catGroup.add(group, forKey: "headReact")
    }

    private func animatePupilGlance(x: CGFloat, y: CGFloat) {
        let anim = CAKeyframeAnimation(keyPath: "transform.translation")
        let offset = CGSize(width: x, height: y)
        anim.values = [CGSize.zero, offset, CGSize.zero]
        anim.keyTimes = [0, 0.25, 1.0]
        anim.duration = 0.32
        leftPupilLayer.add(anim, forKey: "pupilLook")
        rightPupilLayer.add(anim, forKey: "pupilLook")
    }

    private func triggerRipple(at point: CGPoint, duration: CFTimeInterval, maxScale: CGFloat) {
        rippleLayer.removeAnimation(forKey: "keyRipple")
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rippleLayer.position = point
        CATransaction.commit()

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.6
        scale.toValue = maxScale

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.65
        fade.toValue = 0.0

        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = duration
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        rippleLayer.add(group, forKey: "keyRipple")
    }
}
