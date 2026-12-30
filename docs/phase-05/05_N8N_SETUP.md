# 05 · n8n self-hosted

Image `docker.n8n.io/n8nio/n8n:3.7.6` được đối chiếu với tag stable của chính registry n8n tại thời điểm cài đặt. Dùng tag cố định trong Compose. SQLite nằm trong volume `moment_n8n_data` tại /home/node/.n8n. n8n tự tạo cấu trúc dữ liệu hệ thống khi khởi động.

## Tự thiết lập Owner lần đầu

1. Chạy `./scripts/infra-up.sh`. Chờ n8n báo healthy.
2. Mở [http://localhost:5678/](http://localhost:5678/) bằng Chrome trên Ubuntu. Dùng đúng hostname localhost.
3. Ở trang **Set up owner account**, dùng email của bạn, điền tên và họ rồi đặt mật khẩu riêng theo yêu cầu trên màn hình. Lưu mật khẩu trong trình quản lý mật khẩu. Không dùng mật khẩu PostgreSQL hoặc khóa mã hóa làm mật khẩu Owner.
4. Bấm nút tiếp tục để tạo tài khoản. Nếu trình duyệt đã hiện trang đăng nhập thì instance có thể đã được thiết lập. Kiểm tra instance trước khi thử khôi phục. Không cần tạo workflow cho bước này.

Owner quản trị n8n, tách biệt với người dùng ứng dụng Moment. Khi chưa tạo Owner, tiến trình hoặc người dùng khác trên cùng máy có thể tiếp cận trang thiết lập. Nên hoàn tất sớm.

## URL theo nơi gọi

| Nơi gọi | Địa chỉ | Trạng thái |
|---|---|---|
| Chrome trên máy | `http://localhost:5678/` | Editor local |
| Máy hoặc script | [/healthz](http://localhost:5678/healthz) và [/healthz/readiness](http://localhost:5678/healthz/readiness) | Kiểm tra tiến trình và mức sẵn sàng có DB n8n |
| Backend trong Docker | `http://n8n:5678/webhook/<đường-dẫn>` | Chỉ là mẫu cho tương lai |
| n8n trong Docker | `http://backend:3000/api/health` | Đã gọi thành công |
| n8n trong Docker | `http://backend:3000/internal/v1/...` | Dự kiến, chưa có endpoint |

Tham khảo [hướng dẫn giám sát n8n](https://docs.n8n.io/hosting/logging-monitoring/monitoring/). Caddy không chuyển tiếp editor, webhook hoặc API nội bộ.

## Luồng tích hợp dự kiến

```mermaid
sequenceDiagram
    participant B as Backend
    participant N as n8n
    participant A as API nội bộ NestJS
    B->>N: Webhook có xác thực và tham chiếu tác vụ
    N->>A: Gọi lệnh bằng credential riêng
    A->>A: Kiểm tra quyền và chống xử lý lặp
    A-->>N: Kết quả tối thiểu
    N-->>B: Xác nhận
```

Luồng này theo [thiết kế Phase 02](../08_AUTOMATION_ARCHITECTURE.md). Không tạo workflow, credential hay tài khoản giả. Không gửi ảnh, OTP hoặc token người dùng vào log hoặc JSON workflow.

## Giữ dữ liệu và khóa

- Khóa N8N_ENCRYPTION_KEY được nạp qua file secret. Khóa bảo vệ credential mà n8n lưu. Giữ bản sao khóa an toàn tách biệt với bản sao lưu volume. Mất khóa có thể làm credential không đọc được.
- TZ và GENERIC_TIMEZONE đều là Asia/Ho_Chi_Minh. Không lưu kết quả execution thành công, lỗi hoặc chạy tay theo cấu hình hiện tại. Bật dọn dữ liệu với ngưỡng 168 giờ và 1.000 execution. Việc dọn chạy định kỳ, không bảo đảm xóa ngay tại ngưỡng. Xem [biến execution](https://docs.n8n.io/hosting/configuration/environment-variables/executions/).
- SQLite phù hợp phát triển một instance. Khi tải ghi tăng hoặc cần nhiều worker, đánh giá PostgreSQL riêng cho n8n, role riêng và quy trình chuyển dữ liệu có kiểm thử phục hồi. Không kết nối n8n với DB nghiệp vụ Moment.
- Image báo thiếu Python 3 cho runner Python nội bộ và cảnh báo deprecation của runner. JS runner khởi động, editor và readiness vẫn đạt. Nếu sau này thực sự cần chạy code, đánh giá runner ngoài trước khi triển khai. Không thêm container runner ở Phase 05.
