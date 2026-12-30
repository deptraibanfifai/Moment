# 06 · Caddy và Flutter Web

**Reverse proxy** là máy chủ nhận HTTP từ trình duyệt rồi chuyển những request được phép đến service phía sau. [Caddyfile.dev](../../infra/caddy/Caddyfile.dev) phục vụ trên cổng 8080 trong container. Docker chỉ mở cổng này tại 127.0.0.1. Đã tắt HTTPS tự động và API quản trị Caddy cho cấu hình cục bộ.

## Đường đi của request

```mermaid
flowchart TD
    R[HTTP tại localhost 8080] --> D{Đường dẫn ẩn?}
    D -->|Có| X[404]
    D -->|Không| H{GET hoặc HEAD /api/health?}
    H -->|Có| B[backend:3000/api/health]
    H -->|Không| A{API hoặc vùng bị chặn?}
    A -->|Có| X
    A -->|Không| S{Tệp tĩnh hoặc asset?}
    S -->|Có| F[Trả đúng file hoặc 404]
    S -->|Không| M{GET hoặc HEAD?}
    M -->|Có| W[File có thật hoặc index.html]
    M -->|Không| Y[405]
```

Khối route giữ thứ tự xử lý. Caddy dùng reverse_proxy mà không strip prefix, vì NestJS cần đầy đủ /api/health. Các API còn lại, /internal, /admin, n8n, webhook, socket, storage, file riêng và đoạn đường dẫn bắt đầu bằng dấu chấm bị chặn. Luôn xem xét allowlist trước khi mở endpoint mới.

`/srv` là bind mount chỉ đọc từ frontend/build/web. Chỉ đường dẫn giao diện mới có fallback về index.html để ứng dụng một trang (SPA) tự xử lý khi người dùng tải lại. Asset thiếu phải trả 404. Không đặt bí mật hoặc hình riêng trong Web build. Cấu hình bật zstd và gzip, bỏ URI và header khỏi access log để tránh ghi query, cookie và token.

## Cập nhật Web

Chạy `./scripts/infra-up.sh` từ root. Script build vào thư mục tạm, kiểm tra kết quả rồi đồng bộ file vào chính thư mục đang mount. Nếu thay cả thư mục từ bên ngoài, container có thể vẫn đọc inode cũ. Trên Ubuntu với Docker Engine cục bộ, script so sánh device và inode. Khi phát hiện lệch, script chỉ tạo lại Caddy với `--no-deps`. Cập nhật nội dung thông thường giữ nguyên mount. Xem [kết quả thử](13_FINAL_HARDENING.md).

## Kiểm tra

```bash
curl -i http://localhost:8080/api/health
curl -i http://localhost:8080/api/unknown
curl -i http://localhost:8080/internal/v1/demo
curl -I http://localhost:8080/preview/moment
```

Kỳ vọng lần lượt 200 JSON, 404, 404, 200 HTML. Đọc thêm [cách Caddy xử lý route](https://caddyserver.com/docs/caddyfile/directives/route) và [reverse_proxy](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy).

## Giới hạn

Proxy hỗ trợ nâng cấp WebSocket khi có route phù hợp. Hiện chưa mở /socket.io hoặc triển khai Socket.IO. Không dùng cổng 80 hoặc 443 trên host. Khi cần thử camera trên điện thoại qua LAN, cần endpoint HTTPS có chứng chỉ được điện thoại tin cậy và tên máy phân giải đúng. Địa chỉ HTTP LAN thường không thỏa điều kiện secure context cho camera. Không tắt kiểm tra chứng chỉ. Tham khảo [điều kiện getUserMedia](https://developer.mozilla.org/en-US/docs/Web/API/MediaDevices/getUserMedia).
