# 11 · Báo cáo kiểm tra Phase 05

**30/12/2026 · 20/20 PASSED** trên Ubuntu 26.04.1 LTS, Docker Engine 29.9.1, Compose 5.6.0, cgroup v2. [Bộ kiểm thử](../../scripts/verify-infra.sh) được gọi từ /tmp để kiểm tra việc tự tìm root. Chỉ triển khai hạ tầng phát triển cục bộ.

## Trước khi triển khai

- Git main sạch tại f311291, đồng bộ origin/main. Tạo nhánh feature/phase-05-infrastructure từ baseline. Không commit, push, merge hoặc thay đổi thiết lập GitHub.
- Docker đang tắt. Đã khởi động dịch vụ hiện có sau khi Ubuntu xác thực, không bật tự khởi động. Khi bắt đầu không có container, volume hay image, chỉ có bridge, host và none.
- Đĩa còn 44 GiB, RAM khả dụng 7,2 GiB. Cổng 5432, 5678 và 8080 trống. Nginx cổng 80, NestJS cổng 3000 và Flutter Web cổng 5173 cùng trả 200. Dịch vụ moment-chrome đã ở trạng thái inactive từ trước.
- Bản Web có index.html, flutter_bootstrap.js và main.dart.js. Build mang version 0.1.0+1, không có đầu vào Web mới hơn. Đã dùng lại, không build lại APK.
- Đã kiểm tra tag cụ thể trên Docker Hub. Với n8n, tag stable tại docker.n8n.io/n8nio/n8n trùng digest của 3.7.6. Dùng registry Docker để quyết định phiên bản chạy, không suy ra từ tag npm. Đã xác minh trực tiếp phiên bản PostgreSQL, Node, n8n và Caddy trong container.

## Các tệp Phase 05

| Nhóm | Nội dung |
|---|---|
| Backend | [Dockerfile](../../backend/Dockerfile) và [.dockerignore](../../backend/.dockerignore) |
| Hạ tầng | [compose.dev.yaml](../../infra/docker/compose.dev.yaml), [.env.example](../../infra/docker/.env.example), [Caddyfile.dev](../../infra/caddy/Caddyfile.dev), [10-roles.sql](../../infra/postgres/init/10-roles.sql) |
| Lệnh | [infra-up](../../scripts/infra-up.sh), [infra-stop](../../scripts/infra-stop.sh), [infra-status](../../scripts/infra-status.sh), [infra-logs](../../scripts/infra-logs.sh), [infra-restart](../../scripts/infra-restart.sh), [verify-infra](../../scripts/verify-infra.sh) và thư viện [infra-common](../../scripts/infra-common.sh) để tránh lặp kiểm tra môi trường |
| Tài liệu | 12 Markdown ở [docs/phase-05](00_INDEX.md). Cập nhật README ở root, infra/README.md và nối thêm mục trong docs/INDEX.md |
| Chỉ trên máy | infra/docker/.env có quyền 600 và bị Git bỏ qua. Không có bí mật trong file mẫu |

## Kết quả triển khai

Docker Compose config --quiet và caddy validate đều đạt. Build nhiều giai đoạn dùng node:24.24.0-bookworm-slim. npm ci, TypeScript, kiểm tra dist/main.js và đóng gói runtime với dependency production thành công. Các script qua bash -n. Đã thử restart cả project, stop rồi up lại, kiểm tra log và trạng thái. Giả lập chọn cổng 5173 cho Caddy trong tiến trình kiểm tra trả BLOCKED đúng mong đợi, không thay đổi dịch vụ hiện hữu.

Số đo docker stats lúc 20:00:50 giờ Việt Nam là một mẫu tức thời, không phải benchmark tải.

| Container | Image | Cổng trên Ubuntu → bên trong | Trạng thái | CPU | RAM thực / trần |
|---|---|---|---|---|---|
| moment-postgres-1 | postgres:17.12-bookworm | 127.0.0.1:5432 → 5432 | healthy | 0,00% | 22,16 MiB / 1 GiB |
| moment-backend-1 | moment-backend:0.1.0-dev | Chỉ mạng Docker, 3000 | healthy | 0,00% | 34,50 MiB / 1 GiB |
| moment-n8n-1 | docker.n8n.io/n8nio/n8n:3.7.6 | 127.0.0.1:5678 → 5678 | healthy | 0,35% | 382,4 MiB / 1 GiB |
| moment-caddy-1 | caddy:2.11.9-alpine | 127.0.0.1:8080 → 8080 | healthy | 2,05% | 21,96 MiB / 256 MiB |

Cả bốn OOMKilled=false. Không publish 80, 443 hoặc 3000 mới. Sau triển khai đĩa còn khoảng 41 GiB, RAM khả dụng khoảng 5,8 GiB lúc đo. Docker system df ghi 5 image 2,856 GB, 4 container 53,47 MB, 4 volume khoảng 56 MB và build cache 635,8 MB. Các nhóm có thể dùng chung lớp lưu trữ.

- **Mạng** · moment_edge có caddy và backend. moment_data có postgres và backend. moment_automation có n8n và backend. Không dùng IP cố định. Thử DNS từ Caddy và n8n không phân giải được postgres. n8n gọi HTTPS HEAD đến docs.n8n.io và registry.npmjs.org đều nhận 200.
- **Volume** · moment_postgres_data, moment_n8n_data, moment_caddy_data và moment_caddy_config. File Web, Caddyfile và SQL init mount chỉ đọc.
- **PostgreSQL** · DB moment có 0 bảng public. moment_app kết nối qua TCP dùng SCRAM, có CONNECT và USAGE, không có CREATE, TEMP, quyền quản trị hoặc CONNECT vào postgres và template1. moment_migrator kết nối được, có CREATE trong public, không là superuser và không có quyền tạo role hay DB.
- **Trình duyệt** · Chrome headless 800×600 tải được Bootstrap Moment qua Caddy. Trang n8n hiện Set up owner account và các trường email, tên, họ, mật khẩu. Không điền hoặc gửi biểu mẫu. Endpoint health n8n chỉ nói về n8n và SQLite riêng.

## Ma trận kiểm thử

| Test | Kết quả | Bằng chứng |
|---|---|---|
| 01 | PASSED | PostgreSQL healthy, pg_isready nhận kết nối và đúng volume |
| 02 | PASSED | Login moment_app, SELECT 1 trả 1, PostgreSQL 17.12, UTC, UTF8 và quyền hạn chế |
| 03 | PASSED | Backend healthy, Node 24 UID 1000, không có .env, TypeScript hoặc Jest ở /app runtime |
| 04 | PASSED | Từ n8n gọi http://backend:3000/api/health trả 200, JSON đúng |
| 05 | PASSED | / và /preview/moment trả bản index Flutter, Caddyfile hợp lệ |
| 06 | PASSED | /api/health trả 200, status ok, service moment-api, version 0.1.0, timestamp UTC hiện tại |
| 07 | PASSED | Năm asset kiểm tra trùng nội dung trên đĩa. File thiếu trả 404. Thử gzip riêng thành công |
| 08 | PASSED | /api và ba đường dẫn API không tồn tại đều 404 |
| 09 | PASSED | 15 đường dẫn nội bộ, tệp ẩn, riêng tư, quản trị và n8n đều 404 |
| 10 | PASSED | Editor n8n trả 200 và đúng tiêu đề |
| 11 | PASSED | /healthz và /healthz/readiness cùng trả 200 và status ok |
| 12 | PASSED | Đúng membership ba bridge, DNS, TCP backend → postgres và HTTP backend → n8n |
| 13 | PASSED | UUID trong nhận xét role runtime khớp trước và sau khi restart PostgreSQL |
| 14 | PASSED | Volume n8n đúng, header SQLite hợp lệ, cùng inode sau restart và khóa khớp tệp secret |
| 15 | PASSED | Đã dừng riêng n8n, Health API qua Caddy vẫn 200. Đã bật lại và xác nhận readiness |
| 16 | PASSED | Dev 3000 và 5173 vẫn 200, hai PID dịch vụ vẫn 21240 và 22171 |
| 17 | PASSED | Nginx giữ PID 3845, cổng 80 vẫn 200 |
| 18 | PASSED | Git bỏ qua .env, không thấy credential cục bộ hoặc runtime trong danh sách dự kiến commit |
| 19 | PASSED | Chạy lại up từ cùng đầu vào giữ đủ bốn ID, checksum .env và dấu dữ liệu |
| 20 | PASSED | Không thấy bốn giá trị bí mật trong metadata container, metadata image, history hoặc log Docker của bốn service. Giới hạn RAM, log, chính sách restart, port, mount và user backend đúng |

Không còn FAILED hoặc BLOCKED trong 20 ca sau sửa. Các phép so khớp bí mật chỉ kiểm tra giá trị hiện có và một số mẫu, không phải kiểm toán toàn bộ mọi lớp image, hệ thống hoặc khóa đã mã hóa. Thử persistence qua restart không thay cho thử khôi phục backup.

## Lỗi và giới hạn

1. Caddy ban đầu để hai nhóm /private-media và /files/private rơi vào HTML của SPA. Đã mở rộng nhóm chặn và thử lại 404. Asset thiếu cũng không còn rơi vào SPA.
2. Test 20 lần đầu không đọc được image cũ. BuildKit đổi manifest khi build lặp, container vẫn tham chiếu ID trước. Đã thêm nhãn SHA-256 cho đầu vào và chỉ build khi cần. Sau khi cập nhật riêng container backend, chạy lại cả bộ đạt 20/20.
3. Kiểm tra HTTPS bổ sung đến example.com gặp chứng chỉ sai tên miền cả trên host và trong container. Không tắt xác thực TLS. Hai đích n8n và npm nêu trên thành công. Cần kiểm tra DNS và chứng chỉ cho từng tích hợp tương lai.
4. n8n báo thiếu Python 3 ở runner nội bộ và cảnh báo thay đổi cấu hình runner. Không cài runner ngoài cho Phase 05. Chưa tạo Owner hoặc workflow. [Hướng dẫn tự thiết lập](05_N8N_SETUP.md).
5. Chưa kiểm thử production, camera LAN, restore, migration hay quyền trên bảng thật. Các đề xuất [DB-A đến DB-D](../phase-04/DATABASE_REVIEW.md) tiếp tục chờ duyệt.

**Sẵn sàng cho công việc Phase 06 khi được yêu cầu.** Ưu tiên thống nhất quyền và ràng buộc trước khi tạo schema. Health API hiện chỉ xác nhận NestJS hoạt động. Chưa tích hợp Prisma hoặc bắt đầu Phase 06.

Thông điệp commit đề xuất là `chore(infra): set up local Moment stack with PostgreSQL, NestJS, n8n and Caddy`.
