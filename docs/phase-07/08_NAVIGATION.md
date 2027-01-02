# 08 · Điều hướng và đường dẫn Web

[GoRouter](../../frontend/lib/app/app.dart) dùng path URL. Splash đọc tùy chọn trước khi dựng router. Tại `/`, tab có phiên demo đi đến `/camera`, còn khách đến `/welcome`. Đường dẫn lạ hiện trang báo lỗi kèm nút quay về. Deep link đến ảnh không còn quyền xem hiển thị thông báo thay cho nội dung.

| Nhóm | Đường dẫn | Điều kiện |
|---|---|---|
| Công khai | `/welcome`, `/login`, `/register`, `/forgot-password` | Chưa mở phiên |
| Xác minh | `/verify-email`, `/reset-password` | Demo có thử thách phù hợp. Đặt lại cần bước xác minh thành công. |
| Hồ sơ | `/setup-profile` | Sau xác minh đăng ký hoặc đã có phiên demo |
| Tạo ảnh | `/camera`, `/editor`, `/send` | Đã có phiên. Editor và Send kiểm tra thêm dữ liệu ảnh. |
| Xem ảnh | `/moments`, `/moments/:id`, `/history` | Đã có phiên. History nhận tham số mode và friend. |
| Bạn bè | `/friends`, `/friends/add`, `/friends/requests` | Đã có phiên |
| Cá nhân | `/notifications`, `/profile`, `/settings`, `/settings/privacy` | Đã có phiên |

Khách mở liên kết được bảo vệ sẽ về Welcome với `next`. Chỉ các đường dẫn nội bộ thuộc danh sách cho phép mới được dùng sau khi chọn demo. Các bộ lọc truy vấn được giữ trong đường dẫn trở về. Trang chi tiết mở bằng push từ danh sách, có URL riêng, nút quay lại dùng pop nếu có ngăn xếp. Ở liên kết mở trực tiếp, nút quay lại đưa về Moments.

Khi rời Editor hoặc Send qua sidebar có hộp thoại bỏ nháp. Tải lại trang xóa bộ nhớ ảnh và mẫu đã sửa. Nếu tab còn phiên, Editor và Send báo thiếu nháp và cho phép quay lại camera.

[Caddyfile.dev](../../infra/caddy/Caddyfile.dev) giữ nguyên. GET/HEAD cho đường dẫn Web dùng index.html khi không có tệp. Đường dẫn tài sản, tệp ẩn, API, n8n và vùng dành riêng không đi qua fallback. Chỉ `/api/health` được proxy công khai theo cấu hình hiện tại.
