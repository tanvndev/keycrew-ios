import SwiftUI
import KeyCrewCore

struct HomeView: View {
    @EnvironmentObject private var store: PreviewStore
    @Binding var selectedTab: AppTab

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    heroCard
                    privacyGrid
                    quickActions
                    noteCard
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("KeyCrew")
        }
    }

    private var heroCard: some View {
        VStack(spacing: 14) {
            Image("KeyCrewLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 112, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: Color.black.opacity(0.14), radius: 10, x: 0, y: 5)
                .accessibilityLabel("Logo KeyCrew với mèo Mực và Tí Dẻo")

            Text("Bàn phím tiếng Việt có bạn đồng hành")
                .font(.title3.bold())
                .multilineTextAlignment(.center)

            Text("Gõ Telex mượt mà như bàn phím quen tay trên iPhone, cùng \(store.selectedProfile.name) và các nhân vật phản ứng theo từng phím chạm.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .keyCrewGlassSurface(cornerRadius: 22)
    }

    private var privacyGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            privacyTile(icon: "iphone.radiowaves.left.and.right", title: "Rung Taptic tùy chọn", subtitle: "Gõ không cần Full Access; bật để mở rung")
            privacyTile(icon: "wifi.slash", title: "Không gọi mạng", subtitle: "Hoạt động hoàn toàn ngoại tuyến")
            privacyTile(icon: "doc.on.clipboard", title: "Không đọc bộ nhớ tạm", subtitle: "Không thu thập dữ liệu nhập")
            privacyTile(icon: "square.stack.3d.up.slash", title: "Không App Group", subtitle: "Cài đặt tách riêng an toàn")
        }
    }

    private func privacyTile(icon: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color("AccentColor"))
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var quickActions: some View {
        VStack(spacing: 10) {
            Button {
                selectedTab = .playground
            } label: {
                Label("Thử gõ tiếng Việt ngay", systemImage: "keyboard")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .keyCrewProminentButton()

            Button {
                selectedTab = .guide
            } label: {
                Label("Hướng dẫn bật bàn phím trên iPhone", systemImage: "gearshape")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .keyCrewSecondaryButton()
        }
    }

    private var noteCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Lưu ý về cài đặt độc lập", systemImage: "info.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color("AccentColor"))
            Text("Để bảo vệ quyền riêng tư tối đa và không dùng App Group, lựa chọn trong app chính chỉ dùng cho bản xem trước. Bạn có thể đổi nhân vật, giao diện, VI/EN và tắt hoạt ảnh trực tiếp ngay trên dải phím của KeyCrew trong Ghi chú.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
