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
                    Text(store.preferences.language.accessibilityLabel)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color("AccentColor"))
                }

                Text(store.previewDraft.isEmpty ? "Chạm bàn phím bên dưới và thử gõ: tieengs Vieetj" : store.previewDraft)
                    .font(.body)
                    .foregroundStyle(store.previewDraft.isEmpty ? .tertiary : .primary)
                    .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
                    .padding(12)
                    .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                    )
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

            if !store.previewDraft.isEmpty {
                Text("Gợi ý kiểm tra: dduwowngf → đường • nguwowif → người • quas → quá • giair → giải")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 4)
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
