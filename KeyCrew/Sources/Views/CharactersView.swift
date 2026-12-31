import SwiftUI
import KeyCrewCore

struct CharactersView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reactionPulse: MascotStageView.ReactionPulse?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        MascotStageView(
                            characterID: store.preferences.selectedCharacterID,
                            animationsEnabled: store.preferences.animationsEnabled,
                            reactionTrigger: reactionPulse
                        )
                        .frame(height: 150)

                        HStack(spacing: 8) {
                            testButton(title: "Phím trái", kind: .tapKey, x: 0.16, y: 0.42)
                            testButton(title: "Giữa", kind: .tapKey, x: 0.48, y: 0.35)
                            testButton(title: "Space", kind: .spaceKey, x: 0.50, y: 0.78)
                            testButton(title: "Xóa", kind: .deleteKey, x: 0.88, y: 0.62)
                        }

                        if reduceMotion {
                            Label("Hệ thống đang bật Giảm chuyển động — hoạt ảnh sẽ tự dịu lại.", systemImage: "figure.walk.motion")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(14)
                    .keyCrewGlassSurface(cornerRadius: 20)

                    Toggle("Hoạt ảnh nhân vật (bản xem trước)", isOn: Binding(
                        get: { store.preferences.animationsEnabled },
                        set: { enabled in
                            var next = store.preferences
                            next.animationsEnabled = enabled
                            store.updatePreferences(next)
                        }
                    ))
                    .padding(14)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                    VStack(spacing: 12) {
                        ForEach(CharacterCatalog.all) { profile in
                            characterCard(profile)
                        }
                    }

                    Text("Thay đổi ở đây chỉ áp dụng cho bản xem trước trong app. Khi dùng KeyCrew trong Ghi chú hoặc app chat, hãy bấm trực tiếp tên nhân vật trên dải phía trên bàn phím để đổi.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Nhân vật")
        }
    }

    private func testButton(title: String, kind: MascotReactionKind, x: Double, y: Double) -> some View {
        Button(title) {
            reactionPulse = MascotStageView.ReactionPulse(
                id: UUID(),
                kind: kind,
                normalizedX: x,
                normalizedY: y
            )
        }
        .font(.caption.weight(.semibold))
        .frame(maxWidth: .infinity)
        .keyCrewSecondaryButton()
    }

    private func characterCard(_ profile: CharacterProfile) -> some View {
        let isSelected = store.preferences.selectedCharacterID == profile.id
        return Button {
            var next = store.preferences
            next.selectedCharacterID = profile.id
            store.updatePreferences(next)
            reactionPulse = MascotStageView.ReactionPulse(
                id: UUID(),
                kind: .utilityKey,
                normalizedX: 0.35,
                normalizedY: 0.45
            )
        } label: {
            HStack(alignment: .top, spacing: 14) {
                Circle()
                    .fill(characterAccent(hex: profile.signatureColorHex))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: characterSymbol(for: profile.id))
                            .foregroundStyle(.white)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(profile.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        if isSelected {
                            Label("Đang chọn", systemImage: "checkmark.circle.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color("AccentColor"))
                        }
                    }
                    Text(profile.shortTagline)
                        .font(.subheadline)
                        .foregroundStyle(Color("AccentColor"))
                    Text(profile.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(14)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? Color("AccentColor") : Color.clear, lineWidth: 1.6)
            )
        }
        .buttonStyle(.plain)
    }

    private func characterSymbol(for id: String) -> String {
        switch id {
        case CharacterCatalog.mucID:
            return "cat.fill"
        case CharacterCatalog.tiDeoID:
            return "figure.wave"
        case CharacterCatalog.luffyID:
            return "sun.max.fill"
        default:
            return "sparkles"
        }
    }

    private func characterAccent(hex: String) -> Color {
        switch hex.uppercased() {
        case "#F58229":
            return Color(red: 0.96, green: 0.51, blue: 0.16)
        case "#D63333":
            return Color(red: 0.84, green: 0.20, blue: 0.20)
        default:
            return Color("AccentColor")
        }
    }
}
