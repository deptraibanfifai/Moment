# 05 · Báo cáo Phase 06.1

Ngày kiểm tra 31/12/2026 tại workspace Moment trên Ubuntu. Branch `feature/phase-06-database` tạo từ `main` đã đồng bộ với `origin/main` tại `fd99e14238b9cf31e9842f59d3cadabfb04c6689`. Thay đổi để tại working tree. Chưa stage, commit, push, cấu hình upstream cho branch mới hoặc merge.

**Kết quả** — Prisma Client kết nối PostgreSQL thật bằng `moment_app` trên cả Ubuntu và Docker. Cấu trúc DB, quyền và bốn container đang chạy được giữ nguyên. Chưa tạo model nghiệp vụ, bảng, migration, seed hoặc database phụ.

## Phiên bản trước và sau

So sánh lockfile ở baseline với bản cài sạch bằng npm.

| Thành phần | Trước | Sau |
|---|---|---|
| Node.js / npm | 24.24.0 / 11.21.3 | Giữ nguyên |
| NestJS core / CLI | 12.8.0 / 12.1.0 | Giữ nguyên |
| TypeScript | 6.0.3 | Giữ nguyên |
| PostgreSQL / Docker Compose | 17.12 / 5.6.0 | Giữ nguyên |
| prisma (CLI cho development) | Chưa có | 7.10.1 |
| @prisma/client và @prisma/adapter-pg | Chưa có | 7.10.1 |
| pg và @types/pg | Chưa có | 8.23.1, qua adapter |
| @nestjs/schematics | 12.1.0 | 12.0.17 |
| effect / mysql2 | Chưa có | 3.22.6 / 3.26.1, gián tiếp qua công cụ CLI |

Khi tra npm, CLI mặc định là 8.0.1 trong khi Client và adapter mặc định là 7.10.1. Chọn bộ ba ổn định 7.10.1 phù hợp [định hướng Prisma](../database/15_PRISMA_MAPPING.md). Đã thử generator CommonJS trên backend NodeNext và kiểm chứng bản biên dịch với PostgreSQL 17. [Thiết lập và nguồn tham khảo](01_PRISMA_SETUP.md) giải thích lựa chọn từng gói.

## Kết nối và quyền

- **PASSED** — `npm run db:check` trên Ubuntu và `node dist/infrastructure/database/check.js` trong image mới đều trả về 1, database `moment`, role `moment_app`, transaction chỉ đọc. Tài khoản đăng nhập trùng role hiệu lực. Nest context đóng sau truy vấn.
- **PASSED** — Đăng nhập TCP riêng bằng psql với `moment_app` và `moment_migrator`. Cả hai có CONNECT và USAGE, chỉ migrator có CREATE trên schema public. Cả hai đều thiếu CREATE/TEMP trên DB, quyền quản trị và tư cách thành viên role khác. `moment_admin` là superuser, chỉ dùng riêng cho việc kiểm tra catalog và xuất cấu trúc. Xem [ma trận quyền](03_DATABASE_ROLES.md).
- **PASSED** — Hai lần đọc catalog và tính SHA-256 từ luồng `pg_dump --schema-only` cho kết quả trùng nhau sau khi bỏ các dòng restrict và unrestrict chứa mã ngẫu nhiên. Digest cấu trúc là `24eff7c233957b8bbb6698883dcdf03e4f5eb383d18102a2922b6916c918517e`. Không lưu bản dump. Cả hai lần public có 0 bảng, không có `_prisma_migrations`, catalog pg_default_acl có 0 dòng và không có DB `moment_shadow`. Phép so sánh này chỉ đánh giá cấu trúc và phân quyền.

## Kiểm thử thực tế

| Đánh giá | Phạm vi | Kết quả cuối |
|---|---|---|
| PASSED | npm ci, npm ls --all, npm audit | Cài lại từ lockfile, cây dependency hợp lệ, 0 lỗ hổng được npm báo tại thời điểm kiểm tra |
| PASSED | Prisma version, format, format --check, validate, generate | CLI và Client 7.10.1, mã sinh thành công khi không cấp URL migration |
| PASSED | TypeScript, Nest build, ESLint, Prettier | typecheck, build, lint và format:check thành công |
| PASSED | Jest | 18/18 unit, 2/2 E2E |
| PASSED | python3 scripts/tests/test_infra.py | 21/21, gồm kiểm tra launcher, khóa, dấu volume và đầu vào build Prisma |
| PASSED | Thử cấu hình CLI | Một cấu hình mẫu hợp lệ được chấp nhận, ba cấu hình sai role hoặc đích bị từ chối. Không chạy migration |
| PASSED | Thử lỗi runtime | Role quản trị và cổng đóng đều trả mã thất bại như dự kiến, không lộ mật khẩu |
| PASSED | NestJS trực tiếp trên Ubuntu | start:dev:db trên cổng thử trả HTTP 200 tại /api/health, kết thúc phiên thử |
| PASSED | Docker | Build không dùng cache, thử image riêng, kiểm tra API, DB, dependency và secret |
| PASSED | Tệp và cấu hình | git diff --check, kiểm tra khoảng trắng tệp mới, bash -n, Compose config, dò secret trên 212 tệp trong Git hoặc dự kiến thêm và phần diff |
| PASSED | Hạ tầng chỉ đọc | 15/20 mục đạt. Chạy lại thành công trong terminal tương tác |
| SKIPPED | Verify-infra mục 13, 14, 15, 19 | Tránh restart PostgreSQL, restart hoặc dừng n8n, chạy up hay tạo lại container |
| SKIPPED | Verify-infra mục 16 | Không có dịch vụ dev trên host lúc bắt đầu để đối chiếu |
| SKIPPED | DDL, migration, shadow, seed và triển khai lên cụm đang chạy | Ngoài phạm vi Phase 06.1 |

**FAILED** và **BLOCKED** — Không còn mục thất bại hoặc bị chặn trong lần kiểm tra cuối. Các sự cố đã gặp được ghi riêng bên dưới.

## Docker và bảo toàn dữ liệu

Compose đã được kiểm tra cấu hình. Image thử `moment-backend:phase061-test-656294` có ID rút gọn `5c0bd4eb76a5`. Dùng project Compose tạm chỉ chạy backend với app_password, nối mạng moment_data để truy vấn DB thật. Không khởi động dependency hoặc publish cổng. Tiến trình chạy UID 1000, API trả HTTP 200. Image có Client biên dịch và không có Prisma CLI, TypeScript, gói engines hay tệp .env. Container thử tự kết thúc và được gỡ, image thử vẫn còn trên máy.

Không thấy giá trị của bốn secret cục bộ hoặc nội dung dấu volume trong metadata, history, log kiểm tra và 9 lớp image đã giải nén. Git bỏ qua tệp môi trường thật, dấu volume và mã sinh. Đã so sánh nội dung `infra/docker/.env` và `infra/docker/.env.volumes` trước và sau bằng hash, cả hai giữ nguyên. Phép dò giá trị đã biết không bảo đảm phát hiện mọi dạng secret khác.

| Container đang chạy | ID trước và sau | Thời điểm khởi động UTC ngày 31/12 | Sau kiểm tra |
|---|---|---|---|
| backend | 578ae42ad0f1 | 01:39:11 | healthy, 0 restart |
| caddy | e5b33b80234d | 01:39:14 | healthy, 0 restart |
| n8n | 13a36444ec1c | 01:39:11 | healthy, 0 restart |
| postgres | d4136f12ebe3 | 01:39:11 | healthy, 0 restart |

ID ba mạng, tên và thời điểm tạo bốn volume, PID Nginx giữ nguyên. Backend hiện hành tiếp tục chạy image Phase 05. Cấu hình mới có hiệu lực trên cụm chính khi thực hiện lần build và tạo lại backend được phép tiếp theo.

## Sự cố và cách xử lý

1. **BLOCKED lúc đầu** — Một phiên verify-infra bị terminal tạm dừng và giữ khóa. Sau thời hạn chờ, tiếp tục tiến trình timeout để chính nó dọn phiên quá hạn. Chuyển stdin của timeout sang /dev/null để Compose exec -T không đọc terminal từ nhóm tiến trình nền. Các truy vấn truyền qua here-document vẫn hoạt động. Không phá khóa hay dừng dịch vụ.
2. **FAILED ở npm ls** — Schematics 12.1.0 kéo Angular DevKit 22.3.0 với yêu cầu peer chokidar 6, lệch với DevKit 22.2.7 và chokidar 5 trong cây công cụ. Ghim schematics 12.0.17 trong khoảng CLI chấp nhận, dùng chung DevKit 22.2.7. Không dùng force hoặc legacy-peer-deps.
3. **FAILED ở audit ban đầu** — Bốn mục mức cao liên quan hai gói gián tiếp. Giới hạn overrides vào đúng nhánh CLI, nâng [effect](https://github.com/advisories/GHSA-7589-6fvf-x4pw) từ 3.20.0 lên 3.22.6 và [mysql2](https://github.com/advisories/GHSA-f763-mv98-7rv9) từ 3.24.4 lên 3.26.1. Kiểm tra lại npm ci, audit, generate và build. Driver thực tế của API là pg.
4. **Docker** — Builder thiếu thư viện để Prisma xác định OpenSSL. Thêm libssl3 ở builder. npm còn cài CLI và TypeScript dưới dạng peer tùy chọn khi chỉ bỏ dev. Bỏ thêm optional ở stage dependency production và kiểm tra lại image. Một lần build báo TS1241/TS1270 ở decorator. Kiểm tra cấu hình hiệu lực trong builder sạch thấy experimentalDecorators đã bật, tsc và Nest build lại đều đạt. Ghi rõ hai tệp tsconfig cần COPY rồi build lại không cache thành công. Chưa tái hiện được nguyên nhân gốc của lỗi decorator.

## Tệp và chức năng

### 15 tệp mới

| Đường dẫn từ root | Chức năng |
|---|---|
| `backend/.prettierignore` | Loại mã Client tự sinh khỏi định dạng |
| `backend/prisma/schema.prisma` | Khai báo PostgreSQL và generator, chưa có model |
| `backend/prisma.config.ts` | Chỉ đường dẫn schema, migration tương lai và kiểm tra URL riêng của CLI |
| `backend/src/infrastructure/database/database.config.ts` | Kiểm tra đích kết nối, nguồn mật khẩu và thông số pool |
| `backend/src/infrastructure/database/database.module.ts` | Đăng ký và export PrismaService cho NestJS |
| `backend/src/infrastructure/database/prisma.service.ts` | Khởi tạo Client khi cần, tái sử dụng và đóng kết nối |
| `backend/src/infrastructure/database/check.ts` | Xác minh danh tính và quyền bằng transaction chỉ đọc |
| `backend/src/infrastructure/database/database.spec.ts` | Kiểm thử cấu hình và vòng đời Client |
| `scripts/with-runtime-db.sh` | Nạp riêng cấu hình app cho lệnh check hoặc dev trên host |
| `docs/phase-06/00_INDEX.md` | Lộ trình đọc và câu hỏi tự kiểm tra |
| `docs/phase-06/01_PRISMA_SETUP.md` | ORM, Prisma, lựa chọn phiên bản và build |
| `docs/phase-06/02_DATABASE_CONNECTION.md` | Luồng kết nối, adapter, pool và mật khẩu |
| `docs/phase-06/03_DATABASE_ROLES.md` | Quyền, shadow và phạm vi sử dụng role |
| `docs/phase-06/04_PRISMA_DEVELOPER_COMMANDS.md` | Thực hành và chẩn đoán |
| `docs/phase-06/05_PHASE_06_1_REPORT.md` | Bằng chứng, thay đổi và giới hạn |

### 18 tệp chỉnh sửa

| Đường dẫn từ root | Chức năng thay đổi |
|---|---|
| `.gitignore` | Bỏ qua Client tự sinh |
| `README.md` | Trỏ đến quy trình Prisma và kiểm tra DB |
| `backend/.dockerignore` | Cho phép schema và config, loại mã sinh tại host |
| `backend/.env.example` | Mẫu cấu hình runtime công khai |
| `backend/Dockerfile` | Sinh và biên dịch Client, tách dependency production |
| `backend/README.md` | Hướng dẫn build, dùng Client và kiểm tra kết nối |
| `backend/eslint.config.mjs` | Bỏ qua mã sinh và kiểm tra cấu hình Prisma |
| `backend/package.json` | Gói, overrides, lệnh Prisma và kiểm tra DB |
| `backend/package-lock.json` | Khóa cây dependency tương ứng |
| `backend/src/app.module.ts` | Tích hợp DatabaseModule |
| `docs/INDEX.md` | Liên kết tài liệu Phase 06.1 |
| `infra/docker/compose.dev.yaml` | Cấp riêng app_password và đích PostgreSQL cho backend |
| `scripts/infra-up.sh` | Tính dấu build từ schema và config, loại mã sinh |
| `scripts/infra-volumes.sh` | Cho phép launcher kiểm tra dấu có sẵn, không đăng nhập bằng role đặc quyền |
| `scripts/tests/docker.sh` | Ghi lại yêu cầu build trong Docker giả lập |
| `scripts/tests/test_infra.py` | Kiểm thử launcher và thay đổi dấu build |
| `scripts/verify-backend.sh` | Validate và generate trước các kiểm tra mã |
| `scripts/verify-infra.sh` | Ngăn tiến trình nền đọc stdin của terminal |

## Lệnh thực hành, rủi ro và bước tiếp theo

Từ thư mục gốc, chạy với Docker của Moment đã hoạt động và có dấu volume hợp lệ.

```bash
source ~/.config/moment/node.bash
cd backend
npm ci
npm run prisma:format -- --check
npm run prisma:validate
npm run prisma:generate
npm run db:check
```

Xem [các lệnh còn lại và cách xử lý lỗi](04_PRISMA_DEVELOPER_COMMANDS.md). db:check tự build. Không in URL chứa mật khẩu khi chẩn đoán.

**Đánh giá** — Đủ nền tảng kỹ thuật để xem xét thiết kế Phase 06.2. Chưa triển khai giai đoạn tiếp theo.

- Trước khi chuyển ERD thành migration, cần chốt các quyết định liên quan [DB-A đến DB-D](../phase-04/DATABASE_REVIEW.md), rà soát SQL, ràng buộc và chỉ mục có điều kiện. Chưa có quyền mặc định cho bảng hay sequence tương lai. Cần cấp đúng quyền theo đối tượng cho moment_app và kiểm tra lại.
- Trước khi thử migration cần phương án shadow độc lập, phân quyền, sao lưu và kiểm thử phục hồi. Pool và cách cấp secret hiện dùng cho local. Đánh giá TLS và tổng số kết nối khi thay đổi môi trường.
- Khi nâng công cụ, kiểm tra lại pin schematics, overrides, dependency optional và cảnh báo npm về install scripts của @parcel/watcher, @prisma/engines, prisma. Jest vẫn có cảnh báo VM Modules thử nghiệm. Không thay đổi cấu hình npm toàn máy.
