# Nhật ký Phase 07

## 01 · Kiểm tra đầu vào

- Đã xong việc fetch và đối chiếu Git. main chứa PR 2 đến e28aced. Phần còn lại của Phase 06 chưa merge. Nhánh mới xuất phát từ 70d7c17, cùng SHA với origin/feature/phase-06-database, cây sạch.
- Đang rà yêu cầu, kiến trúc Web, tài nguyên, điều kiện chạy thử.
- Màn hình 0/21. Chưa chạy kiểm thử Phase 07.
- Tiếp theo là nhận diện, dữ liệu demo, luồng ảnh, các màn hình, QA trình duyệt và bàn giao. Không chạy build native.

## 02 · Nền tảng

- Đã đọc quy tắc quyền xem, hồ sơ, OTP, giới hạn ảnh và caption. Đã kiểm tra hai trang tham khảo bằng Chromium, chuẩn bị logo, 5 font, 30 ảnh và 14 avatar WebP.
- Đã cài gói bằng pub và sinh bản dịch vi/en. Đã tách repository, fixtures, quy tắc nhập liệu và tùy chọn phiên.
- Đang nối UI và adapter trình duyệt. Chưa nghiệm thu màn hình hoặc chạy bộ test. Tiếp theo kiểm tra tương tác và responsive.

## 03 · Màn hình và luồng trạng thái

- Đã triển khai 21/21 màn hình trong mã nguồn, từ Splash đến Privacy, dùng GoRouter và Riverpod. Camera, file và kéo thả dùng adapter Web. Bộ cắt ảnh dùng cùng phép vẽ cho preview và ảnh đầu ra.
- dart analyze lib đạt. Bản demo khởi động trên 127.0.0.1:5173.
- Trong QA, phát hiện Splash thiếu delegate bản dịch trước khi nạp tùy chọn. Đã bổ sung. Đang kiểm tra lại trên Chromium.
- Chưa nghiệm thu. Tiếp theo chạy test tự động, kiểm thử trình duyệt, đo kích thước và kiểm tra bản mặc định với Caddy.

## 04 · Kiểm thử ban đầu

- 21 màn hình đã nối luồng. Đã sửa tràn logo ở 320, 1024 và 1366 px, điều hướng trực tiếp khi khởi động và nền ListTile.
- 31 kiểm thử Flutter và 22 kiểm thử script đạt. Bản demo release đã build ở thư mục riêng. Chrome desktop đã vào Demo, chọn file WebP và mở Editor.
- Đang thử camera mô phỏng, thao tác gửi ảnh, lưu tùy chọn và chụp ảnh màn hình. Chưa thử thiết bị vật lý.
- Tiếp theo kiểm tra build mặc định qua Caddy, hoàn thiện tài liệu và đối chiếu Git.

## 05 · Kiểm thử ảnh trên Chrome

- Chrome đã chọn WebP, xoay, xuất ảnh và mở trang Gửi ở 1440×900 và 390×844. Video mô phỏng chỉ mở sau thao tác người dùng. Track đã kết thúc khi chụp và khi chuyển mục. Ba lỗi quyền, thiếu thiết bị và thiết bị bận hiển thị riêng.
- Đã ghim nút gửi trên điện thoại khi đủ chiều cao, hỗ trợ kéo dải bạn bè bằng chuột, URL chi tiết và hiển thị phản ứng cá nhân. Hai kiểm thử mới về chữ 130% kèm giảm chuyển động và công cụ sửa ảnh đạt khi chạy riêng.
- Đang kiểm tra lại toàn bộ, build và xác minh Caddy. Vẫn chưa thử camera vật lý. Tiếp theo cập nhật ảnh và báo cáo.

## 06 · Xác nhận bản chạy

- Flutter analyze không có cảnh báo, 33/33 kiểm thử Flutter và 22/22 kiểm thử hạ tầng đạt. Build Web release có và không có DEMO_MODE thành công ở hai thư mục riêng. Đã xác nhận fingerprint khớp sau khi build, inode thư mục gắn vào Caddy giữ nguyên.
- Chrome đã chọn file, xoay, nhập caption, chọn hai bạn, gửi, mở History và điều hướng lùi/tiến qua ảnh mới trên cả desktop lẫn mobile. Đã thử kéo thả tệp hỏng và WebP hợp lệ, tải lại, đường dẫn lạ, theme hệ thống và lưu ngôn ngữ.
- Đã lưu 26 ảnh WebP demo. Đã commit phần ứng dụng. Đang hoàn thiện kiểm thử tái lập, tài liệu và kiểm tra Git trước khi push. Chưa kiểm thử thiết bị thật hoặc trình duyệt ngoài Chrome.

## 07 · Bàn giao

- Đã hoàn tất 21 màn hình và hồ sơ thiết kế. 33 kiểm thử Flutter, 22 kiểm thử script và bài hồi quy Chrome độc lập đều đạt. Kiểm tra đường dẫn tài liệu, git diff --check, chữ ký secret và tệp sinh tự động không phát hiện vấn đề trong thay đổi.
- Bản demo phục vụ ở 5173. Bản mặc định tại 8080. Bốn container Moment giữ nguyên ID và trạng thái healthy.
- Phạm vi còn lại tại thời điểm ghi commit tài liệu là push duy nhất feature/phase-07-flutter-web-ui và xác minh SHA với GitHub. Có thể đối chiếu bằng git rev-parse HEAD và git ls-remote --heads origin refs/heads/feature/phase-07-flutter-web-ui.
- Vấn đề còn lại được ghi trong báo cáo kiểm thử. Chưa dùng phần cứng thật, chưa tích hợp API nghiệp vụ. Dừng ở Phase 07.

## Phase 07.1

Đã sửa deep link có bộ lọc, định dạng giờ và xử lý lỗi liệt kê camera. Build release đạt. 41 kiểm thử Flutter, 22 kiểm thử script và 2 kiểm thử adapter đạt. Đã kiểm tra Chrome và bổ sung hai ảnh Register. Hạ tầng local đang chờ quyền khởi động Docker. Merge đang chờ toàn bộ dependency Phase 06 trên main. Xem [kết quả, số đo và lệnh phục hồi](14_FINAL_UI_REVIEW.md) và [mapping DTO](15_API_INTEGRATION_READINESS.md).
