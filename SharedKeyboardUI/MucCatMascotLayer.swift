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
    private let leftArmLayer = CAShapeLayer()
    private let rightArmLayer = CAShapeLayer()
    private let rippleLayer = CAShapeLayer()
    private let stampPool = TapStampPool(style: .catPaw)
    private let sweatEffect = SweatDropsEffect()
    private let fatigueTracker = TypingFatigueTracker()
    private let comboBadge = ComboBadgeLayer()

    private var anchorPointInOverlay: CGPoint = .zero
    private var leftPawRestCenter: CGPoint = .zero
    private var rightPawRestCenter: CGPoint = .zero
    private var scaleFactor: CGFloat = 1.0
    private var returnHomeTimer: Timer?
    private var isIdleAnimationAllowed = false
    private var currentReduceMotion = false
    private var isHoldingKey = false

    public init() {
        rootLayer.masksToBounds = true
        buildLayers()
    }

    deinit {
        returnHomeTimer?.invalidate()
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

        // Blink & tired droop eyelids anchored at each eye's top edge
        let leftEyeRect = CGRect(x: -12.0, y: -17.0, width: 9.5, height: 9.0)
        let rightEyeRect = CGRect(x: 2.5, y: -17.0, width: 9.5, height: 9.0)
        MascotMotionHelpers.configureTopAnchoredEyelid(leftEyelidLayer, eyeRect: leftEyeRect, color: furColor, cornerRadius: 3.5)
        MascotMotionHelpers.configureTopAnchoredEyelid(rightEyelidLayer, eyeRect: rightEyeRect, color: furColor, cornerRadius: 3.5)
        catGroup.addSublayer(leftEyelidLayer)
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

        catGroup.addSublayer(sweatEffect.containerLayer)
        rootLayer.addSublayer(catGroup)

        // Stretchy fur arms connecting shoulders to paws when reaching far keys
        leftArmLayer.fillColor = UIColor.clear.cgColor
        leftArmLayer.strokeColor = furColor
        leftArmLayer.lineWidth = 10.5
        leftArmLayer.lineCap = .round
        leftArmLayer.opacity = 0
        rootLayer.addSublayer(leftArmLayer)

        rightArmLayer.fillColor = UIColor.clear.cgColor
        rightArmLayer.strokeColor = furColor
        rightArmLayer.lineWidth = 10.5
        rightArmLayer.lineCap = .round
        rightArmLayer.opacity = 0
        rootLayer.addSublayer(rightArmLayer)

        // Paws live in rootLayer so they can reach cleanly down over the keyboard rim.
        configurePaw(leftPawLayer, toeLayer: leftToeLayer, furColor: furColor, furOutline: furOutline, pinkColor: pinkColor)
        configurePaw(rightPawLayer, toeLayer: rightToeLayer, furColor: furColor, furOutline: furOutline, pinkColor: pinkColor)
        rootLayer.addSublayer(leftPawLayer)
        rootLayer.addSublayer(rightPawLayer)
        rootLayer.addSublayer(comboBadge.textLayer)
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
        comboBadge.layout(relativeTo: anchorPointInOverlay, scale: scaleFactor)
        CATransaction.commit()
    }

    public func setIdleRunning(_ running: Bool, reduceMotion: Bool) {
        isIdleAnimationAllowed = running
        currentReduceMotion = reduceMotion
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

        // Subtle periodic blink using top-down scale.y (works harmoniously with tired droop!)
        let blink = CAKeyframeAnimation(keyPath: "transform.scale.y")
        blink.values = [0.01, 0.01, 1.0, 0.01, 0.01]
        blink.keyTimes = [0, 0.80, 0.86, 0.92, 1.0]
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
        currentReduceMotion = reduceMotion
        let fatigue = fatigueTracker.registerTap()
        comboBadge.increment(reduceMotion: reduceMotion)
        stampPool.emit(at: targetPoint, reduceMotion: reduceMotion, scale: event.kind == .spaceKey ? 1.08 : 0.95)

        if reduceMotion {
            MascotMotionHelpers.setEyelidDroop(layers: [leftEyelidLayer, rightEyelidLayer], amount: fatigue > 0.4 ? 0.45 : 0.01)
            triggerRipple(at: targetPoint, duration: 0.16, maxScale: 1.0)
            scheduleRecovery(delay: 1.2)
            return
        }

        // Smoothly pause periodic full blink when typing fast so droopy tired eyes read clearly.
        if fatigue > 0.2 {
            leftEyelidLayer.removeAnimation(forKey: "idleBlink")
            rightEyelidLayer.removeAnimation(forKey: "idleBlink")
        }

        // Lunge body smoothly toward far keys so Mực clearly stretches to reach them!
        let lunge = MascotMotionHelpers.lungeX(
            targetX: targetPoint.x,
            homeX: anchorPointInOverlay.x,
            overlayWidth: overlayBounds.width
        )
        let currentCatPos = catGroup.presentation()?.position ?? catGroup.position
        let lungePoint = CGPoint(x: lunge.x, y: anchorPointInOverlay.y + (lunge.isFar ? 2.5 : 1.5))

        catGroup.removeAnimation(forKey: "headReact")
        let lungeMove = CABasicAnimation(keyPath: "position")
        lungeMove.fromValue = currentCatPos
        lungeMove.toValue = lungePoint
        lungeMove.duration = lunge.isFar ? 0.12 : 0.09
        lungeMove.timingFunction = CAMediaTimingFunction(name: .easeOut)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        catGroup.position = lungePoint
        CATransaction.commit()
        catGroup.add(lungeMove, forKey: "headReact")

        let leanAngle: CGFloat = max(-0.14, min(0.14, (targetPoint.x - lunge.x) / 900.0))
        let lean = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        lean.values = [0.0, leanAngle, 0.0]
        lean.keyTimes = [0.0, 0.35, 1.0]
        lean.duration = lunge.isFar ? 0.28 : 0.20
        lean.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        catGroup.add(lean, forKey: "leanReact")

        // Smooth fluid eye tracking (pupil + highlight move together!)
        let dx = targetPoint.x - lunge.x
        let dy = max(6, targetPoint.y - anchorPointInOverlay.y)
        let glanceX = max(-2.2, min(2.2, dx / 110.0))
        let glanceY = max(-0.6, min(1.8, dy / 120.0))
        MascotMotionHelpers.animateGaze(
            layers: [leftPupilLayer, rightPupilLayer, leftShineLayer, rightShineLayer],
            to: CGSize(width: glanceX, height: glanceY),
            duration: 0.15
        )

        // Tired half-closed eyelids + sweat burst when typing rapidly!
        let droopAmount: CGFloat = fatigue > 0.2 ? (0.28 + fatigue * 0.30) : 0.01
        MascotMotionHelpers.setEyelidDroop(layers: [leftEyelidLayer, rightEyelidLayer], amount: droopAmount, duration: 0.18)
        sweatEffect.emitIfTired(fatigue: fatigue, reduceMotion: false)

        // Fast typing accelerates tail wag slightly for extra charm.
        tailLayer.speed = Float(1.0 + fatigue * 1.4)

        // Compute dynamic shoulder origins based on lunged body position.
        let leftShoulder = CGPoint(x: lunge.x - 14 * scaleFactor, y: leftPawRestCenter.y)
        let rightShoulder = CGPoint(x: lunge.x + 14 * scaleFactor, y: rightPawRestCenter.y)

        switch event.kind {
        case .spaceKey:
            animateConnectedPawReach(paw: leftPawLayer, arm: leftArmLayer, from: leftShoulder, to: CGPoint(x: targetPoint.x - 14, y: targetPoint.y), isFar: lunge.isFar)
            animateConnectedPawReach(paw: rightPawLayer, arm: rightArmLayer, from: rightShoulder, to: CGPoint(x: targetPoint.x + 14, y: targetPoint.y), isFar: lunge.isFar)
        case .deleteKey:
            animateConnectedPawReach(paw: rightPawLayer, arm: rightArmLayer, from: rightShoulder, to: targetPoint, isFar: lunge.isFar)
        case .returnKey:
            animateConnectedPawReach(paw: rightPawLayer, arm: rightArmLayer, from: rightShoulder, to: targetPoint, isFar: lunge.isFar)
        case .tapKey, .utilityKey:
            let reachLeft = dx < 0
            let chosenPaw = reachLeft ? leftPawLayer : rightPawLayer
            let chosenArm = reachLeft ? leftArmLayer : rightArmLayer
            let chosenShoulder = reachLeft ? leftShoulder : rightShoulder
            animateConnectedPawReach(paw: chosenPaw, arm: chosenArm, from: chosenShoulder, to: targetPoint, isFar: lunge.isFar)
        }

        triggerRipple(at: targetPoint, duration: 0.22, maxScale: 1.25)
        scheduleRecovery(delay: fatigue > 0.35 ? 1.35 : 0.45)
    }

    public func updateHoldAction(
        active: Bool,
        targetPoint: CGPoint,
        overlayBounds: CGRect,
        reduceMotion: Bool
    ) {
        currentReduceMotion = reduceMotion
        guard active else {
            guard isHoldingKey else { return }
            isHoldingKey = false
            comboBadge.fadeOut()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            rightArmLayer.opacity = 0
            leftArmLayer.opacity = 0
            rightPawLayer.position = rightPawRestCenter
            leftPawLayer.position = leftPawRestCenter
            CATransaction.commit()
            scheduleRecovery(delay: 0.35)
            return
        }

        isHoldingKey = true
        returnHomeTimer?.invalidate()
        let fatigue = fatigueTracker.registerHoldPulse()
        comboBadge.increment(reduceMotion: reduceMotion)
        sweatEffect.emitIfTired(fatigue: max(0.55, fatigue), reduceMotion: reduceMotion)

        if reduceMotion {
            MascotMotionHelpers.setEyelidDroop(layers: [leftEyelidLayer, rightEyelidLayer], amount: 0.48, duration: 0.14)
            return
        }

        // Pin right arm & paw squarely on Backspace with tiny micro-jiggle vibration while repeating delete.
        leftEyelidLayer.removeAnimation(forKey: "idleBlink")
        rightEyelidLayer.removeAnimation(forKey: "idleBlink")
        rightArmLayer.removeAnimation(forKey: "armReach")
        rightPawLayer.removeAnimation(forKey: "pawTap")

        let shoulder = rightPawRestCenter
        let jitter: CGFloat = CGFloat((Int(CACurrentMediaTime() * 60) % 3) - 1) * 1.4
        let pinnedTarget = CGPoint(x: targetPoint.x + jitter, y: targetPoint.y + jitter * 0.6)
        let path = UIBezierPath()
        path.move(to: shoulder)
        path.addLine(to: pinnedTarget)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rightArmLayer.path = path.cgPath
        rightArmLayer.strokeStart = 0
        rightArmLayer.strokeEnd = 1
        rightArmLayer.opacity = 0.98
        rightPawLayer.position = pinnedTarget
        tailLayer.speed = 2.2
        CATransaction.commit()

        let glanceX = max(-2.2, min(2.2, (targetPoint.x - anchorPointInOverlay.x) / 100.0))
        let glanceY = max(-0.4, min(2.0, (targetPoint.y - anchorPointInOverlay.y) / 110.0))
        MascotMotionHelpers.animateGaze(
            layers: [leftPupilLayer, rightPupilLayer, leftShineLayer, rightShineLayer],
            to: CGSize(width: glanceX, height: glanceY),
            duration: 0.10
        )
        MascotMotionHelpers.setEyelidDroop(layers: [leftEyelidLayer, rightEyelidLayer], amount: max(0.45, 0.35 + fatigue * 0.25), duration: 0.12)
        _ = overlayBounds
    }

    public func stopAllAnimations() {
        isHoldingKey = false
        returnHomeTimer?.invalidate()
        returnHomeTimer = nil
        fatigueTracker.reset()
        comboBadge.reset()
        sweatEffect.stopAll()
        removeIdleAnimations()
        stampPool.stopAll()
        leftPawLayer.removeAllAnimations()
        rightPawLayer.removeAllAnimations()
        leftArmLayer.removeAllAnimations()
        rightArmLayer.removeAllAnimations()
        catGroup.removeAllAnimations()
        leftPupilLayer.removeAllAnimations()
        rightPupilLayer.removeAllAnimations()
        leftShineLayer.removeAllAnimations()
        rightShineLayer.removeAllAnimations()
        rippleLayer.removeAllAnimations()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rippleLayer.opacity = 0
        leftArmLayer.opacity = 0
        rightArmLayer.opacity = 0
        tailLayer.speed = 1.0
        catGroup.position = anchorPointInOverlay
        leftPawLayer.position = leftPawRestCenter
        rightPawLayer.position = rightPawRestCenter
        leftEyelidLayer.transform = CATransform3DMakeScale(1.0, 0.01, 1.0)
        rightEyelidLayer.transform = CATransform3DMakeScale(1.0, 0.01, 1.0)
        CATransaction.commit()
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

    private func animateConnectedPawReach(paw: CALayer, arm: CAShapeLayer, from shoulder: CGPoint, to target: CGPoint, isFar: Bool) {
        paw.removeAnimation(forKey: "pawTap")
        arm.removeAnimation(forKey: "armReach")

        let control = CGPoint(
            x: shoulder.x * 0.55 + target.x * 0.45,
            y: min(shoulder.y, target.y) + abs(target.y - shoulder.y) * 0.16
        )
        let armPath = UIBezierPath()
        armPath.move(to: shoulder)
        armPath.addQuadCurve(to: target, controlPoint: control)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        arm.path = armPath.cgPath
        arm.opacity = 0.0
        paw.position = shoulder
        CATransaction.commit()

        let duration: CFTimeInterval = isFar ? 0.26 : 0.21

        let armStroke = CAKeyframeAnimation(keyPath: "strokeEnd")
        armStroke.values = [0.0, 1.0, 0.0]
        armStroke.keyTimes = [0.0, 0.34, 1.0]

        let armFade = CAKeyframeAnimation(keyPath: "opacity")
        armFade.values = [0.95, 0.98, 0.0]
        armFade.keyTimes = [0.0, 0.42, 1.0]

        let armGroup = CAAnimationGroup()
        armGroup.animations = [armStroke, armFade]
        armGroup.duration = duration
        armGroup.timingFunction = CAMediaTimingFunction(name: .easeOut)
        arm.add(armGroup, forKey: "armReach")

        let pawAnim = CAKeyframeAnimation(keyPath: "position")
        pawAnim.values = [shoulder, target, shoulder]
        pawAnim.keyTimes = [0.0, 0.34, 1.0]
        pawAnim.duration = duration
        pawAnim.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut)
        ]
        paw.add(pawAnim, forKey: "pawTap")
    }

    private func scheduleRecovery(delay: TimeInterval) {
        returnHomeTimer?.invalidate()
        returnHomeTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            guard let self else { return }
            let homeMove = CABasicAnimation(keyPath: "position")
            homeMove.fromValue = self.catGroup.presentation()?.position ?? self.catGroup.position
            homeMove.toValue = self.anchorPointInOverlay
            homeMove.duration = 0.34
            homeMove.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            self.catGroup.position = self.anchorPointInOverlay
            self.leftPawLayer.position = self.leftPawRestCenter
            self.rightPawLayer.position = self.rightPawRestCenter
            self.tailLayer.speed = 1.0
            CATransaction.commit()
            self.catGroup.add(homeMove, forKey: "headReact")

            MascotMotionHelpers.animateGaze(
                layers: [self.leftPupilLayer, self.rightPupilLayer, self.leftShineLayer, self.rightShineLayer],
                to: .zero,
                duration: 0.28
            )
            MascotMotionHelpers.setEyelidDroop(
                layers: [self.leftEyelidLayer, self.rightEyelidLayer],
                amount: 0.01,
                duration: 0.36
            )
            if self.isIdleAnimationAllowed && !self.currentReduceMotion {
                self.setIdleRunning(true, reduceMotion: false)
            }
        }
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
