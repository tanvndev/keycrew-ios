import SwiftUI
import KeyCrewCore

struct PlaygroundView: View {
    private enum Mode: String, CaseIterable, Identifiable {
        case keyCrewPreview = "KeyCrew (xem trước)"
        case systemKeyboard = "Hệ thống (so sánh)"
        var id: String { rawValue }
    }

    @EnvironmentObject private var store: PreviewStore
    @State private var mode: Mode = .keyCrewPreview
    @State private var keyboardHeight: CGFloat = 266
    @FocusState private var realExtensionFieldFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Chế độ gõ thử", selection: $mode) {
                    ForEach(Mode.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 10)

                ScrollView {
                    VStack(spacing: 14) {
                        if mode == .keyCrewPreview {
                            keyCrewPreviewContent
                        } else {
                            systemComparisonContent
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 16)
                }

                if mode == .keyCrewPreview && !realExtensionFieldFocused {
                    InAppKeyboardPreview(store: store, dynamicHeight: $keyboardHeight)
                        .frame(height: keyboardHeight)
                        .frame(maxWidth: .infinity)
                        .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: -2)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Thử gõ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if realExtensionFieldFocused {
                        Button("Ẩn phím") {
                            realExtensionFieldFocused = false
                        }
                    } else if mode == .keyCrewPreview {
                        Button("Xóa mẫu") {
                            store.clearPreviewDraft()
                        }
                        .disabled(store.previewDraft.isEmpty)
                    }
                }
            }
        }
    }

    private var keyCrewPreviewContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Ô xem trước Telex & nhân vật", systemImage: "text.cursor")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    if store.isSpaceTrackpadActive {
                        Label("Đang rê con trỏ", systemImage: "arrow.left.and.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color("AccentColor"), in: Capsule())
                    } else {
                        Text(store.preferences.language.accessibilityLabel)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(Color("AccentColor"))
                    }
                }

                previewTextWithCaret
                    .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
                    .padding(12)
                    .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(
                                store.isSpaceTrackpadActive ? Color("AccentColor") : Color.primary.opacity(0.08),
                                lineWidth: store.isSpaceTrackpadActive ? 1.5 : 0.75
                            )
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        realExtensionFieldFocused = false
                        store.setPreviewCursorToEnd()
                    }
                    .accessibilityLabel("Văn bản xem trước: \(store.previewDraft)")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Thử bàn phím KeyCrew đã cài")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("Chạm vào đây rồi bấm quả địa cầu để chọn KeyCrew", text: $store.liveExtensionDraft, axis: .vertical)
                    .lineLimit(2...4)
                    .padding(10)
                    .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .focused($realExtensionFieldFocused)
            }

            Text(
                store.previewDraft.isEmpty
                    ? "Mẹo: gõ thử rồi giữ phím cách (Space) và kéo trái/phải để di chuyển con trỏ."
                    : "Giữ phím cách (Space) để di chuyển con trỏ • dduwowngf → đường • nguwowif → người"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.top, 4)
    }

    @ViewBuilder
    private var previewTextWithCaret: some View {
        if store.previewDraft.isEmpty {
            HStack(spacing: 1) {
                caretGlyph(solid: store.isSpaceTrackpadActive)
                Text("Chạm bàn phím bên dưới và thử gõ: tieengs Vieetj")
                    .font(.body)
                    .foregroundStyle(.tertiary)
            }
        } else {
            let chars = Array(store.previewDraft)
            let clamped = min(max(store.previewCursorOffset, 0), chars.count)
            let before = String(chars[0..<clamped])
            let after = String(chars[clamped...])

            TimelineView(.periodic(from: .now, by: 0.53)) { context in
                let blinkOn = store.isSpaceTrackpadActive || Int(context.date.timeIntervalSinceReferenceDate / 0.53) % 2 == 0
                let caretColor = blinkOn ? Color("AccentColor") : Color.clear
                (
                    Text(before)
                        .font(.body)
                        .foregroundColor(.primary)
                    + Text("|")
                        .font(.body.weight(.semibold))
                        .foregroundColor(caretColor)
                    + Text(after)
                        .font(.body)
                        .foregroundColor(.primary)
                )
            }
        }
    }

    private func caretGlyph(solid: Bool) -> some View {
        TimelineView(.periodic(from: .now, by: 0.53)) { context in
            let blinkOn = solid || Int(context.date.timeIntervalSinceReferenceDate / 0.53) % 2 == 0
            Text("|")
                .font(.body.weight(.semibold))
                .foregroundColor(blinkOn ? Color("AccentColor") : .clear)
        }
    }

    private var systemComparisonContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Label("Bàn phím mặc định của iPhone", systemImage: "iphone")
                    .font(.subheadline.weight(.semibold))
                Text("Chế độ này giữ nguyên bàn phím hệ thống của Apple (không thay thế inputView). Nhân vật chỉ hiển thị tĩnh nhẹ ở dải phía trên (inputAccessoryView) và tuyệt đối không theo dõi hay giả lập phím bạn vừa bấm.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                Text("Gõ thử bằng bàn phím hệ thống")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                SystemComparisonTextField(
                    text: $store.systemComparisonDraft,
                    characterID: store.preferences.selectedCharacterID,
                    placeholder: "Nhập nội dung để so sánh..."
                )
                .frame(height: 44)
            }

            VStack(alignment: .leading, spacing: 6) {
                Label("Vì sao nhân vật không vươn tay ở chế độ này?", systemImage: "hand.raised.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color("AccentColor"))
                Text("iOS không cho phép ứng dụng đọc vị trí hoặc sự kiện chạm phím của bàn phím hệ thống để bảo vệ quyền riêng tư. Để nhân vật tương tác theo từng phím bấm, hãy dùng Custom Keyboard Extension KeyCrew.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.top, 4)
    }
}
