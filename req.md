Cập nhật yêu cầu dự án KeyCrew. Nếu có điểm mâu thuẫn, ưu tiên nộiAnh dán nguyên prompt này vào Codex. Em chọn **bố cục QWERTY quen tay như iPhone**, nhưng giữ thiết kế riêng cho KeyCrew thay vì sao chép giao diện Apple 100%. Phần GitHub Actions có hai lựa chọn: **IPA chưa ký** để anh ký sau, hoặc **IPA đã ký Ad Hoc** nếu anh có tài khoản Apple Developer và đã đăng ký iPhone. citeturn178348122view1turn542277278view0

```text
Hãy trực tiếp triển khai hoặc cập nhật dự án KeyCrew trong thư mục hiện tại. Tôi dùng Arch Linux và sẽ build IPA bằng GitHub Actions trên macOS runner. Không giả định máy tôi có Xcode hoặc máy Mac.

Mục tiêu: Tôi tải IPA từ GitHub Actions, cài lên iPhone, bật KeyCrew trong Cài đặt, mở Ghi chú, chọn nhân vật và gõ “tieengs Vieetj” thành “tiếng Việt”. Nhân vật phải phản ứng theo từng phím bấm, kể cả lúc gõ dấu Telex.

Đừng chỉ đưa kế hoạch hoặc mã mẫu. Hãy tạo file thật, chạy các kiểm thử có thể chạy, sửa lỗi và bàn giao mã nguồn. Đọc AGENTS.md nếu có, kiểm tra git status và cấu trúc repo trước khi sửa. Giữ nguyên thay đổi của tôi. Nếu repo đã có KeyCrew, tận dụng mã hiện có thay vì tạo lại. Không tự push, không phát hành app, không tạo ZIP mã nguồn.

## 1. Bố cục bàn phím

Ưu tiên cảm giác gõ quen thuộc của bàn phím iPhone: thứ tự phím, vị trí ngón tay, độ rộng tương đối giữa các phím, khoảng cách hàng và thao tác giữ phím. Không sao chép giao diện Apple từng pixel, không trích xuất tài nguyên hệ thống, không dùng API riêng.

- Trong app KeyCrew, tạo màn hình so sánh để tôi gõ thử bằng bàn phím mặc định của iPhone và bàn phím KeyCrew. Với ô dùng bàn phím mặc định, giữ inputView mặc định. Có thể dùng inputAccessoryView để hiển thị nhân vật phía trên, nhưng không giả lập việc biết người dùng vừa bấm phím nào.
- Trong Ghi chú, ứng dụng chat và các app khác hỗ trợ bàn phím bên thứ ba, dùng Custom Keyboard Extension của KeyCrew. Không cố phủ nhân vật lên bàn phím hệ thống hoặc theo dõi lần bấm của bàn phím khác.
- Layout chữ: QWERTY 26 phím, ba hàng QWERTYUIOP / ASDFGHJKL / ZXCVBNM. Hàng giữa thụt vào cân đối. Hàng cuối có Shift bên trái và Xóa bên phải.
- Hàng chứcAnh tạo một thư mục trống tên `KeyCrew`, mở Codex trong thư mục đó rồi dán nguyên prompt dưới đây. Prompt này **bắt đầu từ số 0**, không cần dùng lại prompt cũ.

Em chọn bố cục QWERTY quen thuộc của iPhone, nhưng giữ giao diện riêng cho KeyCrew thay vì sao chép bàn phím Apple 100%. Phần GitHub Actions có hai chế độ: **IPA chưa ký** để anh ký sau và **IPA đã ký Ad Hoc** nếu anh có tài khoản Apple Developer cùng hồ sơ ký cho cả app và bàn phím. File chưa ký không cài trực tiếp được. citeturn178348122view0turn178348122view1turn542277278view0

```text
Hãy xây dựng từ đầu dự án KeyCrew trong thư mục hiện tại. Đây là một dự án mới, chưa có mã nguồn. Tôi dùng Arch Linux, không có máy Mac để build tại chỗ. Tôi sẽ đưa source lên GitHub và dùng GitHub Actions chạy trên macOS để tạo file IPA cho iPhone.

Hãy trực tiếp tạo file, viết mã, kiểm thử và sửa lỗi. Không chỉ đưa kế hoạch, hướng dẫn hoặc đoạn mã mẫu. Không yêu cầu tôi tạo project bằng Xcode trước.

## 1. Mục tiêu nghiệm thu

Tôi muốn thực hiện được quy trình sau:

1. Đưa repo lên GitHub, vào Actions và chạy workflow thủ công.
2. Tải file IPA từ Artifacts. Nếu IPA chưa ký, tôi sẽ ký lại trước khi cài.
3. Cài KeyCrew lên iPhone, mở app và xem hướng dẫn bật bàn phím.
4. Vào Cài đặt → Cài đặt chung → Bàn phím → Bàn phím → Thêm bàn phím mới → KeyCrew.
5. Mở Ghi chú, chuyển sang KeyCrew bằng nút quả địa cầu.
6. Gõ `tieengs Vieetj` và nhận được `tiếng Việt`.
7. Đổi giữa mèo Mực và nhân vật Tí Dẻo ngay trên bàn phím. Mỗi lần chạm phím, nhân vật phản ứng theo vị trí phím vừa nhấn.
8. Gõ tiếng Việt, chuyển nhân vật và đổi giao diện mà không cần bật “Cho phép truy cập đầy đủ”.

Ưu tiên hoàn thành luồng này trước mọi tính năng phụ.

## 2. Quy tắc làm việc

- Kiểm tra thư mục hiện tại, git status, AGENTS.md nếu có và các công cụ đã cài. Nếu thư mục trống, khởi tạo repo Git và cấu trúc dự án tại đây.
- Không ghi đè dữ liệu không liên quan. Không tự push, phát hành app, mua dịch vụ hoặc tạo tài khoản.
- Không yêu cầu tôi gửi mật khẩu Apple, chứng chỉ, khóa riêng hoặc GitHub Secrets trong chat.
- Không tự cài công cụ toàn hệ thống hoặc yêu cầu sudo. Nếu thiếu công cụ, dùng phương án kiểm thử phù hợp trong GitHub Actions và ghi rõ giới hạn.
- Nếu phải chọn giữa nhiều giải pháp, ưu tiên cách đơn giản, dễ bảo trì và dễ build trên GitHub.
- Chỉ hỏi tôi nếu có vấn đề thực sự chặn việc triển khai. Thiếu Apple Developer Team ID hoặc chứng chỉ không được làm chậm việc xây dựng bản chưa ký.

## 3. Kiến trúc dự án iOS

- Tên sản phẩm: KeyCrew.
- Nền tảng: iPhone, iOS 16 trở lên.
- SwiftUI cho app chính. UIKit cho bàn phím để kiểm soát layout, thao tác chạm và độ trễ.
- Tạo 2 target:
  + KeyCrew: ứng dụng chính.
  + KeyCrewKeyboard: Custom Keyboard Extension dùng UIInputViewController.
- App chính phải nhúng extension đúng cách để IPA chứa:
  Payload/KeyCrew.app/PlugIns/KeyCrewKeyboard.appex
- Tạo Swift Package cục bộ KeyCrewCore, không phụ thuộc UIKit hoặc SwiftUI, dùng cho logic Telex, trạng thái nhập liệu và các unit test chạy trên Linux.
- Tách riêng bộ gõ, layout, xử lý phím, quản lý nhân vật, hoạt ảnh và cài đặt.
- Dùng XcodeGen với project.yml làm nguồn cấu hình chính. Tạo script sinh project và shared scheme KeyCrew. GitHub Actions phải tự sinh được project từ một fresh clone, không cần tôi mở Xcode hoặc sửa file thủ công.
- Cố định phiên bản XcodeGen tương thích. Chọn macOS runner và phiên bản Xcode có sẵn trên GitHub Actions theo tài liệu hiện hành. In phiên bản thực tế vào log.
- Bundle ID mẫu: com.example.keycrew và com.example.keycrew.keyboard. Cho phép đổi bundle ID gốc bằng cấu hình CI. ID extension phải dùng đúng tiền tố của app chính.
- Không hardcode Apple Developer Team ID, chứng chỉ hay provisioning profile.
- Tạo đầy đủ Info.plist, cấu hình extension, asset catalog, biểu tượng app nguyên bản và tài nguyên cần thiết. Không để file rỗng, TODO hoặc mock thay thế chức năng chính.

## 4. Bố cục và cảm giác gõ trên iPhone

Mục tiêu là người đang dùng bàn phím iPhone có thể chuyển sang KeyCrew mà không phải học lại vị trí phím.

Trong app chính, có thể dùng bàn phím hệ thống cho các ô nhập thông thường. Khi sử dụng KeyCrew trong app khác, phải dùng Custom Keyboard Extension riêng. Không cố gắn lớp phủ lên bàn phím Apple, theo dõi phím của bàn phím khác hoặc dùng API riêng.

Thiết kế một giao diện riêng của KeyCrew, giữ bố cục và thao tác quen thuộc của iPhone nhưng không sao chép chính xác giao diện độc quyền, hình ảnh hoặc tài nguyên của Apple.

Bố cục mặc định:
- Hàng 1: Q W E R T Y U I O P.
- Hàng 2: A S D F G H J K L, căn giữa và lệch nửa phím so với hàng 1.
- Hàng 3: Shift, Z X C V B N M, Backspace.
- Hàng 4: 123, phím chuyển bàn phím khi cần, dấu cách, Return.
- Có trang số và ký hiệu, chuyển qua lại bằng 123, #+= và ABC.
- Đặt nút VI/EN và nút đổi nhân vật ở dải phía trên hoặc trong menu nhỏ, không làm xáo trộn vị trí các phím chữ.
- Dùng màu nền trung tính, phím sáng, điểm nhấn xanh ngọc và kiểu bo góc riêng của KeyCrew. Có chế độ sáng/tối theo hệ thống.
- Không thêm hàng số cố định phía trên QWERTY ở chế độ mặc định.

Thao tác:
- Shift một lần để viết hoa ký tự tiếp theo; nhấn đúp để bật Caps Lock.
- Nhấn giữ Backspace để xóa liên tục. Dừng ngay khi nhả hoặc hủy thao tác.
- Hỗ trợ giữ và kéo trên phím cách để di chuyển con trỏ nếu triển khai ổn định bằng API công khai. Nếu chưa ổn định, ưu tiên phím cách hoạt động chính xác.
- Hỗ trợ đổi bàn phím qua needsInputModeSwitchKey và handleInputModeList(from:with:). Không hiện trùng nút quả địa cầu trên iPhone đã có nút hệ thống.
- Dùng textDocumentProxy để nhập, xóa và di chuyển con trỏ.
- Điều chỉnh nhãn Return theo returnKeyType khi phù hợp. Không giả định nhấn Return luôn gửi tin nhắn.
- Hỗ trợ ô nhập thông thường, email và URL. Cho phép tắt Telex nhanh khi gõ địa chỉ hoặc mã.
- Không hiện nút microphone giả, không mô phỏng chức năng đọc chính tả hoặc gợi ý của Apple nếu chưa triển khai.
- Bố cục phải thích ứng với chiều rộng thực tế, màn hình dọc/ngang, iPhone nhỏ/lớn, vùng an toàn và thay đổi kích thước.
- Không dùng tọa độ phím cố định theo một mẫu iPhone. Tính kích thước từ vùng hiển thị thực tế.
- Tối ưu vùng chạm để gõ nhanh, không bỏ phím, không nhập hai lần và không để hoạt ảnh cản thao tác.
- Hỗ trợ VoiceOver bằng nhãn trợ năng tiếng Việt cho phím chức năng.

## 5. Bộ gõ tiếng Việt Telex

Triển khai bộ gõ thật trong KeyCrewCore, không dùng bảng thay thế vài từ mẫu.

Hỗ trợ:
- aa → â, aw → ă, ee → ê, oo → ô, ow → ơ, uw → ư, dd → đ.
- s, f, r, x, j để đặt dấu thanh.
- z để bỏ dấu; ghi rõ quy tắc xử lý dấu thanh và dấu tạo nguyên âm.
- Đặt dấu trước hoặc sau phụ âm cuối, đổi dấu, gõ hoa, cụm nguyên âm, qu/gi, ươ.
- Xử lý phím lặp để có thể nhập lại ký tự gốc khi cần.
- Chế độ EN nhập nguyên văn, không áp dụng Telex.
- Chuẩn hóa Unicode phù hợp và xử lý theo Character, không xóa sai do đếm byte.
- Chỉ giữ từ đang gõ trong bộ nhớ tạm. Không lưu lịch sử nhập liệu.

An toàn khi thao tác với văn bản:
- Chỉ thay thế đoạn văn bản mà bộ gõ xác nhận vừa nhập và còn khớp với ngữ cảnh trước con trỏ.
- Khi người dùng đổi ô nhập, chọn văn bản, di chuyển con trỏ, đổi ngôn ngữ hoặc ứng dụng tự sửa nội dung, phải hủy trạng thái cũ nếu không còn khớp.
- Nếu không có đủ ngữ cảnh, không xóa phần văn bản trước con trỏ để đoán. Ưu tiên nhập an toàn.
- Tách logic xử lý khỏi UIKit qua một interface để có thể dùng text proxy giả lập trong test.
- Xử lý việc xóa, nhập lại và chuyển giữa VI/EN mà không làm mất từ vừa gõ.

Viết unit test tối thiểu cho các trường hợp:

tieengs Vieetj       → tiếng Việt
Tooi yeeu Vieetj Nam → Tôi yêu Việt Nam
ddawng               → đăng
dduwowngf            → đường
nguwowif             → người
quas                 → quá
giair                → giải
chaof                → chào
xin chaof, anh Taan! → xin chào, anh Tân!

Bổ sung test cho đổi dấu, bỏ dấu, phím lặp, chữ hoa, xóa liên tục, dấu câu, số, nhập tiếng Anh, di chuyển con trỏ, chọn văn bản, ngữ cảnh bị cắt ngắn và ngữ cảnh nil.

Ghi rõ trong README các quy tắc Telex đã hỗ trợ và trường hợp còn hạn chế.

## 6. Nhân vật hoạt hình tương tác

Đây là tính năng chính của KeyCrew. Người dùng có thể chọn nhiều nhân vật, không giới hạn ở mèo.

Tạo hệ thống nhân vật có thể mở rộng. Mỗi nhân vật có ID, tên, hình dáng, hoạt ảnh nghỉ, phản ứng khi gõ, xóa, dấu cách và Return. Thêm nhân vật mới không được yêu cầu sửa bộ gõ Telex.

Bản đầu có ít nhất 2 nhân vật nguyên bản:

1. Mực:
- Mèo đen đeo khăn xanh ngọc, mắt biểu cảm, chớp mắt và vẫy đuôi.
- Khi bấm phím bên trái, mèo vươn chân về bên trái. Khi bấm phím bên phải, mèo vươn chân về bên phải.
- Khi nghỉ, mèo đặt hai chân lên mép bàn phím.

2. Tí Dẻo:
- Nhân vật phiêu lưu có cánh tay co giãn, kiểu tóc, trang phục và phụ kiện riêng.
- Khi chạm phím, cánh tay kéo dài từ vai đến tâm phím, bàn tay chạm phím rồi thu về.
- Có thể lấy cảm hứng từ cơ chế tay co giãn trong ảnh tham khảo, nhưng không sao chép Luffy, One Piece, PawCat, logo, trang phục hoặc hình ảnh có bản quyền.

Yêu cầu hoạt ảnh:
- Nhân vật nằm ở dải phía trên bàn phím, chiếm ít chiều cao. Có nút thu gọn dải này.
- Lớp hoạt ảnh được phép vươn xuống vùng phím nhưng không được nhận sự kiện chạm. Không vẽ ra ngoài vùng extension.
- Tính đích từ tâm phím thực tế sau khi layout. Chuyển tọa độ phím về cùng hệ tọa độ với lớp hoạt ảnh.
- Mỗi lần chạm phím vật lý trên giao diện chỉ kích hoạt một phản ứng, kể cả phím đặt dấu Telex. Không kích hoạt thêm hoạt ảnh khi bộ gõ thay thế chữ.
- Khi người dùng gõ nhanh, không chờ hoạt ảnh trước kết thúc mới xử lý phím tiếp theo. Không xếp hàng hoạt ảnh gây trễ.
- Dùng Core Animation, CALayer, CAShapeLayer hoặc giải pháp tương đương. Tái sử dụng layer, giới hạn hiệu ứng đồng thời và dừng hoạt ảnh khi bàn phím biến mất.
- Tôn trọng Reduce Motion. Có tùy chọn tắt hoạt ảnh hoàn toàn.
- Tạo hình nhân vật bằng tài nguyên nội bộ hoặc hình vẽ nguyên bản nhiều lớp. Không dùng emoji làm nhân vật chính, không tải ảnh khi chạy.
- Không để nhân vật hoặc cánh tay che chữ quá lâu, cản thao tác hay làm phím bị thay đổi vị trí khi gõ.

## 7. App chính và quyền riêng tư

App chính bằng tiếng Việt, có:
- Màn hình xem trước nhân vật và bàn phím.
- Màn hình chọn nhân vật để thử.
- Ô gõ thử, có hướng dẫn chuyển sang KeyCrew bằng nút quả địa cầu.
- Hướng dẫn kích hoạt bàn phím trên iPhone.
- Giải thích rõ iOS sẽ chuyển về bàn phím hệ thống trong ô mật khẩu và một số app có thể chặn bàn phím bên thứ ba.

Trong extension:
- Cho phép đổi nhân vật, đổi chủ đề, chuyển VI/EN, tắt hoạt ảnh và thu gọn dải nhân vật.
- Lưu riêng các cài đặt không nhạy cảm như ID nhân vật, chủ đề, ngôn ngữ và trạng thái hoạt ảnh.
- Đặt RequestsOpenAccess = false trong đúng phần NSExtensionAttributes.
- Không yêu cầu Full Access, không dùng App Group, không đọc clipboard, không dùng microphone.
- Không có quảng cáo, analytics, API mạng, máy chủ, đăng nhập hoặc tài khoản người dùng.
- Không ghi văn bản người dùng gõ vào console, log, file, UserDefaults, crash report hoặc dữ liệu thống kê.
- Do không dùng App Group, không giả định lựa chọn trong app chính tự đồng bộ sang extension. Ghi rõ đâu là bản xem trước và đâu là cài đặt thực tế của bàn phím.

## 8. GitHub Actions — bắt buộc tạo IPA từ repo mới

Tạo hai workflow:

A. .github/workflows/ci.yml
- Chạy khi push và pull request.
- Chạy `swift test` cho KeyCrewCore trên Linux với Swift toolchain tương thích.
- Trên macOS, sinh project bằng XcodeGen, kiểm tra scheme, build app và extension cho iOS Simulator không cần ký.
- Chạy các test iOS nếu có.
- Không dùng signing secrets trong workflow pull request.

B. .github/workflows/build-ipa.yml
- Chạy thủ công bằng workflow_dispatch.
- Có input `signing_mode` dạng choice, gồm `unsigned` và `ad_hoc`, mặc định `unsigned`.
- Có input hoặc repository variable để đổi bundle ID gốc và build number.
- Chạy trên GitHub-hosted macOS runner. Không phụ thuộc vào máy Mac của tôi.
- Dùng phiên bản actions còn được hỗ trợ, có quyền tối thiểu `contents: read`.
- Từ fresh clone: checkout → kiểm tra toolchain → tạo project → chạy test → build Release cho thiết bị iOS thật → kiểm tra IPA → upload artifact.
- Không dùng bản build iOS Simulator để đóng gói IPA.
- Tách logic build, signing và kiểm tra IPA thành script có thể đọc và chạy lại. Dùng `set -euo pipefail` cho shell script phù hợp.

Chế độ unsigned:
- Không cần Apple Developer Team ID, certificate hoặc provisioning profile.
- Build Release cho SDK iphoneos và destination generic/platform=iOS, tắt code signing bằng các build setting phù hợp.
- Lấy đúng KeyCrew.app từ build products, xác minh có extension bên trong.
- Tạo thư mục Payload, đưa KeyCrew.app vào và đóng gói thành KeyCrew-unsigned.ipa.
- Không dùng `xcodebuild -exportArchive` để giả định có thể xuất IPA chưa ký.
- Ghi rõ đây là IPA chưa ký, không thể cài trực tiếp. Công cụ ký lại phải hỗ trợ ký cả app chính và keyboard extension.

Chế độ ad_hoc:
- Chỉ chạy theo yêu cầu thủ công, không chạy trong pull request.
- Sử dụng GitHub Secrets cho thông tin nhạy cảm. Đề xuất các tên sau:
  APPLE_TEAM_ID
  BUILD_CERTIFICATE_BASE64
  P12_PASSWORD
  APP_PROFILE_BASE64
  KEYBOARD_PROFILE_BASE64
  KEYCHAIN_PASSWORD
- Dùng chứng chỉ Apple Distribution dạng .p12 và 2 provisioning profile Ad Hoc riêng, một cho app chính, một cho keyboard extension.
- Kiểm tra các secrets bắt buộc trước khi build. Nếu thiếu, báo tên cấu hình bị thiếu nhưng không in giá trị.
- Tạo keychain tạm, nhập chứng chỉ và cài provisioning profile trên runner.
- Đọc metadata của profile để xác minh đúng team, bundle ID, loại profile và thời hạn. Không in khóa, mật khẩu, nội dung profile hoặc danh sách UDID vào log.
- Cấu hình ký riêng cho từng target. Không áp dụng cùng một provisioning profile cho cả app và extension.
- Archive cho thiết bị iOS thật, sau đó dùng xcodebuild -exportArchive với ExportOptions.plist phù hợp phiên bản Xcode đã chọn.
- Cấu hình mapping provisioningProfiles cho đúng cả hai bundle ID.
- Xuất KeyCrew-ad-hoc.ipa. Kiểm tra chữ ký app và extension bằng codesign, kiểm tra profile được nhúng và bundle ID khớp nhau.
- Dọn keychain và profile tạm kể cả khi job lỗi.
- Nếu ký thất bại, báo lỗi thật. Không tự chuyển sang unsigned rồi báo thành công.

Kiểm tra IPA ở cả hai chế độ:
- IPA mở được dưới dạng ZIP hợp lệ.
- Có Payload/KeyCrew.app/Info.plist.
- Có Payload/KeyCrew.app/PlugIns/KeyCrewKeyboard.appex/Info.plist.
- Có executable của cả app và extension, đúng nền tảng thiết bị iOS và kiến trúc arm64, không phải simulator.
- Extension point là com.apple.keyboard-service.
- Bundle ID extension đúng tiền tố của app chính.
- RequestsOpenAccess là false.
- Không chứa certificate, private key, file .p12, secrets hoặc file cấu hình ký tạm.
- Tạo SHA-256 cho IPA.
- Upload IPA và checksum bằng actions/upload-artifact. Đặt tên artifact rõ ràng theo chế độ ký và build number, ví dụ KeyCrew-unsigned-123 hoặc KeyCrew-ad-hoc-123.
- Không tự đăng GitHub Release, không upload TestFlight và không public IPA.

## 9. Kiểm thử trong môi trường Arch Linux

- Nếu có Swift toolchain, chạy `swift test` ngay tại máy và sửa đến khi test đạt.
- Kiểm tra YAML, plist, shell script, đường dẫn target và cấu trúc project bằng công cụ sẵn có.
- Nếu có actionlint, shellcheck hoặc công cụ tương đương, dùng chúng để kiểm tra workflow và script.
- Nếu không có Xcode, không tuyên bố app đã build thành công. Ghi rõ phần nào chỉ được kiểm tra tĩnh, phần nào phải chờ GitHub Actions.
- Không tạo IPA giả hoặc file rỗng để coi như hoàn thành.
- Nếu có quyền truy cập repo và GitHub CLI đã đăng nhập, vẫn không tự push hoặc kích hoạt workflow khi tôi chưa cho phép.

## 10. Tài liệu bàn giao

Viết README.md bằng tiếng Việt, đủ để tôi làm theo từ Arch Linux mà không cần hỏi lại:

1. Cấu trúc thư mục và vai trò từng target.
2. Cách chạy test Telex trên Linux.
3. Cách tạo repo GitHub và push source bằng lệnh Git.
4. Cách vào GitHub → Actions → Build IPA → Run workflow → unsigned.
5. Cách tải artifact và lấy file IPA bên trong.
6. Phân biệt IPA unsigned và IPA Ad Hoc. Nêu rõ điều kiện để cài từng loại.
7. Nếu tôi có Apple Developer Program: cách đăng ký iPhone, tạo 2 App ID, chuẩn bị chứng chỉ và 2 profile Ad Hoc, cấu hình GitHub Secrets. Có lệnh Base64 phù hợp Arch Linux, không in dữ liệu nhạy cảm ra log.
8. Cách đổi bundle ID mẫu sang ID của tôi.
9. Cách bật KeyCrew trên iPhone và chuyển sang bàn phím này trong Ghi chú.
10. Cách đọc log GitHub Actions và xử lý lỗi thường gặp: thiếu scheme, sai bundle ID, thiếu extension, lỗi signing, profile không khớp hoặc IPA chứa simulator binary.

Tạo thêm docs/iphone-test-checklist.md với các bước kiểm tra trên iPhone thật:
- Gõ Telex nhanh, gõ tiếng Anh, đổi VI/EN.
- Đổi Mực và Tí Dẻo ngay trên bàn phím.
- Nhấn các phím ở hai mép, kiểm tra đích hoạt ảnh.
- Giữ xóa, đổi Shift/Caps Lock, chuyển số và ký hiệu.
- Xoay màn hình, bật Dark Mode và Reduce Motion.
- Chuyển sang ô mật khẩu rồi quay lại ô nhập thường.
- Xác minh bàn phím vẫn hoạt động khi không bật Full Access.

## 11. Điều kiện hoàn thành

Không dừng ở việc tạo khung project. Hãy hoàn thiện MVP thật, có bộ gõ Telex, bàn phím sử dụng được, hai nhân vật có hoạt ảnh, app hướng dẫn và GitHub Actions tạo IPA.

Không tạo ZIP mã nguồn. Giữ toàn bộ dự án trong thư mục hiện tại.

Khi kết thúc, báo cáo bằng tiếng Việt:
- Đã tạo và triển khai những gì.
- Các file quan trọng cần xem.
- Lệnh kiểm thử đã chạy, kết quả thực tế và số test đạt/trượt.
- Phần còn lỗi hoặc chưa xác minh trên Xcode/iPhone.
- Những lệnh Git tôi cần chạy tiếp để đưa source lên GitHub.
- Cách chạy workflow unsigned lần đầu mà không cần signing secrets.
- Nếu workflow lỗi, chỉ rõ tôi cần gửi phần log nào để bạn sửa tiếp.

Bắt đầu kiểm tra môi trường và triển khai ngay.
