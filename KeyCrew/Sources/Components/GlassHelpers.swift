import SwiftUI

/// Selective Liquid Glass styling gated for iOS 26+ with clean iOS 16–25 material fallbacks.
struct KeyCrewSurfaceModifier: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            content
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                )
        }
    }
}

extension View {
    func keyCrewGlassSurface(cornerRadius: CGFloat = 18) -> some View {
        modifier(KeyCrewSurfaceModifier(cornerRadius: cornerRadius))
    }

    @ViewBuilder
    func keyCrewProminentButton() -> some View {
        if #available(iOS 26, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder
    func keyCrewSecondaryButton() -> some View {
        if #available(iOS 26, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}
