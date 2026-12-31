import UIKit
import KeyCrewCore

/// Low-latency UIKit keyboard shared between the `KeyCrewKeyboard` extension and the
/// in-app live preview. Never reads clipboard, microphone, or logs typed text.
public final class KeyCrewKeyboardView: UIView, UIInputViewAudioFeedback {
    public var enableInputClicksWhenVisible: Bool { true }

    // MARK: - Callbacks
    public var onInsertText: ((String) -> Void)?
    public var onDeleteBackward: (() -> Void)?
    public var onReturn: (() -> Void)?
    public var onMoveCursor: ((Int) -> Void)?
    public var onTrackpadStateChanged: ((Bool) -> Void)?
    public var onRequestInputModeList: ((UIView, UIEvent) -> Void)?
    public var onPreferencesChanged: ((KeyboardPreferences) -> Void)?
    public var onPreferredHeightChanged: ((CGFloat) -> Void)?

    // MARK: - Public State
    public private(set) var preferences: KeyboardPreferences
    public var needsInputModeSwitchKey: Bool = false {
        didSet {
            if oldValue != needsInputModeSwitchKey {
                setNeedsLayout()
                invalidateKeyViews()
            }
        }
    }
    public var returnKeyKind: KeyboardReturnKeyKind = .default {
        didSet {
            if oldValue != returnKeyKind {
                invalidateKeyViews()
            }
        }
    }
    public var contentType: KeyboardContentType = .default {
        didSet {
            if oldValue != contentType {
                invalidateKeyViews()
            }
        }
    }
    public var isHapticHardwareAllowed: Bool = true {
        didSet {
            feedback.isHapticHardwareAllowed = isHapticHardwareAllowed
            if oldValue != isHapticHardwareAllowed {
                themeButton.menu = buildThemeMenu()
                if isHapticHardwareAllowed && isIdleAnimationAllowed {
                    feedback.prepare()
                }
            }
        }
    }
    public var isCompactHeight: Bool = false {
        didSet {
            if oldValue != isCompactHeight {
                setNeedsLayout()
                invalidateKeyViews()
                notifyPreferredHeight()
            }
        }
    }

    public var preferredHeight: CGFloat {
        let strip = currentStripHeight
        let effectiveWidth = bounds.width > 0 ? bounds.width : 390
        let metrics = KeyboardLayoutMetrics(containerWidth: Double(effectiveWidth), isCompactHeight: isCompactHeight)
        return strip + CGFloat(metrics.totalKeyAreaHeight)
    }

    private var currentStripHeight: CGFloat {
        if preferences.isMascotStripCollapsed {
            return isCompactHeight ? 28 : 32
        }
        return isCompactHeight ? 40 : 54
    }

    // MARK: - Subviews & Rendering
    private let layoutModel = KeyboardLayoutModel()
    private let stripView = UIView()
    private let stripDivider = UIView()
    private let languageButton = UIButton(type: .system)
    private let characterButton = UIButton(type: .system)
    private let themeButton = UIButton(type: .system)
    private let animationToggleButton = UIButton(type: .system)
    private let collapseButton = UIButton(type: .system)

    private let keysContainer = UIView()
    private let keyCapsLayer = CALayer()
    private let keyLabelsLayer = CALayer()
    private let spaceLanguageTagLayer = CATextLayer()
    private let globeButton = UIButton(type: .system)
    private let keyPopupView = UIView()
    private let keyPopupLabel = UILabel()
    private let mascotOverlayView = UIView()
    private let feedback = KeyboardFeedbackController()

    private var mascotLayer: any MascotLayerProtocol
    private var currentPage: KeyboardPage = .letters
    private var shiftMode: ShiftMode = .lower
    private var placedKeys: [PlacedKey] = []
    private var keyCapLayers: [String: CALayer] = [:]
    private var keyTextLayers: [String: CATextLayer] = [:]
    private var keyIconViews: [String: UIImageView] = [:]

    // Active touch & native 65ms callout/highlight linger tracking
    private var activeTouches: [UITouch: PlacedKey] = [:]
    private var lingeringPressedKeyID: String?
    private var keyHighlightLingerTimer: Timer?
    private var popupTouchDownTime: TimeInterval = 0
    private var popupHideTimer: Timer?
    private let minimumPressVisualDuration: TimeInterval = 0.065
    private var lastShiftTapTime: TimeInterval = 0
    private var backspaceHoldTimer: Timer?
    private var backspaceRepeatTimer: Timer?
    private var activeBackspaceKey: PlacedKey?

    // Spacebar cursor drag tracking
    private var spaceTouch: UITouch?
    private var spaceHoldTimer: Timer?
    private var isSpaceCursorMode = false
    private var lastSpaceDragX: CGFloat = 0
    private var spaceDragRemainder: CGFloat = 0

    private var isIdleAnimationAllowed = false
    private var lastReportedHeight: CGFloat = 0

    // MARK: - Init
    public init(preferences: KeyboardPreferences = .init()) {
        self.preferences = preferences
        self.mascotLayer = MascotRegistry.makeMascot(for: preferences.selectedCharacterID)
        super.init(frame: .zero)
        setupHierarchy()
        applyThemeAndControls()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        stopAllTimersAndAnimations()
    }

    // MARK: - Lifecycle Hooks
    public func startActiveState() {
        isIdleAnimationAllowed = true
        feedback.prepare()
        refreshIdleAnimation()
    }

    public func stopAllTimersAndAnimations() {
        isIdleAnimationAllowed = false
        popupHideTimer?.invalidate()
        popupHideTimer = nil
        keyHighlightLingerTimer?.invalidate()
        keyHighlightLingerTimer = nil
        lingeringPressedKeyID = nil
        keyPopupView.isHidden = true
        if isSpaceCursorMode {
            isSpaceCursorMode = false
            onTrackpadStateChanged?(false)
        }
        setTrackpadBlankMode(false, animated: false)
        invalidateBackspaceTimers()
        invalidateSpaceTimer()
        mascotLayer.stopAllAnimations()
    }

    public func updatePreferences(_ newPreferences: KeyboardPreferences, notify: Bool = false) {
        let characterChanged = newPreferences.selectedCharacterID != preferences.selectedCharacterID
        let collapsedChanged = newPreferences.isMascotStripCollapsed != preferences.isMascotStripCollapsed
        preferences = newPreferences

        if characterChanged {
            mascotLayer.stopAllAnimations()
            mascotLayer.rootLayer.removeFromSuperlayer()
            mascotLayer = MascotRegistry.makeMascot(for: preferences.selectedCharacterID)
            mascotOverlayView.layer.addSublayer(mascotLayer.rootLayer)
            mascotLayer.layoutMascot(in: mascotOverlayView.bounds, stripHeight: currentStripHeight)
        }

        applyThemeAndControls()
        refreshIdleAnimation()
        if collapsedChanged {
            setNeedsLayout()
            notifyPreferredHeight()
        }
        if notify {
            onPreferencesChanged?(preferences)
        }
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle {
            applyThemeAndControls()
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        let height = bounds.height
        guard width > 0, height > 0 else { return }

        let stripHeight = currentStripHeight
        stripView.frame = CGRect(x: 0, y: 0, width: width, height: stripHeight)
        stripDivider.frame = CGRect(x: 0, y: stripHeight - 0.5, width: width, height: 0.5)
        layoutStripButtons(width: width, stripHeight: stripHeight)

        let keysAreaHeight = max(0, height - stripHeight)
        keysContainer.frame = CGRect(x: 0, y: stripHeight, width: width, height: keysAreaHeight)
        keyCapsLayer.frame = keysContainer.bounds
        keyLabelsLayer.frame = keysContainer.bounds

        // Overlay covers the full keyboard bounds but never intercepts touches or escapes bounds.
        mascotOverlayView.frame = bounds
        mascotLayer.layoutMascot(in: mascotOverlayView.bounds, stripHeight: stripHeight)
        if isIdleAnimationAllowed {
            refreshIdleAnimation()
        }

        rebuildKeysLayout(containerWidth: Double(width))
        notifyPreferredHeight()
    }

    // MARK: - Setup
    private func setupHierarchy() {
        isMultipleTouchEnabled = true
        clipsToBounds = true

        // Top mascot & quick-control strip
        stripView.clipsToBounds = false
        addSubview(stripView)
        stripView.addSubview(stripDivider)

        configurePillButton(languageButton, title: preferences.language.shortLabel)
        languageButton.addTarget(self, action: #selector(handleLanguageTap), for: .touchUpInside)
        stripView.addSubview(languageButton)

        configurePillButton(characterButton, title: CharacterCatalog.profile(for: preferences.selectedCharacterID).name)
        characterButton.addTarget(self, action: #selector(handleCharacterTap), for: .touchUpInside)
        stripView.addSubview(characterButton)

        configureIconButton(themeButton, symbol: "paintpalette", accessibility: "Đổi giao diện bàn phím")
        themeButton.showsMenuAsPrimaryAction = true
        themeButton.menu = buildThemeMenu()
        stripView.addSubview(themeButton)

        configureIconButton(animationToggleButton, symbol: "sparkles", accessibility: "Bật hoặc tắt hoạt ảnh nhân vật")
        animationToggleButton.addTarget(self, action: #selector(handleAnimationToggle), for: .touchUpInside)
        stripView.addSubview(animationToggleButton)

        configureIconButton(collapseButton, symbol: "chevron.down", accessibility: "Thu gọn dải nhân vật")
        collapseButton.addTarget(self, action: #selector(handleCollapseToggle), for: .touchUpInside)
        stripView.addSubview(collapseButton)

        // Key surface container (direct multi-touch tracking) with deterministic z-order
        keysContainer.isMultipleTouchEnabled = true
        keysContainer.isUserInteractionEnabled = false
        keysContainer.layer.addSublayer(keyCapsLayer)
        keysContainer.layer.addSublayer(keyLabelsLayer)
        spaceLanguageTagLayer.alignmentMode = .right
        spaceLanguageTagLayer.font = UIFont.systemFont(ofSize: 10.5, weight: .medium)
        spaceLanguageTagLayer.fontSize = 10.5
        keysContainer.layer.addSublayer(spaceLanguageTagLayer)
        addSubview(keysContainer)

        // Real UIButton ONLY for system globe switcher so UIInputViewController.handleInputModeList receives genuine UIEvent.
        globeButton.backgroundColor = .clear
        globeButton.setImage(UIImage(systemName: "globe"), for: .normal)
        globeButton.accessibilityLabel = "Chuyển bàn phím"
        globeButton.addTarget(self, action: #selector(handleGlobeEvent(_:event:)), for: .allTouchEvents)
        addSubview(globeButton)

        // Mascot animation overlay (strictly non-interactive & clipped to extension bounds)
        mascotOverlayView.isUserInteractionEnabled = false
        mascotOverlayView.clipsToBounds = true
        mascotOverlayView.layer.addSublayer(mascotLayer.rootLayer)
        addSubview(mascotOverlayView)

        // Native iOS 26 key callout balloon on very top so mascots/paw prints never cover it
        keyPopupView.isUserInteractionEnabled = false
        keyPopupView.isHidden = true
        keyPopupView.layer.cornerRadius = 10.5
        keyPopupView.layer.cornerCurve = .continuous
        keyPopupView.layer.borderWidth = 0.5
        keyPopupView.layer.shadowColor = UIColor.black.cgColor
        keyPopupView.layer.shadowOpacity = 0.16
        keyPopupView.layer.shadowRadius = 7.5
        keyPopupView.layer.shadowOffset = CGSize(width: 0, height: 3)
        keyPopupLabel.textAlignment = .center
        keyPopupLabel.font = .systemFont(ofSize: 32, weight: .regular)
        keyPopupView.addSubview(keyPopupLabel)
        addSubview(keyPopupView)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleReduceMotionChanged),
            name: UIAccessibility.reduceMotionStatusDidChangeNotification,
            object: nil
        )
    }

    private func configurePillButton(_ button: UIButton, title: String) {
        var config = UIButton.Configuration.plain()
        config.title = title
        config.contentInsets = NSDirectionalEdgeInsets(top: 3, leading: 9, bottom: 3, trailing: 9)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 12.5, weight: .semibold)
            return outgoing
        }
        button.configuration = config
        button.layer.cornerRadius = 12
        button.layer.borderWidth = 0.8
        button.clipsToBounds = true
    }

    private func updatePillButton(_ button: UIButton, title: String, background: UIColor, foreground: UIColor, border: UIColor) {
        var config = button.configuration ?? UIButton.Configuration.plain()
        config.title = title
        config.baseForegroundColor = foreground
        config.contentInsets = NSDirectionalEdgeInsets(top: 3, leading: 9, bottom: 3, trailing: 9)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 12.5, weight: .semibold)
            return outgoing
        }
        button.configuration = config
        button.backgroundColor = background
        button.layer.borderColor = border.cgColor
    }

    private func configureIconButton(_ button: UIButton, symbol: String, accessibility: String) {
        let config = UIImage.SymbolConfiguration(pointSize: 13.5, weight: .medium)
        button.setImage(UIImage(systemName: symbol, withConfiguration: config), for: .normal)
        button.layer.cornerRadius = 12
        button.accessibilityLabel = accessibility
    }

    private func layoutStripButtons(width: CGFloat, stripHeight: CGFloat) {
        let btnHeight: CGFloat = min(26, stripHeight - 6)
        let y = (stripHeight - btnHeight) * 0.5
        let spacing: CGFloat = 6
        var cursorX: CGFloat = 8

        let langSize = max(36, languageButton.intrinsicContentSize.width + 2)
        languageButton.frame = CGRect(x: cursorX, y: y, width: langSize, height: btnHeight)
        cursorX += langSize + spacing

        let charSize = min(84, max(54, characterButton.intrinsicContentSize.width + 2))
        characterButton.frame = CGRect(x: cursorX, y: y, width: charSize, height: btnHeight)
        cursorX += charSize + spacing

        let iconW: CGFloat = 28
        themeButton.frame = CGRect(x: cursorX, y: y, width: iconW, height: btnHeight)
        cursorX += iconW + 4

        animationToggleButton.frame = CGRect(x: cursorX, y: y, width: iconW, height: btnHeight)
        cursorX += iconW + 4

        // Place collapse button on far left when expanded? Actually keep cleanly next to icon cluster so mascot stays unobstructed on the right!
        collapseButton.frame = CGRect(x: cursorX, y: y, width: iconW, height: btnHeight)

        // When collapsed, align collapse chevron right edge neatly if strip is tight.
        if preferences.isMascotStripCollapsed {
            collapseButton.frame = CGRect(x: width - iconW - 8, y: y, width: iconW, height: btnHeight)
        }
    }

    private func buildThemeMenu() -> UIMenu {
        let hapticTitle = isHapticHardwareAllowed
            ? "Rung khi gõ phím"
            : "Rung khi gõ (cần bật Truy cập đầy đủ)"
        let hapticAction = UIAction(
            title: hapticTitle,
            image: UIImage(systemName: preferences.hapticsEnabled ? "iphone.radiowaves.left.and.right" : "iphone.slash"),
            state: preferences.hapticsEnabled ? .on : .off
        ) { [weak self] _ in
            guard let self else { return }
            var next = self.preferences
            next.hapticsEnabled.toggle()
            self.updatePreferences(next, notify: true)
            if next.hapticsEnabled {
                self.feedback.prepare()
                self.feedback.keyDown(isFunctionKey: false, hapticsEnabled: true)
            }
        }
        let feedbackSection = UIMenu(title: "", options: .displayInline, children: [hapticAction])

        let themeActions = KeyboardThemeID.allCases.map { theme in
            UIAction(
                title: theme.displayName,
                state: preferences.themeID == theme ? .on : .off
            ) { [weak self] _ in
                guard let self else { return }
                var next = self.preferences
                next.themeID = theme
                self.updatePreferences(next, notify: true)
            }
        }
        let themeSection = UIMenu(title: "Giao diện", options: .displayInline, children: themeActions)
        return UIMenu(title: "Tùy chọn bàn phím", children: [feedbackSection, themeSection])
    }

    // MARK: - Appearance & Rendering
    private var currentPalette: KeyboardPalette {
        let isDark = traitCollection.userInterfaceStyle == .dark
        return preferences.themeID.palette(isDark: isDark)
    }

    private func applyThemeAndControls() {
        let palette = currentPalette
        let isDark = traitCollection.userInterfaceStyle == .dark
        let accent = UIColor(token: palette.accent)
        let secondary = UIColor(token: palette.secondaryText)
        let keyText = UIColor(token: palette.keyText)
        let pillBg = UIColor(token: palette.keySurface)
        let border = UIColor(token: palette.border)

        backgroundColor = UIColor(token: palette.background)
        stripView.backgroundColor = UIColor(token: palette.stripBackground)
        stripDivider.backgroundColor = border

        // VI / EN pill
        languageButton.accessibilityLabel = preferences.language.accessibilityLabel
        if preferences.language == .vietnamese {
            updatePillButton(
                languageButton,
                title: preferences.language.shortLabel,
                background: accent,
                foreground: UIColor(token: palette.accentText),
                border: accent
            )
        } else {
            updatePillButton(
                languageButton,
                title: preferences.language.shortLabel,
                background: pillBg,
                foreground: keyText,
                border: border
            )
        }

        // Character pill
        let profile = CharacterCatalog.profile(for: preferences.selectedCharacterID)
        characterButton.accessibilityLabel = "Nhân vật hiện tại: \(profile.name). Chạm để đổi."
        updatePillButton(
            characterButton,
            title: profile.name,
            background: pillBg,
            foreground: keyText,
            border: border
        )

        // Theme menu button
        themeButton.tintColor = secondary
        themeButton.backgroundColor = pillBg
        themeButton.menu = buildThemeMenu()

        // Animation toggle
        let animSymbol = preferences.animationsEnabled ? "sparkles" : "sparkles.slash"
        let animCfg = UIImage.SymbolConfiguration(pointSize: 13.0, weight: .medium)
        animationToggleButton.setImage(UIImage(systemName: animSymbol, withConfiguration: animCfg), for: .normal)
        animationToggleButton.tintColor = preferences.animationsEnabled ? accent : secondary
        animationToggleButton.backgroundColor = pillBg
        animationToggleButton.accessibilityValue = preferences.animationsEnabled ? "Đang bật" : "Đang tắt"

        // Collapse chevron
        let chevron = preferences.isMascotStripCollapsed ? "chevron.up" : "chevron.down"
        collapseButton.setImage(UIImage(systemName: chevron, withConfiguration: animCfg), for: .normal)
        collapseButton.tintColor = secondary
        collapseButton.backgroundColor = pillBg
        collapseButton.accessibilityLabel = preferences.isMascotStripCollapsed ? "Mở dải nhân vật" : "Thu gọn dải nhân vật"

        globeButton.tintColor = keyText

        keyPopupView.backgroundColor = UIColor(token: palette.popupSurface)
        keyPopupView.layer.borderColor = UIColor(token: palette.popupBorder).cgColor
        keyPopupLabel.textColor = keyText

        spaceLanguageTagLayer.foregroundColor = secondary.withAlphaComponent(0.62).cgColor
        spaceLanguageTagLayer.string = preferences.language.shortLabel

        mascotLayer.updateAppearance(isDark: isDark)
        updateAllKeyVisuals()
    }

    private func invalidateKeyViews() {
        rebuildKeysLayout(containerWidth: Double(bounds.width))
    }

    private func rebuildKeysLayout(containerWidth: Double) {
        guard containerWidth > 0 else { return }
        let result = layoutModel.computePlacedKeys(
            containerWidth: containerWidth,
            isCompactHeight: isCompactHeight,
            page: currentPage,
            shiftMode: shiftMode,
            needsInputModeSwitchKey: needsInputModeSwitchKey,
            returnKeyKind: returnKeyKind,
            contentType: contentType
        )
        placedKeys = result.keys

        let validIDs = Set(placedKeys.map { $0.descriptor.id })
        for (id, layer) in keyCapLayers where !validIDs.contains(id) {
            layer.removeFromSuperlayer()
            keyCapLayers.removeValue(forKey: id)
        }
        for (id, layer) in keyTextLayers where !validIDs.contains(id) {
            layer.removeFromSuperlayer()
            keyTextLayers.removeValue(forKey: id)
        }
        for (id, view) in keyIconViews where !validIDs.contains(id) {
            view.removeFromSuperview()
            keyIconViews.removeValue(forKey: id)
        }

        let palette = currentPalette
        let screenScale = traitCollection.displayScale > 0 ? traitCollection.displayScale : 2.0
        spaceLanguageTagLayer.contentsScale = screenScale
        var globeFoundFrame: CGRect?
        var spaceFoundFrame: CGRect?

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        for placed in placedKeys {
            let id = placed.descriptor.id
            let frame = CGRect(x: placed.frame.x, y: placed.frame.y, width: placed.frame.width, height: placed.frame.height)

            if placed.descriptor.kind == .globe {
                globeFoundFrame = CGRect(
                    x: frame.minX,
                    y: frame.minY + currentStripHeight,
                    width: frame.width,
                    height: frame.height
                )
            } else if placed.descriptor.kind == .space {
                spaceFoundFrame = frame
            }

            let capLayer = keyCapLayers[id] ?? {
                let layer = CALayer()
                layer.cornerCurve = .continuous
                layer.shadowOffset = CGSize(width: 0, height: 1)
                layer.shadowRadius = 0.45
                layer.shadowOpacity = 1.0
                keyCapsLayer.addSublayer(layer)
                keyCapLayers[id] = layer
                return layer
            }()
            capLayer.frame = frame
            capLayer.cornerRadius = CGFloat(palette.cornerRadius)
            capLayer.shadowColor = UIColor(token: palette.keyShadow).cgColor

            if placed.descriptor.kind == .space {
                // Native iPhone spacebar is clean blank white with a subtle bottom-right language tag.
                keyTextLayers[id]?.removeFromSuperlayer()
                keyTextLayers.removeValue(forKey: id)
                keyIconViews[id]?.removeFromSuperview()
                keyIconViews.removeValue(forKey: id)
            } else if let iconName = symbolName(for: placed.descriptor.kind, isPressed: false) {
                keyTextLayers[id]?.removeFromSuperlayer()
                keyTextLayers.removeValue(forKey: id)

                if placed.descriptor.kind == .globe {
                    keyIconViews[id]?.removeFromSuperview()
                    keyIconViews.removeValue(forKey: id)
                } else {
                    let imageView = keyIconViews[id] ?? {
                        let iv = UIImageView()
                        iv.contentMode = .center
                        iv.isUserInteractionEnabled = false
                        keysContainer.addSubview(iv)
                        keyIconViews[id] = iv
                        return iv
                    }()
                    imageView.frame = frame
                    let ptSize: CGFloat = placed.descriptor.kind == .returnKey ? 16.5 : 17.5
                    let cfg = UIImage.SymbolConfiguration(pointSize: ptSize, weight: .medium)
                    imageView.image = UIImage(systemName: iconName, withConfiguration: cfg)
                }
            } else {
                keyIconViews[id]?.removeFromSuperview()
                keyIconViews.removeValue(forKey: id)

                let textLayer = keyTextLayers[id] ?? {
                    let tl = CATextLayer()
                    tl.alignmentMode = .center
                    tl.contentsScale = screenScale
                    keyLabelsLayer.addSublayer(tl)
                    keyTextLayers[id] = tl
                    return tl
                }()
                let fontSize: CGFloat
                switch placed.descriptor.kind {
                case .character:
                    if isCompactHeight {
                        fontSize = 18.5
                    } else {
                        fontSize = shiftMode.isUppercased ? 21.0 : 22.5
                    }
                case .returnKey, .switchPage:
                    fontSize = 15.5
                default:
                    fontSize = 15.5
                }
                let weight: UIFont.Weight = (placed.descriptor.kind == .returnKey) ? .medium : .regular
                textLayer.font = UIFont.systemFont(ofSize: fontSize, weight: weight)
                textLayer.fontSize = fontSize
                let textHeight = fontSize * 1.24
                let opticalYOffset: CGFloat = (placed.descriptor.kind == .returnKey || placed.descriptor.isFunctionKey) ? 0 : -1.0
                textLayer.frame = CGRect(
                    x: frame.minX + 2,
                    y: frame.midY - textHeight * 0.5 + opticalYOffset,
                    width: max(0, frame.width - 4),
                    height: textHeight
                )
                textLayer.string = placed.descriptor.label
            }
        }

        if let sFrame = spaceFoundFrame {
            spaceLanguageTagLayer.isHidden = false
            spaceLanguageTagLayer.string = preferences.language.shortLabel
            spaceLanguageTagLayer.frame = CGRect(
                x: sFrame.maxX - 26,
                y: sFrame.maxY - 15,
                width: 20,
                height: 13
            )
        } else {
            spaceLanguageTagLayer.isHidden = true
        }

        CATransaction.commit()

        if let globeFrame = globeFoundFrame {
            globeButton.isHidden = false
            globeButton.frame = globeFrame
        } else {
            globeButton.isHidden = true
        }

        updateAllKeyVisuals()
        rebuildAccessibilityElements()
    }

    private func symbolName(for kind: KeyKind, isPressed: Bool) -> String? {
        switch kind {
        case .shift:
            switch shiftMode {
            case .lower: return "shift"
            case .shifted: return "shift.fill"
            case .capsLock: return "capslock.fill"
            }
        case .backspace:
            return isPressed ? "delete.left.fill" : "delete.left"
        case .globe:
            return "globe"
        case .returnKey:
            switch returnKeyKind {
            case .default: return "return"
            case .done: return "checkmark"
            default: return nil
            }
        default:
            return nil
        }
    }

    private func updateAllKeyVisuals() {
        var activeIDs = Set(activeTouches.values.map { $0.descriptor.id })
        if let lingering = lingeringPressedKeyID {
            activeIDs.insert(lingering)
        }
        let palette = currentPalette

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for placed in placedKeys {
            let id = placed.descriptor.id
            let pressed = activeIDs.contains(id)
            guard let capLayer = keyCapLayers[id] else { continue }

            let isReturn = (placed.descriptor.kind == .returnKey)
            let isShiftActive = (placed.descriptor.kind == .shift && shiftMode != .lower)
            let isSpace = (placed.descriptor.kind == .space)

            if isReturn {
                capLayer.backgroundColor = UIColor(token: pressed ? palette.returnKeyPressed : palette.returnKeySurface).cgColor
            } else if isShiftActive {
                capLayer.backgroundColor = UIColor(token: palette.keySurface).cgColor
            } else if isSpace {
                // Native iPhone spacebar flashes medium grey when pressed (#AEB3BD in Light).
                capLayer.backgroundColor = UIColor(token: pressed ? palette.functionKeyPressed : palette.keySurface).cgColor
            } else if placed.descriptor.isFunctionKey {
                capLayer.backgroundColor = UIColor(token: pressed ? palette.functionKeyPressed : palette.functionKeySurface).cgColor
            } else {
                capLayer.backgroundColor = UIColor(token: pressed ? palette.keyPressed : palette.keySurface).cgColor
            }

            let fgColor: UIColor
            if isReturn {
                fgColor = UIColor(token: palette.returnKeyText)
            } else if pressed, case .character = placed.descriptor.kind {
                // Subtly dim under-key letter while the floating white balloon shows above it.
                fgColor = UIColor(token: palette.keyText).withAlphaComponent(0.55)
            } else {
                fgColor = UIColor(token: palette.keyText)
            }

            keyTextLayers[id]?.foregroundColor = fgColor.cgColor
            if let iv = keyIconViews[id] {
                iv.tintColor = fgColor
                if placed.descriptor.kind == .backspace,
                   let iconName = symbolName(for: .backspace, isPressed: pressed) {
                    let cfg = UIImage.SymbolConfiguration(pointSize: 17.5, weight: .medium)
                    iv.image = UIImage(systemName: iconName, withConfiguration: cfg)
                }
            }
        }
        CATransaction.commit()
    }

    private func notifyPreferredHeight() {
        let h = preferredHeight
        if abs(h - lastReportedHeight) > 0.5 {
            lastReportedHeight = h
            onPreferredHeightChanged?(h)
        }
    }

    // MARK: - Strip Control Actions
    @objc private func handleLanguageTap() {
        var next = preferences
        next.language = preferences.language.toggled()
        updatePreferences(next, notify: true)
    }

    @objc private func handleCharacterTap() {
        var next = preferences
        next.selectedCharacterID = preferences.nextCharacter().id
        updatePreferences(next, notify: true)
        // Friendly subtle wave when switching mascot.
        if preferences.animationsEnabled {
            let center = CGPoint(x: bounds.midX, y: currentStripHeight + 36)
            mascotLayer.react(
                to: MascotReactionEvent(kind: .utilityKey, normalizedX: 0.5, normalizedY: 0.25),
                targetPoint: center,
                overlayBounds: mascotOverlayView.bounds,
                reduceMotion: UIAccessibility.isReduceMotionEnabled
            )
        }
    }

    @objc private func handleAnimationToggle() {
        var next = preferences
        next.animationsEnabled.toggle()
        updatePreferences(next, notify: true)
    }

    @objc private func handleCollapseToggle() {
        var next = preferences
        next.isMascotStripCollapsed.toggle()
        updatePreferences(next, notify: true)
    }

    @objc private func handleGlobeEvent(_ sender: UIButton, event: UIEvent) {
        onRequestInputModeList?(sender, event)
    }

    @objc private func handleReduceMotionChanged() {
        refreshIdleAnimation()
    }

    private func refreshIdleAnimation() {
        let shouldRun = isIdleAnimationAllowed && preferences.animationsEnabled && !preferences.isMascotStripCollapsed
        mascotLayer.setIdleRunning(shouldRun, reduceMotion: UIAccessibility.isReduceMotionEnabled)
    }

    // MARK: - Direct Multi-Touch Key Handling
    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let pointInSelf = touch.location(in: self)
            guard pointInSelf.y >= currentStripHeight else { continue }
            let pointInKeys = CGPoint(x: pointInSelf.x, y: pointInSelf.y - currentStripHeight)
            guard let hit = layoutModel.hitTest(x: Double(pointInKeys.x), y: Double(pointInKeys.y), in: placedKeys) else { continue }
            if hit.descriptor.kind == .globe { continue }

            // New touch immediately clears any previous lingering press highlight
            keyHighlightLingerTimer?.invalidate()
            lingeringPressedKeyID = nil

            activeTouches[touch] = hit
            popupTouchDownTime = CACurrentMediaTime()
            feedback.keyDown(isFunctionKey: hit.descriptor.isFunctionKey, hapticsEnabled: preferences.hapticsEnabled)
            showKeyPopupIfNeeded(for: hit)
            triggerMascotReaction(for: hit)

            switch hit.descriptor.kind {
            case .backspace:
                activeBackspaceKey = hit
                onDeleteBackward?()
                scheduleBackspaceRepeat()
            case .space:
                spaceTouch = touch
                isSpaceCursorMode = false
                lastSpaceDragX = pointInSelf.x
                spaceDragRemainder = 0
                scheduleSpaceHold()
            default:
                break
            }
        }
        updateAllKeyVisuals()
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if touch == spaceTouch && isSpaceCursorMode {
                let currentX = touch.location(in: self).x
                let deltaX = (currentX - lastSpaceDragX) + spaceDragRemainder
                let stepWidth: CGFloat = 9.0
                let steps = Int(deltaX / stepWidth)
                if steps != 0 {
                    onMoveCursor?(steps)
                    feedback.cursorMovedStep(hapticsEnabled: preferences.hapticsEnabled)
                    spaceDragRemainder = deltaX - CGFloat(steps) * stepWidth
                    lastSpaceDragX = currentX
                }
                continue
            }

            guard let currentHit = activeTouches[touch] else { continue }
            if currentHit.descriptor.kind == .backspace || currentHit.descriptor.kind == .space {
                continue
            }
            let pointInSelf = touch.location(in: self)
            let pointInKeys = CGPoint(x: pointInSelf.x, y: pointInSelf.y - currentStripHeight)
            if let newHit = layoutModel.hitTest(x: Double(pointInKeys.x), y: Double(pointInKeys.y), in: placedKeys),
               newHit.descriptor.kind != .globe,
               newHit.descriptor.id != currentHit.descriptor.id {
                activeTouches[touch] = newHit
                showKeyPopupIfNeeded(for: newHit)
            }
        }
        updateAllKeyVisuals()
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if touch == spaceTouch {
                invalidateSpaceTimer()
                let wasCursorMode = isSpaceCursorMode
                if wasCursorMode {
                    setTrackpadBlankMode(false, animated: true)
                    onTrackpadStateChanged?(false)
                }
                isSpaceCursorMode = false
                spaceTouch = nil
                if let spaceHit = activeTouches.removeValue(forKey: touch) {
                    scheduleKeyHighlightLinger(for: spaceHit.descriptor.id)
                }
                if !wasCursorMode {
                    onInsertText?(" ")
                    resetShiftIfTransient()
                }
                continue
            }

            guard let hit = activeTouches.removeValue(forKey: touch) else { continue }
            scheduleKeyHighlightLinger(for: hit.descriptor.id)
            switch hit.descriptor.kind {
            case .character(let text):
                onInsertText?(text)
                resetShiftIfTransient()
            case .shift:
                handleShiftTap()
            case .backspace:
                invalidateBackspaceTimers()
            case .switchPage(let targetPage, _):
                currentPage = targetPage
                invalidateKeyViews()
            case .returnKey:
                onReturn?()
                resetShiftIfTransient()
            case .globe, .space:
                break
            }
        }
        if activeTouches.isEmpty {
            scheduleKeyPopupDismiss()
        }
        updateAllKeyVisuals()
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if touch == spaceTouch {
                invalidateSpaceTimer()
                if isSpaceCursorMode {
                    setTrackpadBlankMode(false, animated: true)
                    onTrackpadStateChanged?(false)
                }
                isSpaceCursorMode = false
                spaceTouch = nil
            }
            if let hit = activeTouches.removeValue(forKey: touch), hit.descriptor.kind == .backspace {
                invalidateBackspaceTimers()
            }
        }
        hideKeyPopupImmediately()
        updateAllKeyVisuals()
    }

    // MARK: - Key Behaviors
    private func handleShiftTap() {
        let now = CACurrentMediaTime()
        if now - lastShiftTapTime < 0.35 && shiftMode == .shifted {
            shiftMode = .capsLock
        } else {
            switch shiftMode {
            case .lower: shiftMode = .shifted
            case .shifted, .capsLock: shiftMode = .lower
            }
        }
        lastShiftTapTime = now
        invalidateKeyViews()
    }

    private func resetShiftIfTransient() {
        if shiftMode == .shifted {
            shiftMode = .lower
            invalidateKeyViews()
        }
    }

    private func scheduleBackspaceRepeat() {
        invalidateBackspaceTimers(releaseHold: false)
        backspaceHoldTimer = Timer.scheduledTimer(withTimeInterval: 0.38, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.notifyBackspaceHoldPulse()
            self.backspaceRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.085, repeats: true) { [weak self] _ in
                guard let self else { return }
                self.feedback.repeatDeleteTick(hapticsEnabled: self.preferences.hapticsEnabled)
                self.onDeleteBackward?()
                self.notifyBackspaceHoldPulse()
            }
        }
    }

    private func notifyBackspaceHoldPulse() {
        guard preferences.animationsEnabled,
              !preferences.isMascotStripCollapsed,
              let key = activeBackspaceKey else { return }
        let keyCenterInKeys = CGPoint(x: key.frame.midX, y: key.frame.midY)
        let keyCenterInOverlay = keysContainer.convert(keyCenterInKeys, to: mascotOverlayView)
        mascotLayer.updateHoldAction(
            active: true,
            targetPoint: keyCenterInOverlay,
            overlayBounds: mascotOverlayView.bounds,
            reduceMotion: UIAccessibility.isReduceMotionEnabled
        )
    }

    private func invalidateBackspaceTimers(releaseHold: Bool = true) {
        backspaceHoldTimer?.invalidate()
        backspaceHoldTimer = nil
        backspaceRepeatTimer?.invalidate()
        backspaceRepeatTimer = nil
        if releaseHold {
            activeBackspaceKey = nil
            mascotLayer.updateHoldAction(
                active: false,
                targetPoint: .zero,
                overlayBounds: mascotOverlayView.bounds,
                reduceMotion: UIAccessibility.isReduceMotionEnabled
            )
        }
    }

    private func scheduleSpaceHold() {
        invalidateSpaceTimer()
        spaceHoldTimer = Timer.scheduledTimer(withTimeInterval: 0.28, repeats: false) { [weak self] _ in
            guard let self, self.spaceTouch != nil else { return }
            self.isSpaceCursorMode = true
            self.lastSpaceDragX = self.spaceTouch?.location(in: self).x ?? 0
            self.spaceDragRemainder = 0
            self.hideKeyPopupImmediately()
            self.setTrackpadBlankMode(true, animated: true)
            self.onTrackpadStateChanged?(true)
            self.feedback.trackpadActivated(hapticsEnabled: self.preferences.hapticsEnabled)
        }
    }

    private func setTrackpadBlankMode(_ blank: Bool, animated: Bool) {
        let targetOpacity: Float = blank ? 0.0 : 1.0
        let targetAlpha: CGFloat = blank ? 0.0 : 1.0
        if animated {
            UIView.animate(withDuration: 0.14) {
                for iv in self.keyIconViews.values {
                    iv.alpha = targetAlpha
                }
                self.globeButton.alpha = targetAlpha
            }
            let anim = CABasicAnimation(keyPath: "opacity")
            anim.fromValue = keyLabelsLayer.presentation()?.opacity ?? keyLabelsLayer.opacity
            anim.toValue = targetOpacity
            anim.duration = 0.14
            keyLabelsLayer.opacity = targetOpacity
            spaceLanguageTagLayer.opacity = targetOpacity
            keyLabelsLayer.add(anim, forKey: "trackpadFade")
            spaceLanguageTagLayer.add(anim, forKey: "trackpadFade")
        } else {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            keyLabelsLayer.opacity = targetOpacity
            spaceLanguageTagLayer.opacity = targetOpacity
            CATransaction.commit()
            for iv in keyIconViews.values {
                iv.alpha = targetAlpha
            }
            globeButton.alpha = targetAlpha
        }
    }

    private func invalidateSpaceTimer() {
        spaceHoldTimer?.invalidate()
        spaceHoldTimer = nil
    }

    private func scheduleKeyHighlightLinger(for keyID: String) {
        let elapsed = CACurrentMediaTime() - popupTouchDownTime
        let remaining = minimumPressVisualDuration - elapsed
        guard remaining > 0.008 else {
            if lingeringPressedKeyID == keyID {
                lingeringPressedKeyID = nil
            }
            return
        }
        lingeringPressedKeyID = keyID
        keyHighlightLingerTimer?.invalidate()
        keyHighlightLingerTimer = Timer.scheduledTimer(withTimeInterval: remaining, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.lingeringPressedKeyID = nil
            self.updateAllKeyVisuals()
        }
    }

    private func showKeyPopupIfNeeded(for placed: PlacedKey) {
        popupHideTimer?.invalidate()
        popupHideTimer = nil
        guard case .character(let text) = placed.descriptor.kind else {
            hideKeyPopupImmediately()
            return
        }
        let popupW: CGFloat = max(46, CGFloat(placed.frame.width) + 15)
        let popupH: CGFloat = max(54, CGFloat(placed.frame.height) + 13)
        let centerX = CGFloat(placed.frame.midX)
        let minX = popupW * 0.5 + 5
        let maxX = max(minX, bounds.width - popupW * 0.5 - 5)
        let clampedX = min(max(centerX, minX), maxX)
        // Sits cleanly one row directly above the pressed key (rising into the top strip for row 1).
        let popupY = max(2, currentStripHeight + CGFloat(placed.frame.y) - popupH - 4)

        keyPopupView.layer.removeAllAnimations()
        keyPopupView.alpha = 1.0
        keyPopupView.frame = CGRect(x: clampedX - popupW * 0.5, y: popupY, width: popupW, height: popupH)
        keyPopupLabel.frame = CGRect(x: 0, y: -1, width: popupW, height: popupH)
        keyPopupLabel.text = text
        keyPopupView.isHidden = false
    }

    private func scheduleKeyPopupDismiss() {
        guard !keyPopupView.isHidden else { return }
        let elapsed = CACurrentMediaTime() - popupTouchDownTime
        let remaining = max(0.0, minimumPressVisualDuration - elapsed)
        popupHideTimer?.invalidate()
        popupHideTimer = Timer.scheduledTimer(withTimeInterval: remaining, repeats: false) { [weak self] _ in
            self?.fadeOutKeyPopup()
        }
    }

    private func fadeOutKeyPopup() {
        UIView.animate(withDuration: 0.045, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
            self.keyPopupView.alpha = 0.0
        } completion: { [weak self] finished in
            guard let self, finished, self.activeTouches.isEmpty else { return }
            self.keyPopupView.isHidden = true
            self.keyPopupView.alpha = 1.0
        }
    }

    private func hideKeyPopupImmediately() {
        popupHideTimer?.invalidate()
        popupHideTimer = nil
        keyPopupView.layer.removeAllAnimations()
        keyPopupView.isHidden = true
        keyPopupView.alpha = 1.0
    }

    // Emits exactly ONE mascot reaction per physical touch (never triggered by Telex substitutions).
    private func triggerMascotReaction(for placed: PlacedKey) {
        guard preferences.animationsEnabled, !preferences.isMascotStripCollapsed else { return }
        let keyCenterInKeys = CGPoint(x: placed.frame.midX, y: placed.frame.midY)
        let keyCenterInOverlay = keysContainer.convert(keyCenterInKeys, to: mascotOverlayView)
        let normX = bounds.width > 0 ? Double(keyCenterInOverlay.x / bounds.width) : 0.5
        let normY = bounds.height > 0 ? Double(keyCenterInOverlay.y / bounds.height) : 0.5

        let kind: MascotReactionKind
        switch placed.descriptor.kind {
        case .character: kind = .tapKey
        case .backspace: kind = .deleteKey
        case .space: kind = .spaceKey
        case .returnKey: kind = .returnKey
        case .shift, .switchPage, .globe: kind = .utilityKey
        }

        let event = MascotReactionEvent(
            kind: kind,
            normalizedX: normX,
            normalizedY: normY,
            keyWidthRatio: bounds.width > 0 ? placed.frame.width / Double(bounds.width) : 0.1
        )
        mascotLayer.react(
            to: event,
            targetPoint: keyCenterInOverlay,
            overlayBounds: mascotOverlayView.bounds,
            reduceMotion: UIAccessibility.isReduceMotionEnabled
        )
    }

    // MARK: - VoiceOver Support
    private func rebuildAccessibilityElements() {
        var elements: [Any] = [languageButton, characterButton, themeButton, animationToggleButton, collapseButton]
        for placed in placedKeys {
            if placed.descriptor.kind == .globe {
                if !globeButton.isHidden {
                    elements.append(globeButton)
                }
                continue
            }
            let el = UIAccessibilityElement(accessibilityContainer: self)
            el.accessibilityLabel = placed.descriptor.accessibilityLabel
            el.accessibilityTraits = .keyboardKey
            let frameInSelf = CGRect(
                x: placed.frame.x,
                y: placed.frame.y + currentStripHeight,
                width: placed.frame.width,
                height: placed.frame.height
            )
            el.accessibilityFrameInContainerSpace = frameInSelf
            elements.append(el)
        }
        accessibilityElements = elements
    }
}
