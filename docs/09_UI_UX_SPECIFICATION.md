# 09 · Đặc tả trải nghiệm

**Xác nhận** — Camera-first, mobile-first, ít thao tác, giao diện riêng, sáng/tối, không có nội dung công khai hoặc quảng cáo. **Đề xuất** — Các bố cục và lời dẫn dưới đây là đặc tả hành vi. Chưa có giao diện triển khai.

## Nhận diện và điều hướng

Đề xuất nhận diện “khung ảnh mở” với hai góc bo tạo chữ M, xanh ngọc đậm làm màu hành động và nền trung tính để ảnh nổi bật. Chỉ dùng màu ấm cho cảnh báo có giải thích. Không đặt nút gửi và nút xóa cạnh nhau. Dùng biểu tượng có nhãn, vùng chạm tối thiểu 48 dp, focus rõ, hỗ trợ bàn phím và trình đọc màn hình. Đo tương phản chữ thông thường tối thiểu 4,5:1 theo [WCAG](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html).

- Dưới 600 px logic dùng một cột, điều hướng dưới và bottom sheet. 600–1023 px dùng rail khi đủ chỗ. Từ 1024 px có thể đặt danh sách và chi tiết cạnh nhau. Giới hạn chiều rộng ảnh và form, bám safe area, thử cả bàn phím ảo và xoay ngang.
- Đã vào ứng dụng thì ưu tiên Camera. Nếu chưa có bạn, cho chụp thử và hướng dẫn kết bạn. Không tự chọn “Tất cả”. Nhãn gửi luôn nêu số người nhận và cho mở danh sách. Chỉ thông báo “Đã gửi” khi có kết quả server.
- Nhánh chính gồm Camera, Lịch sử, Bạn bè, Hồ sơ. Chuông mở thông báo. Màn hình khôi phục dùng các bước email → mã → mật khẩu. Phần cài đặt chỉ hiện khả năng có thật trên thiết bị.

## 21 màn hình

Mọi API trong bảng là khái niệm đối chiếu [hợp đồng](07_BACKEND_ARCHITECTURE.md). Cột cuối ghi khác biệt cụ thể, Web Mobile kế thừa bố cục hẹp và ràng buộc trình duyệt. Mỗi màn có mã để truy vết khi test.

### Khởi động và tài khoản

| Màn hình và mục đích | Thành phần, hành động → đích | API cần | Đang tải | Trống | Lỗi và khôi phục | Web / Mobile |
|---|---|---|---|---|---|---|
| UI-01 Splash Screen · định tuyến | Biểu trưng, khôi phục phiên → Camera hoặc đích chờ | refresh, me | Chỉ báo ngắn | Không phiên → Onboarding/Login | Timeout cho thử lại, không hiển thị ảnh cũ | Giữ URL nội bộ / kiểm tra liên kết lúc mở app |
| UI-02 Onboarding · giới thiệu quyền riêng tư | Ba ý ngắn, bắt đầu → Register hoặc Login | Không, đọc cờ local | Nền mặc định | Chưa có tùy chọn → giới thiệu | Không lưu được cờ vẫn tiếp tục | Tab qua nút / vuốt hoặc bỏ qua |
| UI-03 Login · vào tài khoản | Email, mật khẩu, hiện/ẩn, quên → UI-06, đăng nhập → đích chờ | login, me | Khóa submit | Form mới, gợi ý tạo tài khoản | Lỗi chung, giới hạn thử, đường xác minh khi phù hợp | Autofill, Enter / bàn phím email |
| UI-04 Register · tạo tài khoản | Email, mật khẩu, xác nhận → UI-05 | register | Đang tiếp nhận | Gợi ý yêu cầu mật khẩu | Hiển thị lỗi trường, không tiết lộ email đã đăng ký | Form hẹp trên desktop / cuộn tránh bàn phím |
| UI-05 Verify Email · kích hoạt | Email che bớt, ô OTP, đếm ngược, gửi lại → Login | verify, resend | Đang xác minh hoặc chờ giao | Chưa có mã → hướng dẫn kiểm tra thư | Sai/hết hạn cho xin mã mới khi đủ thời gian | Dán cả mã / bàn phím số |
| UI-06 Forgot Password · khôi phục | Email, mã, mật khẩu mới, xác nhận → Login | forgot, reset | Chờ, phản hồi chung | Chưa nhận thư → gửi lại | Mã sai/hết hạn, bắt đầu lại | Không đặt mã trên URL / tránh mất bước khi đổi app |

### Chụp, gửi và xem

| Màn hình và mục đích | Thành phần, hành động → đích | API cần | Đang tải | Trống | Lỗi và khôi phục | Web / Mobile |
|---|---|---|---|---|---|---|
| UI-07 Camera Home · lấy ảnh | Khung vuông, chụp, đổi camera, flash, chọn file → Preview | Không cần API để chụp | Khởi tạo sensor có chỉ báo | Không webcam → chọn ảnh | Từ chối quyền → hướng dẫn cấp lại hoặc picker | Kiểm tra HTTPS và webcam / tạm dừng theo lifecycle |
| UI-08 Image Preview · kiểm tra ảnh | Ảnh, crop, xoay đúng, caption, emoji, bảng màu, chụp lại → UI-07 hoặc tiếp → UI-09 | Local trước khi gửi | Đang giải mã | Mất nháp → chọn lại | Sai loại/kích thước báo giới hạn | Chuột, phím và cảnh báo tải lại / pinch và kéo |
| UI-09 Send Moment · chốt quyền | Checkbox, tìm bạn, chọn tất cả, số người, tiến độ, hủy, thử lại → Camera kèm lối xem bài | friends, media, operations, moments | Tải bạn rồi hiển thị tiến độ từng bước | Chưa có bạn → UI-15, không cho gửi rỗng | Mạng lỗi giữ nháp, 409 tải lại danh sách, xác nhận lại | Cột tóm tắt / thanh gửi cố định |
| UI-10 Moment History · xem lại | Lưới, bộ lọc bạn và ngày, tải tiếp → UI-11 hoặc UI-12 | moments theo cursor | Skeleton, giữ vị trí | Chưa có ảnh → Camera, không khớp → bỏ lọc | Lỗi trang sau cho thử lại, thu hồi xóa ô | Lưới nhiều cột / cuộn dọc |
| UI-11 Moment Detail · xem và phản hồi | Ảnh, tác giả, giờ, caption, emoji, xem lượt xem hoặc xóa theo quyền → History | detail, image, view, viewers, reaction, delete | Placeholder đến khi đủ quyền | Đã mất quyền → về lịch sử | Lỗi tải cho thử lại, reaction lỗi hoàn tác, xóa cần xác nhận | Phím Esc và focus / bottom sheet |
| UI-12 Calendar · tìm theo ngày, 1.5 | Điều hướng tháng, ngày có ảnh, chọn → History đã lọc | tổng hợp ngày, moments | Đang tải tháng | Tháng trống cho đổi tháng | Sai múi giờ tải lại khoảng ngày | Lịch cạnh lưới / chọn ngày rồi mở danh sách |

### Bạn bè và hồ sơ

| Màn hình và mục đích | Thành phần, hành động → đích | API cần | Đang tải | Trống | Lỗi và khôi phục | Web / Mobile |
|---|---|---|---|---|---|---|
| UI-13 Friends · quản lý quan hệ | Danh sách, menu hủy bạn/chặn có xác nhận, mở UI-14 hoặc UI-15 | friends, delete friend, block | Skeleton | Gợi ý tìm username | Thay đổi đồng thời → đồng bộ lại | Danh sách và panel / menu theo dòng |
| UI-14 Friend Requests · xử lý mời | Tab đến/đi, đồng ý, từ chối, thu hồi → UI-13 | requests, accept, decline, cancel | Khóa riêng dòng | Chưa có yêu cầu | Đã xử lý nơi khác → bỏ dòng và báo | Tab bàn phím / segmented control |
| UI-15 Search User · tìm người quen | Username chính xác, kết quả tối thiểu, mời → UI-14 | users tìm kiếm, create request | Chờ truy vấn, bỏ kết quả cũ | Chưa nhập → ví dụ, không kết quả → thông báo chung | 429 hiển thị thời gian chờ | Enter tìm / bàn phím không tự viết hoa, QR từ 1.5 |
| UI-16 Profile · xem hồ sơ mình | Avatar, username, tên, bio, sửa → UI-17, cài đặt → UI-21 | me, avatar | Khung hồ sơ | Chưa có username → yêu cầu đặt | Tải lại khi lỗi, không để dữ liệu tài khoản trước | Thẻ giữa trang / header cuộn |
| UI-17 Edit Profile · cập nhật | Picker avatar, username, tên, bio, lưu → Profile | me, media, update profile | Tiến độ ảnh và lưu | Avatar mặc định, bio trống hợp lệ | Trùng username giữ các trường khác | Form và preview / picker hệ thống |

### Thông báo và thiết lập

| Màn hình và mục đích | Thành phần, hành động → đích | API cần | Đang tải | Trống | Lỗi và khôi phục | Web / Mobile |
|---|---|---|---|---|---|---|
| UI-18 Notifications · xem sự kiện | Danh sách và dấu chưa đọc, mở → UI-11 hoặc UI-14 | inbox, mark read, kiểm tra đích | Tải trang đầu | Chưa có thông báo | Đích hết quyền → loại bỏ, không lộ ảnh | Mở route cùng origin / push mở app |
| UI-19 Widget Settings · kiểm soát ảnh ngoài app | Opt-in, preview giả, hướng dẫn đặt, tắt và xóa cache, ghim từ 1.5 | latest được phép, friends, cầu nối native | Đang đồng bộ | Chưa đặt hoặc chưa có ảnh | Hết hạn → ô trống, cho đồng bộ lại | Web giải thích giới hạn / Android cấu hình, iOS chờ 1.5 |
| UI-20 Privacy Settings · quản lý chia sẻ | Tìm kiếm, nhận mời, danh sách chặn, bỏ chặn → Profile | preferences, blocks | Đọc cài đặt, khóa từng nút | Không chặn ai | Lưu lỗi trả lựa chọn cũ và giải thích | Panel có nhãn / xác nhận bằng sheet |
| UI-21 Application Settings · tài khoản và thiết bị | Theme, loại thông báo, phiên, thu hồi, widget, riêng tư, logout, xóa → Login | preferences, devices, sessions, logout, delete me | Chờ lưu, xác thực lại khi xóa | Push chưa bật hoặc chỉ có phiên này | Quyền bị khóa mở hướng dẫn, xóa thất bại không báo thành công | Cài đặt site / cài đặt OS và deep link |

## Luồng mở rộng

1.5 bổ sung phản hồi riêng từ UI-11 sang hội thoại, xem trích dẫn còn quyền, xem streak tại UI-13 và album tại UI-12. Với 2.0 chưa hứa nút hay trạng thái chưa có nghiệp vụ. Mọi luồng xóa phải nêu rõ phạm vi và khả năng còn bản chụp bên ngoài.

[↑ Mục lục](INDEX.md)
