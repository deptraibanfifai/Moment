# Phase 05 · Hạ tầng Docker Compose

Mốc 30/12/2026. Trên Ubuntu, chạy `./scripts/infra-up.sh` từ root, mở [Moment](http://localhost:8080/) rồi kiểm tra [API](http://localhost:8080/api/health). Lần đầu hãy tự thiết lập [Owner n8n](05_N8N_SETUP.md). Các URL trên chỉ dùng trên máy chạy Docker.

| Tài liệu | Câu hỏi được giải đáp |
|---|---|
| [01 · Tổng quan](01_INFRASTRUCTURE_OVERVIEW.md) | Thành phần nào xử lý việc gì? |
| [02 · Compose](02_DOCKER_COMPOSE.md) | Bốn container khởi động và lưu dữ liệu ra sao? |
| [03 · PostgreSQL](03_POSTGRESQL_SETUP.md) | Vì sao tách ba role và chỉ khởi tạo một lần? |
| [04 · Backend](04_BACKEND_DOCKERFILE.md) | Docker đóng gói NestJS như thế nào? |
| [05 · n8n](05_N8N_SETUP.md) | Cách tạo Owner, giữ khóa và phân biệt URL? |
| [06 · Caddy](06_CADDY_REVERSE_PROXY.md) | Làm sao tách API, asset và đường dẫn SPA? |
| [07 · Mạng](07_DOCKER_NETWORKING.md) | Dùng localhost hoặc tên service lúc nào? |
| [08 · Môi trường](08_ENVIRONMENT_AND_SECRETS.md) | Biến nào được truyền cho service nào? |
| [09 · Lệnh](09_DEVELOPER_COMMANDS.md) | Cách khởi động, kiểm tra, xem log và dừng? |
| [10 · Xử lý sự cố](10_TROUBLESHOOTING.md) | Xử lý lỗi an toàn mà vẫn giữ dữ liệu? |
| [11 · Báo cáo](11_VALIDATION_REPORT.md) | Đã kiểm tra thực tế những gì? |
| [12 · Rà soát Phase 05.1](12_INFRASTRUCTURE_REVIEW.md) | Đã sửa gì trước commit, kiểm tra không gián đoạn ra sao và phải chuẩn bị gì cho Prisma? |
| [13 · Hoàn thiện Phase 05.3](13_FINAL_HARDENING.md) | Xác minh volume khi mất container, khôi phục cấu hình và cập nhật Web qua Caddy thế nào? |

[README dự án](../../README.md) · [Kiến trúc tổng thể](../05_SYSTEM_ARCHITECTURE.md) · [Giới hạn thiết kế dữ liệu](../phase-04/DATABASE_REVIEW.md). Phase 06 chưa bắt đầu.
