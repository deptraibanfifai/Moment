# Tự động hóa Moment

Khu vực chuẩn bị cho n8n self-hosted. Hiện chưa có workflow chạy được. Đọc [kiến trúc tự động hóa](../docs/08_AUTOMATION_ARCHITECTURE.md) và [Outbox](../docs/database/12_OUTBOX_AND_AUTOMATION.md).

- `workflows/` sẽ chứa bản xuất đã làm sạch theo mẫu `wf-01-email-verification.json`. Mỗi ID khớp một đặc tả đã duyệt.
- `examples/` dành cho payload giả theo mẫu `wf-01-input.example.json` hoặc `wf-01-output.example.json`. Dùng mã tham chiếu giả để kiểm tra giao thức.
- NestJS thực hiện nghiệp vụ và phân quyền. n8n nhận webhook hoặc lịch chạy rồi gọi API nội bộ đã xác thực. Frontend không gọi trực tiếp n8n.

Không commit credential, địa chỉ nội bộ cá nhân, khóa webhook, OTP, token người dùng, ảnh, lịch sử execution, pin data hoặc thư mục runtime của n8n. Các tệp .gitkeep chỉ giúp Git giữ cấu trúc.
