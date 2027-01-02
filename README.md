# Moment

Moment là đồ án xây dựng ứng dụng chia sẻ ảnh riêng tư giữa những người bạn. Mục tiêu học tập là phát triển một sản phẩm đa nền tảng từ giao diện đến API, dữ liệu và tự động hóa.

**Phase 07 · Midnight Violet** — Chiến lược **Flutter Web-First** (Web 1.0, Android 1.5, iOS 2.0). PostgreSQL `moment` đã triển khai đủ 22 bảng MVP, 13 enum, 28 FK, 49 CHECK và 66 index qua Prisma 7.10.1 (`moment_migrator` + `moment_shadow`), phân quyền tối thiểu cho `moment_app` và tích hợp readiness check (`GET /api/health/ready`). Giao diện Flutter Web có 21 màn hình, tiếng Việt và tiếng Anh, dùng thử với ảnh trong bộ nhớ trình duyệt. API nghiệp vụ tài khoản, bạn bè và ảnh chưa kết nối.

[Trải nghiệm demo cục bộ](http://localhost:5173) sau khi khởi động Terminal 1 · [Hồ sơ Phase 07](docs/phase-07/00_INDEX.md) · [Hướng dẫn chạy và kiểm thử](docs/phase-07/12_DEVELOPER_GUIDE.md).

## Chạy hạ tầng cục bộ

Cần Docker Engine đang chạy, Compose hiện đại, Bash, Git, OpenSSL, flock, Python 3.11+, rsync và Flutter để kiểm tra và build Web. Bộ kiểm tra tích hợp còn dùng curl và jq. Xem [các lệnh và điều kiện](docs/phase-05/09_DEVELOPER_COMMANDS.md).

```bash
cd ~/Projects/moment
./scripts/infra-up.sh
./scripts/infra-status.sh
```

Mở [Flutter qua Caddy](http://localhost:8080/), [Health API](http://localhost:8080/api/health) hoặc [n8n](http://localhost:5678/). Lần đầu, [tạo Owner n8n](docs/phase-05/05_N8N_SETUP.md) và bảo quản `infra/docker/.env` cùng dấu đối chiếu `.env.volumes`. Đọc [hướng dẫn khôi phục](docs/phase-05/13_FINAL_HARDENING.md) trước khi thay volume.

Kiểm tra khi đang làm việc bằng `./scripts/verify-infra.sh --read-only`. Lệnh không có cờ này sẽ restart PostgreSQL, restart và tạm dừng n8n. Khi cần dừng cả cụm và giữ dữ liệu, dùng `./scripts/infra-stop.sh`.

## Kiến trúc

| Khu vực | Đang có | Dự kiến |
|---|---|---|
| Flutter feature-first | Dart, Material 3, Riverpod, GoRouter, Web responsive | Kết nối API bằng Dio, Android và iOS |
| NestJS Modular Monolith | Node.js 24, TypeScript strict, REST, Prisma 7, Jest, ESLint, Prettier | Model dữ liệu, Socket.IO và kho ảnh private |
| Hạ tầng | Docker Compose, Caddy, PostgreSQL 17 và n8n với SQLite riêng | Tích hợp nghiệp vụ khi được duyệt |

Một Git repository ở root. Mỗi ứng dụng quản lý dependency và lockfile riêng. Không cần chạy backend để xem màn hình Flutter hiện tại.

```text
moment/
├── frontend/      Flutter và cấu hình nền tảng
├── backend/       NestJS, Prisma và kiểm thử
├── automation/    Quy ước workflow và payload
├── infra/         Docker Compose, Caddy và khởi tạo PostgreSQL
├── scripts/       Kiểm tra môi trường và chất lượng
└── docs/          Hồ sơ thiết kế, database và hướng dẫn theo giai đoạn
```

## Chạy trên máy phát triển

Cần Git, Flutter Stable 3.50.4 kèm Dart 3.14.4, Chrome, Node.js 24 và npm. Để build Android cần Android SDK 36 và JDK tương thích Gradle. Để chạy Android cần thêm máy thật hoặc AVD. iOS yêu cầu macOS và Xcode. Xem [thiết lập môi trường](docs/ENVIRONMENT_SETUP.md).

Các lệnh dưới giả định đường dẫn trên máy hiện tại. Khi dùng máy khác, vào đúng thư mục repo, đưa Flutter vào PATH và kích hoạt nhánh Node trong `.nvmrc`. Hai script ở `~/.config/moment/` là cấu hình riêng của máy Ubuntu này.

### Terminal 1 · Flutter Web

```bash
cd ~/Projects/moment
source ~/.config/moment/tools.bash
cd frontend
flutter pub get
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5173 --dart-define=DEMO_MODE=true --no-web-resources-cdn
```

Mở http://localhost:5173 và chọn **Trải nghiệm Demo**. Dùng dữ liệu giả. Ảnh riêng giữ trong bộ nhớ trang, tải lại sẽ khôi phục bộ mẫu. Dùng `q` để kết thúc. Bản qua Caddy ở 8080 tắt demo mặc định.

### Terminal 2 · NestJS

```bash
cd ~/Projects/moment
source ~/.config/moment/node.bash
node -v
npm -v
cd backend
npm ci
npm run start:dev
```

Không bắt buộc tạo .env. Đổi cổng bằng `PORT=3100 npm run start:dev` nếu 3000 đang bận. Dừng tiến trình của mình bằng Ctrl+C. Kiểm tra từ terminal khác.

```bash
curl --fail --show-error http://127.0.0.1:3000/api/health
```

### Kiểm tra PostgreSQL

Khi cụm Moment đã chạy và có [dấu volume](docs/phase-05/08_ENVIRONMENT_AND_SECRETS.md), mở terminal tại root. Dùng `db:check` để kiểm tra đăng nhập và quyền chỉ bằng truy vấn đọc. Lệnh tự build và đóng kết nối sau khi kiểm tra.

```bash
source ~/.config/moment/node.bash
cd backend
npm run prisma:validate
npm run db:check
```

Muốn chạy NestJS trực tiếp với mật khẩu ứng dụng lấy từ cấu hình cục bộ, dùng `npm run start:dev:db` thay cho `npm run start:dev`. Xem [hướng dẫn Phase 06.1](docs/phase-06/00_INDEX.md).

### Kiểm tra lại

Sau khi cài dependency, chạy từ root.

```bash
./scripts/check-env.sh
./scripts/verify-all.sh
```

Chạy riêng bằng `./scripts/verify-frontend.sh` hoặc `./scripts/verify-backend.sh`. Bản Web nằm ở `frontend/build/web/`. Kiểm tra frontend mặc định chỉ build Web. Các output build được Git bỏ qua.

## Cổng và tài liệu

| Cổng | Vai trò |
|---|---|
| 5173 | Flutter Web khi chạy lệnh trên |
| 3000 | API mặc định |
| 5432, 5678, 8080 | Docker publish trên 127.0.0.1 cho PostgreSQL, n8n và Caddy |
| 80 | Nginx hiện có, không dùng cho Moment |

- [Mục lục toàn dự án](docs/INDEX.md)
- [Yêu cầu chức năng](docs/02_SOFTWARE_REQUIREMENTS.md) và [kiến trúc](docs/05_SYSTEM_ARCHITECTURE.md)
- [Thiết kế database](docs/database/00_DATABASE_INDEX.md)
- [Hướng dẫn Phase 04](docs/phase-04/00_INDEX.md)
- [Kết quả kiểm tra](docs/phase-04/07_VALIDATION_REPORT.md) và [rà soát database](docs/phase-04/DATABASE_REVIEW.md)
- [Hạ tầng Phase 05](docs/phase-05/00_INDEX.md) và [20 kiểm tra tích hợp](docs/phase-05/11_VALIDATION_REPORT.md)
- [Prisma và PostgreSQL](docs/phase-06/00_INDEX.md) và [kết quả Phase 06.1](docs/phase-06/05_PHASE_06_1_REPORT.md)
