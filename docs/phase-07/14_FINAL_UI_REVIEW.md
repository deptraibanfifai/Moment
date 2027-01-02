# 14 · Review độc lập và nghiệm thu Web

## Giao diện

Đã xem 26 ảnh bàn giao và mở ứng dụng bằng Chrome. Bổ sung hai ảnh Register ở 1440×900 và 390×844. Trên desktop, Welcome dùng ảnh xếp lớp để cân bằng khối tiêu đề. Camera và History dành phần lớn chiều ngang cho ảnh. Trên mobile, editor đặt nút dưới ảnh và Send ghim hành động dưới danh sách. Vòng chọn và checkbox giúp phân biệt người nhận. Login và Register giữ cột nhập hẹp, khoảng trống hai bên trên desktop khá lớn nhưng thứ tự đọc rõ. Feed có khoảng trống dưới ảnh ngắn trên màn hình cao. Giữ bố cục hiện tại.

| Mức | Phát hiện | Thay đổi và cách xác minh |
|---|---|---|
| Trung bình | Camera đã được cấp quyền có thể bị đóng nếu trình duyệt từ chối liệt kê thiết bị. | media.js chỉ tắt khả năng đổi nguồn khi không có danh sách. Test Node thử cả API thiếu lẫn Promise bị từ chối. Chrome dùng camera mô phỏng kiểm tra thu hình và dừng track. |
| Thấp | Qua Welcome, History bỏ mất tham số bạn và chiều gửi/nhận của deep link. | app.dart giữ URI qua query parameter có mã hóa. Widget test mở liên kết có hai bộ lọc và kiểm tra URL sau khi vào demo. |
| Thấp | Chi tiết ảnh dùng giờ 24h cho cả hai ngôn ngữ. | shared/widgets.dart dùng DateFormat.jm với locale đang chọn. Tên riêng và caption do người dùng nhập được giữ nguyên. |

## Kiểm thử

- 41 kiểm thử Flutter đạt, bao gồm đăng ký, OTP, khôi phục, chỉnh profile, gửi, feed, thông báo, chặn và bỏ chặn ở repository. Các luồng ảnh có kiểm tra dữ liệu xuất. Analyze sạch. 22 kiểm thử hạ tầng cô lập và 2 kiểm thử adapter camera đạt.
- Đã chạy Chrome qua gallery → xoay → gửi cho 8 bạn → lịch sử. Kiểm tra riêng với JPEG dọc, PNG ngang, JPEG có EXIF quay, WebP, file rỗng, sai loại, hỏng, trên 10 MiB và trên 20 MP. Kiểm tra orientation bằng kích thước ảnh sau giải mã. Đã thử lỗi từ chối quyền, thiếu thiết bị và thiết bị bận. Webcam vật lý, chuyển giữa hai ống kính thật và đèn còn cần xác minh trên thiết bị.
- Widget test bao phủ 17 viewport từ 320 đến 1920 px ở tối/Việt và sáng/Anh, cả màn hình ngang và ngưỡng tablet. Resize trang Register đang mở trên Chrome tại 15 kích thước. Không ghi nhận overflow hoặc chiều ngang tài liệu vượt viewport. Zoom trình duyệt thực ở 80, 100, 125, 150 và 200% cho chiều rộng CSS lần lượt 1800, 1440, 1152, 960 và 720 px trong cửa sổ 1440 px. Keyboard ảo và trình đọc màn hình vật lý chưa được thử.
- Chrome đã chọn avatar có EXIF và lưu hồ sơ, đổi sang sáng/English rồi reload, quay về từ URL lạ, đăng xuất và thử Back cùng đường dẫn History được bảo vệ.
- Đối chiếu đủ 203 khóa ở mỗi ARB và nguồn của 44 ảnh. Tùy chọn và dữ liệu demo thuộc provider riêng. Các controller nhập liệu và ảnh giải mã được giải phóng theo vòng đời màn hình. Chưa đo heap dài hạn. Không phát hiện lỗi Critical hoặc High trong phạm vi đã thử.

## Hiệu năng

Tổng build release trước 49.254.270 byte, sau 49.255.092 byte, tăng 822 byte. JS ứng dụng 3.728.162 byte, thư mục CanvasKit 38.037.100 byte, assets 7.331.278 byte gồm ảnh, font và notices. Chênh lệch còn lại thuộc bootstrap, manifest và tài sản nền tảng. Một lượt mở Welcome trong profile Chrome mới qua HTTP loopback ghi nhận 10.658.429 byte đến khi giao diện sẵn sàng, gồm header theo Network.loadingFinished. Máy chủ tĩnh dùng cho phép đo không nén HTTP. Caddy có thể cho kết quả khác. Giữ các biến thể engine và font. Thumbnail và grid tiếp tục tải theo vùng hiển thị.

## Điều kiện vận hành và Git

Docker Engine và docker.socket đều inactive, socket Unix vắng mặt. Khởi động bằng systemctl không tương tác bị từ chối vì cần xác thực. Cổng 8080, API health và 5678 không nhận kết nối. Script verify-infra --read-only dừng ở bước kiểm tra Engine. Không thể xác nhận container, volume, backend readiness hay dữ liệu n8n trong phiên này. Đã kiểm tra bản mặc định qua máy chủ tĩnh tạm thời, bản demo tại 5173.

Người vận hành có quyền quản trị chạy các lệnh sau tại root dự án để phục hồi bằng quy trình chính thức.

```bash
sudo systemctl start docker.socket docker.service
./scripts/infra-up.sh
./scripts/verify-infra.sh --read-only
```

origin/main tại 240c325 có tổ tiên chung e28aced với Phase 07. Năm commit Phase 06 đến 70d7c17 còn thiếu, gồm schema và migration. PR và merge Phase 07 chờ tích hợp Phase 06.
