# 07 · Kết quả kiểm tra Phase 04

Ngày 30/12/2026 trên Ubuntu 26.04.1 LTS, thư mục `/home/nguyenminhhieu/Projects/moment`. **PASSED** cho phần khởi tạo và kiểm tra có thể chạy trên Ubuntu. Đã chạy `scripts/verify-all.sh` từ ngoài repository với mã thoát 0. Hai ứng dụng hoạt động độc lập. Chưa triển khai Phase 05.

[Cây thư mục](01_MONOREPO_STRUCTURE.md) · [Mã Flutter](02_FRONTEND_SETUP.md) · [Mã NestJS](03_BACKEND_SETUP.md) · [Biến môi trường](04_ENVIRONMENT_CONFIGURATION.md) · [Lệnh chạy lại](05_DEVELOPMENT_COMMANDS.md) · [Git](06_GIT_GUIDELINES.md) · [Rà soát dữ liệu](DATABASE_REVIEW.md)

## Phiên bản đã dùng

Các số dưới đây lấy từ công cụ, cấu hình build, pubspec.lock và npm ls. Chúng có thể khác cận dưới trong pubspec.yaml hoặc package.json.

| Nhóm | Phiên bản |
|---|---|
| Flutter | Stable 3.50.4, Dart 3.14.4, flutter và flutter_test từ SDK, material_ui 1.14.0, flutter_lints 6.0.0 |
| Android | Platform 36, Build Tools 36.0.0, Gradle 9.5.0, Android Gradle Plugin 9.3.1, Kotlin 2.4.20, JBR 25.0.4.1, đích JVM 17 |
| Máy phát triển | Chrome 155.0.8059.84, Git 2.53.0, Node v24.24.0, npm 11.21.3 |
| NestJS | @nestjs/common, core, platform-express và testing 12.8.0, CLI và schematics 12.1.0 |
| Backend runtime | reflect-metadata 0.2.2, rxjs 7.8.2 |
| Công cụ | TypeScript 6.0.3, ESLint 10.17.0, typescript-eslint 8.79.0, Prettier 3.10.3 |
| Kiểm thử | Jest 30.5.2, ts-jest 29.4.16, Supertest 7.3.2, @types/jest 30.0.0, @types/node 24.19.5, @types/supertest 7.2.1 |
| Hạ tầng | Docker CLI 29.9.1 và Compose 5.6.0. Chỉ kiểm tra phiên bản công cụ |

## Flutter

| Bước | Kết quả | Bằng chứng |
|---|---|---|
| flutter pub get và chạy lại với --enforce-lockfile | PASSED | Giải được dependency theo lockfile |
| dart format và kiểm tra lại lib, test | PASSED | 4 file, 0 file cần đổi sau định dạng |
| flutter analyze | PASSED | No issues found |
| flutter test | PASSED | 10/10 ca, kiểm tên, icon, thông báo, chế độ sáng tối, căn giữa, không phát sinh ngoại lệ layout |
| flutter build web | PASSED | `frontend/build/web/index.html` và `main.dart.js` có dữ liệu. Wasm dry run thành công. Bản phục vụ là JavaScript |
| Chrome headless | PASSED | Phục vụ bản Web qua HTTP loopback, kiểm tiêu đề Moment, vùng Flutter và ảnh chụp. Không tràn ngang. Đã đóng trình duyệt thử và máy chủ tạm |
| flutter build apk --debug | PASSED | Bản chạy lại tạo APK. Lần xác thực toàn bộ cũng thành công |
| Android thật hoặc emulator | SKIPPED | Chưa cài hoặc chạy APK trên thiết bị |
| Định danh iOS | PASSED | Kiểm tra tĩnh ba cấu hình Runner và hai tên trong Info.plist |
| Build iOS và RunnerTests | SKIPPED | Cần macOS và Xcode. Chưa chạy thử trên iPhone |

| Kích thước | Widget sáng | Widget tối | Chrome trên Ubuntu |
|---|---|---|---|
| 360×800 | PASSED | PASSED | PASSED, sáng |
| 390×844 | PASSED | PASSED | PASSED, tối |
| 768×1024 | PASSED | PASSED | PASSED, sáng |
| 1366×768 | PASSED | PASSED | PASSED, tối |
| 1920×1080 | PASSED | PASSED | PASSED, sáng |

Chrome mô phỏng kích thước cửa sổ. Chưa kiểm thử trình duyệt trên điện thoại thật. Năm ảnh chụp của lần kiểm tra này được lưu cục bộ ở `frontend/build/phase-04/chrome-<chiều rộng>.png`. Git bỏ qua các ảnh này. Chạy flutter clean sẽ xóa chúng.

**APK debug** nằm tại `/home/nguyenminhhieu/Projects/moment/frontend/build/app/outputs/flutter-apk/app-debug.apk`, kích thước 157.939.410 byte. `unzip -tq` đạt. `apksigner verify` xác nhận chữ ký APK v2. `aapt dump badging` trả về Moment, package `com.nguyenminhhieu.moment`, MainActivity cùng namespace, versionName 0.1.0, versionCode 1 và target SDK 36. Đây là bản debug để kiểm tra. SHA-256 của lần build này là `ade907d7e675304e505ad828a4a4d6a503b5595fc0baf6ffe2a5c5494d87d367`.

## NestJS và HTTP

| Bước | Kết quả | Bằng chứng |
|---|---|---|
| npm install, sau đó npm ci | PASSED | Cài mới theo package-lock.json. npm ls --depth=0 liệt kê đủ dependency |
| npm audit và npm audit --omit=dev | PASSED | Cả hai trả 0 phát hiện tại thời điểm chạy sau xử lý |
| npm run format:check, lint, typecheck | PASSED | Prettier, ESLint với 0 cảnh báo và TypeScript strict |
| npm run build | PASSED | Tạo backend/dist/main.js |
| npm test -- --runInBand | PASSED | 2 bộ, 8/8 ca gồm cấu hình cổng và controller |
| npm run test:cov | PASSED | Chạy lại bộ unit có thu thập coverage. Không suy rộng tỷ lệ của các file được nạp cho toàn ứng dụng |
| npm run test:e2e -- --runInBand | PASSED | 2/2 ca. Đường dẫn có prefix trả 200, JSON và no-store. Đường dẫn /health trả 404 |
| node dist/main.js | PASSED | Cổng 3000 trống. Hai lần GET /api/health nhận HTTP 200, đủ đúng bốn trường và timestamp UTC khác nhau |
| Cấu hình .env và watch | PASSED | Dùng .env thử trong thư mục tạm ngoài repo, cổng 44013, tên tùy chọn, log môi trường test. npm run start:dev qua biến PORT ở cổng 32805. Cả hai trả 200 |
| Tắt sau kiểm tra | PASSED | Gửi SIGTERM cho đúng tiến trình bản build, SIGINT cho các phiên thử bổ sung. Đã xác nhận các cổng 3000, 44013 và 32805 đóng |

Phản hồi thực tế đầu tiên từ `http://127.0.0.1:3000/api/health`.

```json
{
  "status": "ok",
  "service": "moment-api",
  "version": "0.1.0",
  "timestamp": "2026-12-30T07:56:03.368Z"
}
```

Lần tiếp theo trả `2026-12-30T07:56:03.450Z`. Endpoint chỉ xác nhận tiến trình NestJS phản hồi.

## Git và bảo toàn tài liệu

- **PASSED** · Trước khởi tạo, root và thư mục cha không thuộc repository. Sau khởi tạo chỉ có `./.git` ở root trên nhánh main. Không stage, commit, remote hay push. git status liệt kê các tệp chưa được theo dõi.
- **PASSED** · git diff --check và git diff --cached --check không báo lỗi. Vì repo chưa có commit, đã kiểm tra thêm toàn bộ danh sách `git ls-files --others --exclude-standard`, khoảng trắng và xuống dòng của văn bản mới, tên tệp nhạy cảm và một số mẫu khóa, credential thông dụng. Không phát hiện dữ liệu nhạy cảm hoặc output build trong danh sách. Đây là kiểm tra theo mẫu.
- **PASSED** · git check-ignore xác nhận 41 đường dẫn mẫu được bỏ qua. Các file cần build, Gradle wrapper, source, lockfile, docs, .env.example và script đều có thể đưa vào Git. Bốn script có quyền chạy và qua bash -n.
- **PASSED** · git add --dry-run liệt kê 165 tệp, chỉ mục Git vẫn trống. Đã kiểm tra 264 liên kết nội bộ trong Markdown, không thấy đích bị thiếu.
- **PASSED** · So SHA-256 trước và sau cho .nvmrc và 37 Markdown gốc. Ngoài mục lục chung, 36 tài liệu cũ, gồm đủ 19 file database, và .nvmrc giữ nguyên từng byte. Phần cũ của docs/INDEX.md khớp bản gốc, chỉ nối thêm liên kết Phase 04.

| SHA-256 của docs/INDEX.md | Giá trị |
|---|---|
| Trước và phần nguyên bản sau bổ sung | `64b77f1e42edb03e7ddd444cf9613b5e3fc57bba0d12f29e3d96a2c2c8eae139` |
| Toàn tệp sau bổ sung | `b3b78abc12634925eadf4d447592ae0bb27e4b0f4ea35548c00a74ac06852250` |

## Lỗi đã xử lý và giới hạn

1. **FAILED ban đầu, PASSED sau khi sửa** · ESLint phát hiện gán giá trị thiếu kiểu an toàn trong test e2e. Đổi body sang unknown và thu hẹp kiểu trước khi kiểm timestamp. Không tắt rule.
2. **Cảnh báo dependency** · npm audit ban đầu báo 19 phát hiện mức moderate. npm audit fix thông thường chưa giải quyết hết. Đã khôi phục CLI và Jest, đặt overrides cho glob 15.0.20 và minimatch 11.0.31 trong cây công cụ phát triển, chạy lại npm ci, audit, build, watch và test. Cần đánh giá gỡ overrides khi nâng công cụ. Không dùng --force.
3. **FAILED ở tiêu chí đầu ra lần đầu, PASSED khi chạy lại** · Lần build Android đầu kết thúc nhưng không có APK. Log ghi daemon dừng, chưa đủ căn cứ kết luận thiếu bộ nhớ hay lỗi tương thích. Giới hạn Gradle riêng dự án ở heap 3 GiB, metaspace 1 GiB và bốn worker. Chạy lại có log verbose tạo được APK, kiểm lại bằng script có điều kiện file khác rỗng. Không đổi Java hoặc SDK hệ thống.
4. **Còn cảnh báo** · Template Flutter dùng tùy chọn Android DSL, Kotlin và API variants đang bị loại bỏ dần. Pub báo ba dependency gián tiếp có bản mới ngoài ràng buộc hiện tại. Jest cảnh báo VM Modules thử nghiệm. npm cảnh báo về chính sách script cài đặt của @parcel/watcher. Không tự nới quyền chạy script. Các cảnh báo chưa làm hỏng kiểm tra.
5. **BLOCKED** · Không còn bước bắt buộc bị chặn trong Phase 04. **SKIPPED** gồm kiểm thử thiết bị thật, build iOS và kiểm tra runtime hạ tầng ngoài phạm vi. Cổng 80 của Nginx được giữ nguyên.

## Dữ liệu và mức sẵn sàng

Đã [rà soát 10 tình huống](DATABASE_REVIEW.md) trước khi tạo mã. Không thấy index trùng hoàn toàn trong 66 khai báo. Các FK riêng của recipient chưa tự chứng minh đúng cặp bạn bè. Cần bảo vệ việc đổi tài khoản trên máy, kiểm lại chủ phiên và phiên bản token trước khi gửi push, xác minh chủ asset khi đăng. Đã ghi nhận yêu cầu SQL tùy chỉnh của Prisma. Các đề xuất DB-A đến DB-D vẫn chờ phê duyệt. Chưa tạo schema hoặc chạy SQL.

**Sẵn sàng bắt đầu công việc hạ tầng Phase 05 khi được yêu cầu.** Hạ tầng chưa được kiểm chứng. Cần kiểm tra cổng, trạng thái Docker và cách tách dữ liệu trước khi triển khai. Chưa khởi tạo Compose, Caddy, container hoặc workflow. Chưa tích hợp cơ sở dữ liệu hay nghiệp vụ.

Thông điệp commit đầu tiên đề xuất là `chore: initialize Moment monorepo with Flutter and NestJS health API`.
