# 11 · Kiểm thử Phase 07

## Tự động

| Kiểm tra | Kết quả |
|---|---|
| flutter pub get, sau đó --enforce-lockfile | Thành công với lockfile trong Git |
| dart format lib test | 32 tệp, lần kiểm tra cuối không cần định dạng lại |
| flutter analyze --no-pub | Không có vấn đề |
| flutter test --no-pub --reporter expanded | 33/33 đạt, gồm 11 kiểm thử domain và 22 trường hợp trong widget_test.dart |
| python3 scripts/tests/test_infra.py | 22/22 đạt trên cấu trúc mô phỏng, gồm thay đổi ARB và bỏ qua mã dịch sinh tự động |
| bash -n cho bốn script đã sửa, node --check cho media.js | Đạt |
| flutter build web --release | Đạt với cấu hình mặc định và cấu hình DEMO_MODE=true tách riêng |

[Kiểm thử domain](../../frontend/test/domain_test.dart) kiểm tra mặc định và thay đổi sở thích, breakpoint, email, mật khẩu, username, mã mô phỏng, lời mời, quyền xem ảnh, người nhận, giới hạn caption, phản ứng, thông báo và phiên. [Kiểm thử widget](../../frontend/test/widget_test.dart) đi qua các màn hình, kiểm tra biểu mẫu và guard, gửi, thiết bị, đăng xuất, kiểm tra byte ảnh thay đổi sau xoay, lật và kích thước khi zoom.

## Ma trận giao diện

- Chạy widget với hai cấu hình tối/Việt và sáng/Anh tại 320×568, 360×800, 390×844, 430×932, 768×1024, 1024×768, 1366×768, 1440×900, 1920×1080 và 844×390. Đã sửa lỗi tràn logo ở 320, 1024 và 1366 px. Không còn RenderFlex overflow trong bộ test. Có ca riêng ở 320 px, chữ 130% và giảm chuyển động.
- Kiểm tra trực quan trên Google Chrome headless, viewport desktop 1440×900 và mô phỏng điện thoại 390×844. [Bộ 26 ảnh chụp](00_INDEX.md) gồm 12 màn hình mỗi kích thước và hai ảnh tiếng Anh giao diện sáng. Đã kiểm tra khoảng cách, bố cục, font, căn ảnh, màu sắc, hover và các trạng thái nút. Đã điều chỉnh nút Gửi trên màn hình hẹp và dải bạn bè trên desktop.
- Chrome xác nhận thay đổi ngôn ngữ và theme còn sau reload, chế độ hệ thống phản hồi khi giả lập đổi màu hệ điều hành. Đã xem cây semantics, kiểm tra nhãn và thao tác bàn phím. Chưa đánh giá toàn bộ bằng trình đọc màn hình hay bàn phím ảo trên điện thoại thật.

## Luồng nghiệm thu

| Luồng | Cách xác minh |
|---|---|
| Welcome → Demo → Camera | Widget và Chrome ở hai kích thước |
| Chọn ảnh → chỉnh sửa → gửi → lịch sử | Chrome chọn WebP, xoay, nhập caption có dấu, chọn hai bạn, gửi, mở ảnh mới, lùi và tiến. Đối chiếu Feed, History và Profile. |
| Mời bạn, trạng thái chờ và chấp nhận lời mời | Widget và domain |
| Feed → chi tiết → phản ứng | Widget dùng phím mũi tên, mở ảnh, chọn tim, mở và đóng toàn màn hình |
| Đọc thông báo | Widget và domain theo dõi số chưa đọc |
| Hồ sơ → sửa → lưu | Widget kiểm tra dữ liệu sau lưu |
| Đổi ngôn ngữ, đổi theme | Widget và Chrome, gồm tải lại trang |
| Đăng xuất về Welcome | Widget kiểm tra mất phiên và có thể chọn demo lại |

## Media và điều hướng

Trên Chrome, getUserMedia nhận nguồn video mô phỏng. Trước thao tác mở camera không có track. Track chuyển từ live sang ended khi chụp hoặc chuyển sang Moments. Đã mở được Editor từ khung chụp. Mô phỏng NotAllowedError, NotFoundError, NotReadableError và kiểm tra thông báo. Đã kéo thả tệp có chữ ký sai và WebP hợp lệ, kiểm tra thông báo mất nháp sau reload Editor. Đã thử URL lạ, truy cập trực tiếp ảnh mẫu và mở Send thiếu ảnh. Không có lỗi console chưa xử lý trong hai lượt chạy hoàn chỉnh trên Chrome.

## Caddy

Thử với HTTP ở localhost:8080. Các đường dẫn `/`, `/camera`, `/moments/s0` và `/settings/privacy` trả 200 với cùng index.html. `/media.js` và `/main.dart.js` trả JavaScript. `/api/health` trả 200 JSON. `/internal/private`, `/api/unknown`, `/.env` và `/assets/missing.webp` trả 404. Chrome mở link camera bằng bản mặc định bị đưa về Welcome kể cả khi cài sẵn dấu phiên demo. Welcome và Login không có nút demo. Kiểm tra lại fingerprint sau build không cần biên dịch. Inode thư mục build/web trước và sau đều là 1325323 trên máy chạy.

## Chưa kiểm thử

Không dùng webcam cá nhân. Camera vật lý, đổi ống kính, đèn, Safari, Firefox, thiết bị cảm ứng thật, trình đọc màn hình, kiểm thử tải dài và nhiều người dùng còn cần đánh giá riêng. Không chạy kiểm thử API nghiệp vụ, build native hoặc thao tác dữ liệu thật.

## Hồi quy trình duyệt

[Script Chrome](../../scripts/tests/frontend_web.cjs) chạy độc lập với flutter test, dùng Playwright Core và profile mới. Đã xác minh luồng chọn tệp, xoay, gửi cho 8 bạn và lọc ảnh đã gửi. Xem [cách chạy](12_DEVELOPER_GUIDE.md).

Khi chạy đồng thời nhiều phiên headless trên máy phát triển, hai lượt thử hết thời gian chờ khởi tạo. Flutter debug server có ghi cảnh báo kết nối WebSocket của debugger. Đã chạy lại tuần tự. Đối với vùng cuộn của Flutter, lớp semantics có thể che điểm click của Playwright. Script lấy vị trí nút từ tên truy cập rồi nhấn tại tâm của nút. Các kiểm tra luồng thực tế vẫn dùng trình duyệt.

## Phase 07.1

Đã sửa deep link có bộ lọc, định dạng giờ và xử lý lỗi liệt kê camera. Build release đạt. 41 kiểm thử Flutter, 22 kiểm thử script và 2 kiểm thử adapter đạt. Đã kiểm tra Chrome và bổ sung hai ảnh Register. Hạ tầng local đang chờ quyền khởi động Docker. Merge đang chờ toàn bộ dependency Phase 06 trên main. Xem [kết quả, số đo và lệnh phục hồi](14_FINAL_UI_REVIEW.md) và [mapping DTO](15_API_INTEGRATION_READINESS.md).
