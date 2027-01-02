# 09 · Dữ liệu cục bộ và quyền hiển thị

`DEMO_MODE` mặc định tắt. Cờ biên dịch mở lựa chọn trải nghiệm, người dùng chủ động bắt đầu. Đăng nhập bằng thông tin thật vẫn báo chưa kết nối. Demo dùng tên giả và không gửi thư, tạo tài khoản thật, gọi API hay phát thông báo đẩy. Mã sáu số được hiển thị trong giao diện, có hiệu lực 5 phút, tối đa 5 lần nhập sai và chờ 60 giây để gửi lại. Mã chỉ dành cho mô phỏng giao diện.

[Fixtures](../../frontend/lib/demo/fixtures.dart) khởi tạo 14 hồ sơ, 8 bạn, 2 lời mời đến, 1 lời mời đã gửi, 30 khoảnh khắc, 7 thông báo và 2 thiết bị khác ngoài phiên hiện tại. Thử tìm `maiphuong` hoặc `anhkhoa` để mời, `thanhha` để xem trạng thái bạn hiện có.

## Quy tắc dữ liệu

- [DemoRepository](../../frontend/lib/demo/repository.dart) quản lý chung danh sách. Chấp nhận lời mời sẽ thêm bạn, gỡ lời mời và cập nhật huy hiệu. Từ chối hoặc hủy giải phóng trạng thái chờ.
- Gửi cần ít nhất một người bạn hiện tại. Lưu bản sao tập người nhận, nội dung tối đa 200 cụm ký tự và ảnh đã xuất. Khoảnh khắc mới hiện đầu danh sách và History. Xóa ảnh của mình cũng gỡ thông báo liên quan.
- Người nhận chỉ quản lý phản ứng của chính mình. Chọn cùng biểu tượng để gỡ hoặc chọn biểu tượng khác để đổi. Chỉ tác giả xem danh sách người đã xem. Xóa bạn hoặc chặn sẽ gỡ ảnh nhận từ người đó, quyền xem, phản ứng và thông báo liên quan. Bỏ chặn không phục hồi quyền cũ.
- Ảnh và thay đổi nghiệp vụ ở RAM của trang. Tải lại tạo lại bộ mẫu. Đặt lại demo giữ phiên, đăng xuất cũng xóa dấu phiên. Bộ nhớ phiên chỉ chứa cờ `moment.demo`. Mật khẩu và OTP không được ứng dụng ghi vào storage. Chỉ theme và ngôn ngữ được lưu dài hạn.
- Tắt huy hiệu và thay đổi quyền tìm kiếm chỉ có hiệu lực cục bộ. Phiên thiết bị là mô hình giao diện. Backend sau này phải tự xác thực và phân quyền lại mọi thao tác.
