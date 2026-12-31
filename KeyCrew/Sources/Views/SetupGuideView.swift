import SwiftUI
import UIKit

struct SetupGuideView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Section("Bước 1: Bật bàn phím KeyCrew trên iPhone") {
                    guideRow(number: "1", text: "Mở ứng dụng Cài đặt trên iPhone.")
                    guideRow(number: "2", text: "Chọn Cài đặt chung → Bàn phím → Bàn phím.")
                    guideRow(number: "3", text: "Chọn Thêm bàn phím mới → chọn KeyCrew trong mục Bàn phím bên thứ ba.")
                    guideRow(number: "4", text: "Bật thêm “Cho phép truy cập đầy đủ” nếu bạn muốn có rung Taptic khi gõ phím (không bật vẫn gõ tiếng Việt & đổi nhân vật bình thường).")

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    } label: {
                        Label("Mở trang cài đặt ứng dụng", systemImage: "arrow.up.right.square")
                    }
                }

                Section("Bước 2: Chuyển sang KeyCrew khi gõ") {
                    guideRow(number: "1", text: "Mở Ghi chú (hoặc ứng dụng nhắn tin) và chạm vào ô nhập.")
                    guideRow(number: "2", text: "Chạm hoặc giữ nút quả địa cầu để chuyển sang KeyCrew.")
                    guideRow(number: "3", text: "Gõ thử: tieengs Vieetj → tiếng Việt.")
                    guideRow(number: "4", text: "Chạm tên nhân vật (Mực / Tí Dẻo) ngay trên dải bàn phím để đổi tức thì.")
                }

                Section("Giới hạn hệ thống iOS cần biết") {
                    Label {
                        Text("Trong ô nhập mật khẩu hoặc dữ liệu bảo mật, iOS sẽ tự động chuyển về bàn phím hệ thống để bảo vệ bạn.")
                            .font(.subheadline)
                    } icon: {
                        Image(systemName: "key.fill")
                            .foregroundStyle(Color("AccentColor"))
                    }

                    Label {
                        Text("Một số ứng dụng ngân hàng hoặc game có thể chặn bàn phím bên thứ ba.")
                            .font(.subheadline)
                    } icon: {
                        Image(systemName: "exclamationmark.shield")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Quyền riêng tư của KeyCrew") {
                    privacyItem("Truy cập đầy đủ chỉ dùng duy nhất để iOS cho phép kích hoạt bộ rung Taptic Engine khi bấm phím.")
                    privacyItem("Không dùng App Group, nên cài đặt trong app xem trước và trong bàn phím được lưu tách riêng.")
                    privacyItem("Không đọc clipboard, không dùng micro, không gửi dữ liệu ra mạng.")
                    privacyItem("Không ghi văn bản bạn gõ vào log, tệp tin hay báo cáo lỗi.")
                }
            }
            .navigationTitle("Hướng dẫn")
        }
    }

    private func guideRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color("AccentColor"), in: Circle())
            Text(text)
                .font(.subheadline)
        }
        .padding(.vertical, 2)
    }

    private func privacyItem(_ text: String) -> some View {
        Label {
            Text(text)
                .font(.subheadline)
        } icon: {
            Image(systemName: "checkmark.shield.fill")
                .foregroundStyle(Color("AccentColor"))
        }
    }
}
