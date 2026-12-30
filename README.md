# Moment

Moment là đồ án xây dựng ứng dụng chia sẻ ảnh riêng tư giữa những người bạn. Mục tiêu học tập là phát triển một sản phẩm đa nền tảng từ giao diện đến API, dữ liệu và tự động hóa.

**Phase 04 · 0.1.0** — Hiện chạy được hai ứng dụng độc lập. Flutter hiển thị màn hình khởi động. NestJS cung cấp `GET /api/health` để kiểm tra tiến trình. Chưa có tài khoản, chức năng chụp/gửi ảnh, database, Socket.IO, workflow hoặc hạ tầng triển khai.

## Kiến trúc

| Khu vực | Đang có | Dự kiến |
|---|---|---|
| Flutter feature-first | Dart, Material 3, Android, iOS, Web Desktop và Web Mobile | Riverpod, GoRouter, Dio ở Phase 07 |
| NestJS Modular Monolith | Node.js 24, TypeScript strict, REST, Jest, ESLint, Prettier | Prisma 7, PostgreSQL, Socket.IO và kho ảnh private |
| Tích hợp | Tài liệu và thư mục | n8n self-hosted, Docker Compose và Caddy |

Một Git repository ở root. Mỗi ứng dụng quản lý dependency và lockfile riêng. Không cần chạy backend để xem màn hình Flutter hiện tại.

```text
moment/
├── frontend/      Flutter và cấu hình nền tảng
├── backend/       NestJS và kiểm thử
├── automation/    Quy ước workflow và payload
├── infra/         Quy ước Docker và Caddy
├── scripts/       Kiểm tra môi trường và chất lượng
└── docs/          Hồ sơ thiết kế, database và hướng dẫn Phase 04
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
flutter run -d chrome --web-port 5173
```

Dùng `r` để hot reload và `q` để thoát. Muốn chạy Android, mở terminal tại frontend với Flutter trên PATH, chọn ID Android từ danh sách rồi nhập khi được hỏi.

```bash
flutter devices
read -r -p "Android device ID > " device_id
flutter run -d "$device_id"
```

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

### Kiểm tra lại

Sau khi cài dependency, chạy từ root.

```bash
./scripts/check-env.sh
./scripts/verify-all.sh
```

Chạy riêng bằng `./scripts/verify-frontend.sh` hoặc `./scripts/verify-backend.sh`. Bản Web nằm ở `frontend/build/web/`. APK debug nằm ở `frontend/build/app/outputs/flutter-apk/app-debug.apk`. Các output này được Git bỏ qua.

## Cổng và tài liệu

| Cổng | Vai trò |
|---|---|
| 5173 | Flutter Web khi chạy lệnh trên |
| 3000 | API mặc định |
| 5432, 5678, 8080 | Dự kiến cho PostgreSQL, n8n và Caddy |
| 80 | Nginx hiện có, không dùng cho Moment |

- [Mục lục toàn dự án](docs/INDEX.md)
- [Yêu cầu chức năng](docs/02_SOFTWARE_REQUIREMENTS.md) và [kiến trúc](docs/05_SYSTEM_ARCHITECTURE.md)
- [Thiết kế database](docs/database/00_DATABASE_INDEX.md)
- [Hướng dẫn Phase 04](docs/phase-04/00_INDEX.md)
- [Kết quả kiểm tra](docs/phase-04/07_VALIDATION_REPORT.md) và [rà soát database](docs/phase-04/DATABASE_REVIEW.md)
