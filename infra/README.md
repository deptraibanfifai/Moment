# Hạ tầng phát triển Moment

Một project Compose `moment` gồm PostgreSQL, NestJS, n8n và Caddy. Thực thi từ root bằng `./scripts/infra-up.sh`. Đọc [hướng dẫn vận hành](../docs/phase-05/09_DEVELOPER_COMMANDS.md) và [kết quả kiểm tra](../docs/phase-05/11_VALIDATION_REPORT.md).

| Tệp | Trách nhiệm |
|---|---|
| [docker/compose.dev.yaml](docker/compose.dev.yaml) | Định nghĩa service, network, volume, giới hạn bộ nhớ, cổng và healthcheck |
| [docker/.env.example](docker/.env.example) | Danh sách biến công khai và placeholder. Script tạo .env thật với quyền 600 |
| [postgres/init/10-roles.sql](postgres/init/10-roles.sql) | Phân quyền khi volume PostgreSQL còn trống. Dùng tiền tố số để sắp thứ tự |
| [caddy/Caddyfile.dev](caddy/Caddyfile.dev) | Phục vụ Flutter tĩnh và chuyển tiếp đúng Health API |
| [../backend/Dockerfile](../backend/Dockerfile) | Đóng gói API cho Docker, tách khỏi tiến trình NestJS trên máy |

Dùng hậu tố dev cho môi trường cục bộ. Bản Web trong frontend/build/web được mount chỉ đọc. Giữ cổng 80 cho Nginx. Không dùng volume, external network hoặc database của dự án khác. Không commit .env, credential, khóa ký, runtime, ảnh riêng, bản dump hay log. Chưa có cấu hình production.
