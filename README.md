# KeyCrew

Bàn phím tiếng Việt Telex cho iPhone (iOS 16+) với nhân vật hoạt hình tương tác **Mực** (mèo đen đeo khăn xanh ngọc) và **Tí Dẻo** (nhà thám hiểm cam tay co giãn), ưu tiên quyền riêng tư tuyệt đối (**không yêu cầu Full Access**, **không dùng App Group**, **không gọi mạng**).

---

## 1. Cấu trúc thư mục và vai trò từng target

```text
keycrew-ios/
├── project.yml                         # Nguồn cấu hình duy nhất cho XcodeGen
├── KeyCrewCore/                        # Swift Package thuần Foundation (test được trên Linux)
│   ├── Package.swift
│   ├── Sources/KeyCrewCore/
│   │   ├── TextDocumentProxyLike.swift # Giao diện trừu tượng hóa UITextDocumentProxy
│   │   ├── TelexEngine.swift           # Bộ gõ tiếng Việt Telex (NFC, xử lý theo Character)
│   │   ├── InputSessionController.swift# Bộ đệm từ tạm & kiểm tra an toàn ngữ cảnh
│   │   ├── KeyboardLayoutModel.swift   # Tính hình học phím QWERTY / 123 / #+=
│   │   ├── CharacterCatalog.swift      # Danh mục nhân vật mở rộng (Mực, Tí Dẻo)
│   │   ├── KeyboardTheme.swift         # Bảng màu sáng/tối/Kem dịu/Ngọc trầm
│   │   └── KeyboardPreferences.swift   # Cấu hình không nhạy cảm (Codable)
│   └── Tests/KeyCrewCoreTests/         # Unit test Telex, proxy giả lập, layout, nhân vật
├── SharedKeyboardUI/                   # Giao diện UIKit + Core Animation dùng chung
│   ├── MascotRenderer.swift            # Giao thức renderer + MascotRegistry mở rộng
│   ├── MucCatMascotLayer.swift         # Nhân vật Mực (vẫy đuôi, chớp mắt, vươn chân)
│   ├── TiDeoMascotLayer.swift          # Nhân vật Tí Dẻo (cánh tay co giãn tới tâm phím)
│   ├── KeyCrewKeyboardView.swift       # Bàn phím đa chạm độ trễ thấp, VoiceOver
│   └── MascotAccessoryView.swift       # Dải nhân vật tĩnh cho ô so sánh bàn phím hệ thống
├── KeyCrew/                            # Target app chính (SwiftUI, iOS 16+)
│   ├── Info.plist
│   ├── Resources/Assets.xcassets/      # AppIcon, KeyCrewLogo, AccentColor
│   └── Sources/                        # Trang chủ, Thử gõ/So sánh, Nhân vật, Hướng dẫn
├── KeyCrewKeyboard/                    # Target Custom Keyboard Extension (.appex)
│   ├── Info.plist                      # com.apple.keyboard-service, RequestsOpenAccess=false
│   └── Sources/
│       ├── KeyboardViewController.swift
│       └── KeyboardSettingsStore.swift # Lưu cấu hình riêng trong sandbox extension
├── KeyCrewTests/                       # Target XCTest tích hợp trên iOS Simulator
├── scripts/
│   ├── generate-project.sh             # Sinh KeyCrew.xcodeproj + shared scheme (XcodeGen 2.49.1)
│   ├── build-ipa.sh                    # Build & đóng gói unsigned / ad_hoc IPA
│   ├── verify-ipa.sh                   # Kiểm tra ZIP, Info.plist, arm64 device, codesign, SHA-256
│   └── validate-repo.py                # Kiểm tra tĩnh plist, asset, YAML, script, hygiene
├── .github/workflows/
│   ├── ci.yml                          # Push/PR: test Linux + build/test iOS Simulator (không ký)
│   └── build-ipa.yml                   # Thủ công: xuất IPA unsigned hoặc ad_hoc
└── docs/
    └── iphone-test-checklist.md        # Danh sách kiểm thử trên iPhone thật
```

Trong file IPA cuối cùng, extension được nhúng đúng chuẩn:
`Payload/KeyCrew.app/PlugIns/KeyCrewKeyboard.appex`

### Quy tắc Telex đã hỗ trợ và giới hạn hiện tại

**Đã hỗ trợ:**
- Dấu tạo nguyên âm/phụ âm: `aa → â`, `aw → ă`, `ee → ê`, `oo → ô`, `ow → ơ`, `uw → ư`, `dd → đ`.
- Cụm móc kép: `uow → ươ` và `uwow → ươ` (`nguowif`/`nguwowif → người`, `dduwowngf → đường`, `nuowcs → nước`), `oaw → oă` (`hoawcj → hoặc`), `uaw → ưa` trừ sau `qu` (`muaw → mưa`, `quawng → quăng`).
- Dấu thanh: `s` (sắc), `f` (huyền), `r` (hỏi), `x` (ngã), `j` (nặng), đổi dấu trực tiếp (`hoafs → hoá`).
- Bỏ dấu thanh bằng `z` (giữ nguyên `â`, `ê`, `đ`...; nếu từ chưa có dấu thanh thì `z` nhập ký tự `z`).
- Gõ dấu tự do trước hoặc sau phụ âm cuối hợp lệ (`c, ch, m, n, ng, nh, p, t`), ví dụ `tiengse → tiếng`, `Vieejt → Việt`.
- Đặt dấu thanh kiểu mới (`hoà`, `hoá`, `hoè`, `thuý`), tôn trọng phụ âm đầu `qu`/`gi` (`quá`, `giải`, `gì`, `giường`) và cụm `ươ`.
- Phím lặp hoàn tác: `aaa → aa`, `eee → ee`, `ooo → oo`, `aww → aw`, `oww → ow`, `uww → uw`, `ddd → dd`, `ass → as`.
- Giữ nguyên hoa/thường (`TIEENGS VIEETJ → TIẾNG VIỆT`, `Taan → Tân`).
- Chế độ `EN` nhập nguyên văn; chuẩn hóa Unicode **NFC** và thao tác theo `Character`.
- Chỉ lưu từ đang gõ trong bộ nhớ tạm. Nếu ngữ cảnh `documentContextBeforeInput` là `nil`, bị cắt ngắn, người dùng chọn văn bản hoặc di chuyển con trỏ, KeyCrew reset bộ đệm và **không xóa mù**.

**Giới hạn hiện tại:**
- Ký tự `w` đứng một mình giữ nguyên là `w` (không tự đổi thành `ư`) để giảm gõ nhầm từ ngoại lai/URL.
- Chưa có gợi ý từ, sửa chính tả tự động hoặc gõ tắt.
- `z` chỉ bỏ dấu thanh; muốn bỏ dấu mũ/móc/gạch ngang hãy dùng Backspace hoặc lặp phím (`aaa`, `oww`, `ddd`).
- Các từ tiếng Anh có lặp `aa/ee/oo/dd` khi đang ở chế độ `VI` sẽ bị biến đổi theo Telex — hãy chạm nút `VI/EN` (hoặc gõ trong ô Email/URL) để tắt Telex tạm thời.
- `gi`/`qu` ở vài trường hợp hiếm không theo quy tắc chính tả phổ thông sẽ được giữ nguyên an toàn thay vì đoán.

---

## 2. Cách chạy test Telex trên Arch Linux

Nếu máy bạn đã cài Swift toolchain:

```bash
swift test --package-path KeyCrewCore
```

Nếu chưa cài Swift trên Linux, bạn vẫn có thể kiểm tra tĩnh toàn bộ cấu hình, plist, assets, YAML và shell script bằng Python (có sẵn trên Arch Linux):

```bash
python3 scripts/validate-repo.py
for s in scripts/*.sh; do bash -n "$s"; done
```

Bộ unit test đầy đủ của `KeyCrewCore` sẽ tự động chạy trong job **KeyCrewCore Tests (Linux)** của `.github/workflows/ci.yml` mỗi khi push hoặc mở Pull Request.

---

## 3. Cách tạo repo GitHub và push source từ Arch Linux

1. Trên GitHub, tạo repository mới (ví dụ `keycrew-ios`, có thể để **Private**), **không** tích chọn tạo sẵn README hay `.gitignore`.
2. Trên máy Arch Linux, trong thư mục dự án:

```bash
git status
git add .
git commit -m "Initial KeyCrew iOS keyboard MVP"
git branch -M main
git remote add origin git@github.com:<TAI_KHOAN_CUA_BAN>/keycrew-ios.git
git push -u origin main
```

*(Nếu dùng HTTPS thay cho SSH: `git remote add origin https://github.com/<TAI_KHOAN_CUA_BAN>/keycrew-ios.git`.)*

---

## 4. Cách chạy workflow Build IPA (`unsigned`)

1. Mở repo trên GitHub → tab **Actions**.
2. Ở cột trái, chọn workflow **Build IPA**.
3. Bấm **Run workflow**.
4. Chọn:
   - `signing_mode`: **`unsigned`** (mặc định, không cần tài khoản Apple Developer hay GitHub Secrets).
   - `app_bundle_id`: để trống để dùng mặc định `com.example.keycrew` (hoặc biến repo `KEYCREW_APP_BUNDLE_ID`).
   - `build_number`: để trống để tự dùng `github.run_number`.
5. Bấm **Run workflow** và chờ runner `macos-26` hoàn tất.

---

## 5. Cách tải Artifact và lấy file `.ipa`

1. Khi job **Build KeyCrew IPA (unsigned)** hiện dấu tích xanh, bấm vào lần chạy đó.
2. Cuộn xuống mục **Artifacts**.
3. Tải file nén có tên dạng `KeyCrew-unsigned-<build_number>` (hoặc `KeyCrew-ad-hoc-<build_number>`).
4. Giải nén trên Arch Linux:

```bash
unzip KeyCrew-unsigned-1.zip -d ./out
ls -lh ./out
sha256sum -c ./out/KeyCrew-unsigned.ipa.sha256
```

Bên trong gồm: `KeyCrew-unsigned.ipa` và `KeyCrew-unsigned.ipa.sha256`.

---

## 6. Phân biệt IPA `unsigned` và IPA `ad_hoc`

| Loại | Điều kiện tạo | Có cài trực tiếp lên iPhone? | Ghi chú |
| --- | --- | --- | --- |
| **`KeyCrew-unsigned.ipa`** | Không cần tài khoản Apple Developer, không cần Secrets | **Không** | Phải ký lại bằng công cụ hỗ trợ ký **cả app chính và `KeyCrewKeyboard.appex`**. |
| **`KeyCrew-ad-hoc.ipa`** | Cần Apple Developer Program trả phí, đã đăng ký UDID iPhone, có chứng chỉ `.p12` + 2 profile Ad Hoc | **Có** (chỉ trên các iPhone có trong profile) | Ký sẵn chữ ký Distribution hợp lệ và nhúng `embedded.mobileprovision` cho cả app lẫn extension. |

---

## 7. Cấu hình `ad_hoc` khi có Apple Developer Program

1. **Đăng ký UDID iPhone:** vào *developer.apple.com → Certificates, Identifiers & Profiles → Devices* và thêm UDID của iPhone cần cài.
2. **Tạo 2 App ID riêng biệt (Explicit):**
   - App chính: ví dụ `com.yourname.keycrew` (không cần bật App Group).
   - Keyboard extension: bắt buộc có cùng tiền tố + `.keyboard`, ví dụ `com.yourname.keycrew.keyboard`.
3. **Tạo chứng chỉ Apple Distribution:** tải chứng chỉ, xuất sang file `.p12` kèm mật khẩu mạnh.
4. **Tạo 2 Provisioning Profile loại Ad Hoc:**
   - Profile 1 cho `com.yourname.keycrew`, chọn chứng chỉ Distribution và iPhone đã đăng ký.
   - Profile 2 cho `com.yourname.keycrew.keyboard`, chọn cùng chứng chỉ và cùng danh sách iPhone.
5. **Mã hóa Base64 trên Arch Linux** (dùng `-w 0` để tạo 1 dòng sạch, không in nội dung nhạy cảm ra terminal):

```bash
base64 -w 0 dist.p12 | tr -d '\n' > cert.b64
base64 -w 0 KeyCrew_App_AdHoc.mobileprovision | tr -d '\n' > app_profile.b64
base64 -w 0 KeyCrew_Keyboard_AdHoc.mobileprovision | tr -d '\n' > kb_profile.b64
```

*(Sau khi dán vào GitHub Secrets, hãy xóa các file `.b64`, `.p12`, `.mobileprovision` tạm khỏi máy hoặc cất ở nơi an toàn ngoài thư mục repo.)*

6. **Thêm GitHub Secrets** tại *Settings → Secrets and variables → Actions → New repository secret*:
   - `APPLE_TEAM_ID`: Team ID 10 ký tự.
   - `BUILD_CERTIFICATE_BASE64`: nội dung file `cert.b64`.
   - `P12_PASSWORD`: mật khẩu xuất `.p12`.
   - `APP_PROFILE_BASE64`: nội dung file `app_profile.b64`.
   - `KEYBOARD_PROFILE_BASE64`: nội dung file `kb_profile.b64`.
   - `KEYCHAIN_PASSWORD`: mật khẩu ngẫu nhiên cho keychain tạm trên runner.
7. Chạy **Actions → Build IPA → Run workflow → `signing_mode: ad_hoc`**.

Workflow sẽ xác minh metadata profile (team, bundle ID, loại Ad Hoc, hạn sử dụng) mà **không in UDID hay secrets**, archive Release, xuất IPA bằng `ExportOptions.plist` (`method: release-testing`), kiểm tra `codesign` cho cả app lẫn extension, rồi tự dọn keychain và profile tạm kể cả khi lỗi.

---

## 8. Cách đổi Bundle ID mẫu

Có 2 cách (không cần sửa mã Swift):

- **Cách nhanh khi chạy thủ công:** điền ô `app_bundle_id` trong form **Run workflow** (ví dụ `com.yourname.keycrew`). Script tự suy ra extension ID là `com.yourname.keycrew.keyboard`.
- **Cách cố định cho repo:** vào *Settings → Secrets and variables → Actions → Variables*, tạo biến `KEYCREW_APP_BUNDLE_ID` với giá trị ví dụ `com.yourname.keycrew`.

---

## 9. Cách bật KeyCrew trên iPhone và dùng trong Ghi chú

1. Cài KeyCrew lên iPhone và mở app một lần để xem hướng dẫn.
2. Vào **Cài đặt → Cài đặt chung → Bàn phím → Bàn phím → Thêm bàn phím mới… → KeyCrew**.
3. **Không cần bật “Cho phép truy cập đầy đủ”** — gõ tiếng Việt Telex, đổi Mực/Tí Dẻo, đổi chủ đề và tắt/bật hoạt ảnh đều hoạt động hoàn toàn ngoại tuyến.
4. Mở **Ghi chú**, chạm vào ô soạn thảo.
5. Chạm hoặc giữ nút **quả địa cầu** để chuyển sang **KeyCrew**.
6. Gõ `tieengs Vieetj` → nhận `tiếng Việt`.
7. Chạm tên **Mực** hoặc **Tí Dẻo** trên dải phía trên bàn phím để đổi nhân vật tức thì.

> Lưu ý: trong ô nhập mật khẩu, iOS luôn tự chuyển về bàn phím hệ thống; một số ứng dụng bảo mật/ngân hàng cũng có thể chặn bàn phím bên thứ ba. Do KeyCrew không dùng App Group, cài đặt trong app xem trước và cài đặt của bàn phím extension được lưu riêng.

---

## 10. Đọc log GitHub Actions và xử lý lỗi thường gặp

| Triệu chứng / lỗi | Nguyên nhân thường gặp | Cách xử lý |
| --- | --- | --- |
| `không tìm thấy shared scheme` | `project.yml` lỗi cú pháp hoặc bước `generate-project.sh` chưa chạy | Kiểm tra log bước `Generate Xcode project` và phiên bản XcodeGen in ra. |
| `CFBundleIdentifier ... không đúng tiền tố` | Extension ID không bắt đầu bằng `<app_bundle_id>.` | Đảm bảo chỉ đặt `app_bundle_id` gốc hợp lệ (VD: `com.yourname.keycrew`). |
| `thiếu PlugIns/KeyCrewKeyboard.appex` | Target `KeyCrewKeyboard` không được nhúng hoặc build lỗi | Xem lại log bước `Build, package, and verify IPA` ngay phía trên dòng lỗi. |
| `thiếu GitHub Secrets bắt buộc` | Chạy `ad_hoc` khi chưa thêm đủ 6 Secrets | Thêm đúng tên 6 Secrets nêu ở mục 7 hoặc chuyển `signing_mode` sang `unsigned`. |
| `TeamIdentifier không khớp` / `application-identifier không khớp` | Profile tạo nhầm Team hoặc nhầm Bundle ID (ví dụ dùng profile của app cho keyboard) | Kiểm tra lại cặp App ID + Profile 1 (`<id>`) và Profile 2 (`<id>.keyboard`). |
| `profile đã hết hạn` / `không phải Ad Hoc` | Dùng profile Development/App Store hoặc đã quá hạn | Xuất lại 2 profile **Ad Hoc** còn hạn có chứa UDID iPhone và cập nhật Base64. |
| `không tìm thấy chứng chỉ Apple Distribution` | File `.p12` chỉ chứa chứng chỉ Development hoặc sai `P12_PASSWORD` | Xuất lại `.p12` kèm khóa riêng của **Apple Distribution** và kiểm tra mật khẩu. |
| `là binary iOS Simulator` | Nhầm `-sdk iphonesimulator` | Kiểm tra log `Build Release (iphoneos, ...)`; script mặc định luôn dùng `-sdk iphoneos` và `generic/platform=iOS`. |
| Lỗi biên dịch Swift/UIKit | Khác biệt phiên bản Xcode / iOS SDK | Gửi đoạn log từ dòng `error:` đầu tiên trở đi kèm output bước `Inspect macOS & Xcode toolchain`. |
