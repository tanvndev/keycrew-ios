import UIKit
import KeyCrewCore

/// Bridges UIKit's `UITextDocumentProxy` to `KeyCrewCore`'s pure-Swift `TextDocumentProxyLike`.
private final class UIKitTextDocumentProxyAdapter: TextDocumentProxyLike {
    private weak var owner: UIInputViewController?

    init(owner: UIInputViewController) {
        self.owner = owner
    }

    var documentContextBeforeInput: String? {
        owner?.textDocumentProxy.documentContextBeforeInput
    }

    var documentContextAfterInput: String? {
        owner?.textDocumentProxy.documentContextAfterInput
    }

    var selectedText: String? {
        owner?.textDocumentProxy.selectedText
    }

    var keyboardType: KeyboardContentType {
        guard let type = owner?.textDocumentProxy.keyboardType else { return .default }
        switch type {
        case .emailAddress:
            return .email
        case .URL:
            return .url
        case .asciiCapable, .asciiCapableNumberPad:
            return .ascii
        case .numberPad, .decimalPad, .numbersAndPunctuation, .phonePad:
            return .number
        default:
            return .default
        }
    }

    var returnKeyKind: KeyboardReturnKeyKind {
        guard let key = owner?.textDocumentProxy.returnKeyType else { return .default }
        switch key {
        case .go: return .go
        case .join: return .join
        case .next: return .next
        case .route: return .route
        case .search, .google, .yahoo: return .search
        case .send: return .send
        case .done: return .done
        case .continue: return .continueAction
        default: return .default
        }
    }

    func insertText(_ text: String) {
        owner?.textDocumentProxy.insertText(text)
    }

    func deleteBackward() {
        owner?.textDocumentProxy.deleteBackward()
    }

    func adjustTextPosition(byCharacterOffset offset: Int) {
        owner?.textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
    }
}

/// Custom iOS Keyboard Extension view controller (`RequestsOpenAccess = false`).
final class KeyboardViewController: UIInputViewController {
    private let settingsStore = KeyboardSettingsStore()
    private lazy var proxyAdapter = UIKitTextDocumentProxyAdapter(owner: self)
    private lazy var sessionController: InputSessionController = {
        let prefs = settingsStore.loadPreferences()
        return InputSessionController(language: prefs.language)
    }()

    private lazy var keyboardView: KeyCrewKeyboardView = {
        let prefs = settingsStore.loadPreferences()
        return KeyCrewKeyboardView(preferences: prefs)
    }()

    private var heightConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()

        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardView)

        NSLayoutConstraint.activate([
            keyboardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardView.topAnchor.constraint(equalTo: view.topAnchor),
            keyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let constraint = view.heightAnchor.constraint(equalToConstant: keyboardView.preferredHeight)
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint

        bindCallbacks()
        syncHostContext()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        keyboardView.isHapticHardwareAllowed = hasOpenAccess
        updateOrientationDensity()
        syncHostContext()
        keyboardView.startActiveState()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sessionController.resetComposition()
        keyboardView.stopAllTimersAndAnimations()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        keyboardView.needsInputModeSwitchKey = needsInputModeSwitchKey
        updateOrientationDensity()
        updateHeightConstraint(to: keyboardView.preferredHeight)
    }

    override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
        sessionController.handleExternalContextChange()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        sessionController.handleExternalContextChange()
        syncHostContext()
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { [weak self] _ in
            guard let self else { return }
            self.updateOrientationDensity(for: size)
            self.updateHeightConstraint(to: self.keyboardView.preferredHeight)
        })
    }

    // MARK: - Wiring
    private func bindCallbacks() {
        keyboardView.onInsertText = { [weak self] text in
            guard let self else { return }
            self.sessionController.insertText(text, proxy: self.proxyAdapter)
        }

        keyboardView.onDeleteBackward = { [weak self] in
            guard let self else { return }
            self.sessionController.deleteBackward(proxy: self.proxyAdapter)
        }

        keyboardView.onReturn = { [weak self] in
            guard let self else { return }
            self.sessionController.insertReturn(proxy: self.proxyAdapter)
        }

        keyboardView.onMoveCursor = { [weak self] offset in
            guard let self else { return }
            self.sessionController.moveCursor(byCharacterOffset: offset, proxy: self.proxyAdapter)
        }

        keyboardView.onRequestInputModeList = { [weak self] sender, event in
            self?.handleInputModeList(from: sender, with: event)
        }

        keyboardView.onPreferencesChanged = { [weak self] updated in
            guard let self else { return }
            self.settingsStore.savePreferences(updated)
            self.sessionController.setLanguage(updated.language)
        }

        keyboardView.onPreferredHeightChanged = { [weak self] newHeight in
            self?.updateHeightConstraint(to: newHeight)
        }
    }

    private func syncHostContext() {
        keyboardView.isHapticHardwareAllowed = hasOpenAccess
        keyboardView.needsInputModeSwitchKey = needsInputModeSwitchKey
        keyboardView.returnKeyKind = proxyAdapter.returnKeyKind

        let hostContentType = proxyAdapter.keyboardType
        keyboardView.contentType = hostContentType

        // Suggest disabling Telex automatically when entering email/URL fields.
        if hostContentType.prefersEnglishInput && keyboardView.preferences.language == .vietnamese {
            sessionController.setLanguage(.english)
            var adjusted = keyboardView.preferences
            adjusted.language = .english
            keyboardView.updatePreferences(adjusted, notify: false)
        } else {
            let saved = settingsStore.loadPreferences()
            if keyboardView.preferences.language != saved.language && !hostContentType.prefersEnglishInput {
                sessionController.setLanguage(saved.language)
                keyboardView.updatePreferences(saved, notify: false)
            }
        }
    }

    private func updateOrientationDensity(for size: CGSize? = nil) {
        let width = size?.width ?? view.bounds.width
        // iPhone landscape typically exceeds 520pt width with compact vertical trait.
        let compact = traitCollection.verticalSizeClass == .compact || width > 520
        keyboardView.isCompactHeight = compact
    }

    private func updateHeightConstraint(to newHeight: CGFloat) {
        guard let heightConstraint, abs(heightConstraint.constant - newHeight) > 0.5 else { return }
        heightConstraint.constant = newHeight
    }
}
