# Hạ tầng Moment

Phase 04 chỉ giữ vị trí cho cấu hình về sau. Chưa có container, image dự án, Dockerfile, Compose hoặc Caddyfile.

- `docker/` dự kiến chứa cấu hình Docker Compose và quy ước dịch vụ riêng cho Moment. Dùng tên theo môi trường như `compose.dev.yaml` khi triển khai được duyệt.
- `caddy/` dự kiến chứa cấu hình reverse proxy theo môi trường, ví dụ `Caddyfile.dev`. Dự kiến cổng 8080, giữ nguyên Nginx trên 80.
- Tách mạng, volume và thông tin xác thực của Moment khỏi dự án khác. Chỉ mở các cổng cần thiết. PostgreSQL và n8n không cần chạy để thử Phase 04.

Không commit .env thật, chứng chỉ, khóa ký, dữ liệu PostgreSQL, nhật ký, bản sao lưu, ảnh riêng hoặc dữ liệu runtime n8n. Xem [kiến trúc tổng thể](../docs/05_SYSTEM_ARCHITECTURE.md).
