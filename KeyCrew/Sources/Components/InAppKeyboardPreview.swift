import SwiftUI
import UIKit
import KeyCrewCore

/// Embeds the exact shared `KeyCrewKeyboardView` inside the app's Playground tab so users
/// can test Telex and mascot reactions immediately without switching keyboards yet.
struct InAppKeyboardPreview: UIViewRepresentable {
    @ObservedObject var store: PreviewStore
    @Binding var dynamicHeight: CGFloat

    func makeUIView(context: Context) -> KeyCrewKeyboardView {
        let view = KeyCrewKeyboardView(preferences: store.preferences)
        view.needsInputModeSwitchKey = false
        view.returnKeyKind = .default
        view.contentType = .default

        view.onInsertText = { [weak store] text in
            Task { @MainActor in store?.insertFromPreview(text) }
        }
        view.onDeleteBackward = { [weak store] in
            Task { @MainActor in store?.deleteFromPreview() }
        }
        view.onReturn = { [weak store] in
            Task { @MainActor in store?.returnFromPreview() }
        }
        view.onMoveCursor = { [weak store] offset in
            Task { @MainActor in store?.movePreviewCursor(by: offset) }
        }
        view.onTrackpadStateChanged = { [weak store] active in
            Task { @MainActor in store?.setTrackpadActive(active) }
        }
        view.onPreferencesChanged = { [weak store] prefs in
            Task { @MainActor in store?.updatePreferences(prefs) }
        }
        view.onPreferredHeightChanged = { [heightBinding = $dynamicHeight] newHeight in
            DispatchQueue.main.async {
                if abs(heightBinding.wrappedValue - newHeight) > 0.5 {
                    heightBinding.wrappedValue = newHeight
                }
            }
        }
        view.startActiveState()
        return view
    }

    func updateUIView(_ uiView: KeyCrewKeyboardView, context: Context) {
        if uiView.preferences != store.preferences {
            uiView.updatePreferences(store.preferences, notify: false)
        }
    }

    static func dismantleUIView(_ uiView: KeyCrewKeyboardView, coordinator: ()) {
        uiView.stopAllTimersAndAnimations()
    }
}

/// Standard `UITextField` keeping the genuine iOS system keyboard (`inputView == nil`)
/// with a quiet idle `MascotAccessoryView` above it for comparison.
struct SystemComparisonTextField: UIViewRepresentable {
    @Binding var text: String
    let characterID: String
    let placeholder: String

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.placeholder = placeholder
        field.borderStyle = .roundedRect
        field.autocorrectionType = .default
        field.clearButtonMode = .whileEditing
        field.returnKeyType = .done
        field.delegate = context.coordinator

        let accessory = MascotAccessoryView(characterID: characterID)
        context.coordinator.accessoryView = accessory
        field.inputAccessoryView = accessory
        field.addTarget(context.coordinator, action: #selector(Coordinator.textChanged(_:)), for: .editingChanged)
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
        context.coordinator.accessoryView?.updateCharacter(id: characterID)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var text: String
        var accessoryView: MascotAccessoryView?

        init(text: Binding<String>) {
            self._text = text
        }

        @objc func textChanged(_ sender: UITextField) {
            text = sender.text ?? ""
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }
    }
}
