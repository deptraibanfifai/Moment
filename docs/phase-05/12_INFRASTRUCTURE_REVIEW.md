# 12 · Phase 05.1 — Rà soát hạ tầng trước commit

Ngày 30/12/2026, nhánh `feature/phase-05-infrastructure` từ `f311291`. Kiểm tra tại Ubuntu 26.04.1, Docker 29.9.1 và Compose 5.6.0. Phạm vi gồm 28 tệp ban đầu (25 mới, 3 sửa), thêm báo cáo này thành **29 tệp**. Không triển khai Phase 06.

**Kết luận** · Đạt điều kiện commit local cho môi trường phát triển. Không phát hiện vấn đề Critical hoặc High còn mở trong phạm vi kiểm tra. Chưa đánh giá mức sẵn sàng production. [Kết quả 20/20 của Phase 05](11_VALIDATION_REPORT.md) là mốc trước review. Đợt này dùng [chế độ chỉ đọc](09_DEVELOPER_COMMANDS.md), đạt 16 ca và chủ động bỏ qua 13, 14, 15, 19 để giữ dịch vụ hoạt động.

## Phát hiện và cách sửa

Mức độ trong bảng mô tả ảnh hưởng trước khi sửa. Các ca lỗi được thử với dữ liệu giả ở thư mục tạm, không làm lỗi cụm đang chạy.

| Mức | Tệp | Nguyên nhân và hậu quả | Thay đổi và cách kiểm tra |
|---|---|---|---|
| Medium | [infra-common.sh](../../scripts/infra-common.sh), [infra-up.sh](../../scripts/infra-up.sh), [infra-restart.sh](../../scripts/infra-restart.sh), [verify-infra.sh](../../scripts/verify-infra.sh) | Chỉ kiểm tra định dạng .env. Thay khóa rồi tạo lại container có thể làm mất khả năng mở credential n8n hoặc không đăng nhập DB được | Đối chiếu file /run/secrets với .env trước thao tác. Bốn giá trị hiện hành khớp. Container thử độc lập đã dừng nhận đúng khóa giả và chặn khóa khác bằng mã 2 |
| Medium | [infra-logs.sh](../../scripts/infra-logs.sh) | Mẫu lọc cũ để lọt dòng API_KEY và URL webhook ngoài bốn giá trị cục bộ | Mở rộng lọc API key, webhook và tham số query. Thử hai mẫu giả đều bị ẩn, dòng trạng thái bình thường vẫn đọc được |
| Medium | infra-common.sh | Khi ss lỗi, kết quả rỗng từng được hiểu là cổng trống. Kiểm tra nhãn Compose cũ cũng không phân biệt kết quả rỗng và container thiếu nhãn đường dẫn | Kiểm mã thoát ss, đọc ID cùng nhãn cấu hình. Khi giả lập ss hỏng, script trả 2. Các port đang thuộc Moment được nhận diện đúng |
| Medium | verify-infra.sh | Đưa tùy chọn không hợp lệ có thể chạy bộ có restart. Chỉ n8n có cơ chế khôi phục khi giữa chừng gặp lỗi | Kiểm đối số, thêm --read-only và xử lý thoát theo đúng service. Thử đối số sai trả 2. Dùng lệnh Docker giả lập để kiểm tra nhánh khôi phục khi lỗi ở test 13 và 15 |
| Low | infra-common.sh | Mở .env trước khi sinh đủ khóa làm ảnh hưởng lần chạy sau nếu OpenSSL lỗi | Sinh và kiểm tra đủ các giá trị trước khi ghi, giữ umask 077 và chống ghi đè. Lỗi OpenSSL giả lập không để lại tệp |
| Low | verify-infra.sh | Phiên bản API cố định trong test dễ sai sau khi đổi package. Lỗi parse JSON cấu hình có thể in đoạn dữ liệu riêng | Đọc version từ backend/package.json, chặn nội dung lỗi parse và tránh in dòng diff khi kiểm khoảng trắng. Kiểm thử API và SQLite hiện tại đạt |

Không thay Dockerfile, Compose, Caddyfile, SQL init hoặc mã nghiệp vụ trong lần review. Cập nhật mục lục, hướng dẫn secrets và lệnh kiểm tra của Phase 05.

## Dockerfile và khả năng build lại

[Dockerfile](../../backend/Dockerfile) dùng Node 24.24.0 bookworm-slim, tách base, builder, dependencies và runtime. [Danh sách tệp cho phép](../../backend/.dockerignore) giới hạn context vào manifest, cấu hình và mã TypeScript. Không lấy .env, node_modules máy chủ hoặc output build cũ. npm ci theo lockfile, cache riêng cho npm và npm ci --omit=dev cho runtime. Build lại với Buildx --no-cache --output=type=cacheonly thành công, không thay tag image đang chạy. Cài 584 package ở builder và 97 ở lớp dependency runtime.

Image cục bộ có kích thước 357.548.119 byte theo docker image inspect. Runtime dùng UID 1000, có /app/dist/main.js, không có .env, TypeScript, Nest CLI hay Jest tại các đường dẫn đã kiểm tra. CMD dạng mảng chạy Node qua entrypoint của image chính thức. NestJS bật shutdown hooks. Kiểm tra đường truyền tín hiệu bằng review mã, không phát tín hiệu dừng vào backend đang phục vụ.

## Compose và secrets

- [Compose](../../infra/docker/compose.dev.yaml) có project moment. PostgreSQL 17.12-bookworm, n8n 3.7.6, Caddy 2.11.9-alpine và image backend 0.1.0-dev. Tag có phiên bản nhưng chưa khóa digest bất biến. Cần rà lại bản vá trước khi phát hành.
- Chỉ 127.0.0.1 nhận kết nối từ cổng 5432, 5678, 8080. Backend chỉ dùng 3000 trong Docker. Không host network, privileged hoặc Docker socket. Bốn healthcheck đều healthy, giới hạn lần lượt 1 GiB cho mỗi service chính, 256 MiB cho Caddy. Log json-file tối đa 3 file × 10 MiB, restart on-failure tối đa 3 lần.
- Caddy đợi backend healthy. Backend không cần n8n hoặc DB khi khởi động. Ba bridge và bốn named volume thuộc moment. Đối chiếu nhãn, service tham gia và mount không thấy dùng chung tài nguyên HITL.
- Đã chạy config --quiet và dry-run up --no-build. Không tạo lại bốn container thật. ID, thời điểm khởi động và trạng thái không paused được so trước và sau. Tệp .env cục bộ quyền 600 được giữ nguyên.
- [Compose secrets](https://docs.docker.com/reference/compose-file/secrets/) phân phối bí mật cho đúng service. Không có giá trị thật trong file mẫu, image metadata, lịch sử build, cấu hình container hoặc log Docker theo kiểm tra đối chiếu. Người có quyền Docker vẫn có quyền rất lớn trên máy. Cơ chế lọc log không bảo đảm nhận diện mọi dạng bí mật. Không chia sẻ log chưa kiểm tra.
- Không tự đổi khóa khi mất .env. Nếu container đã bị xóa và chỉ còn volume, phải khôi phục đúng bộ khóa từ bản sao bảo mật. Script không thể xác minh với một container không còn tồn tại. Thay .env không tự đổi mật khẩu role PostgreSQL hoặc mã hóa lại dữ liệu n8n.

## PostgreSQL và quyền truy cập

Đọc catalog trong transaction READ ONLY và xác minh kết nối TCP bằng role ứng dụng. DB moment dùng UTF8, UTC, PostgreSQL 17.12. Host authentication dùng SCRAM. Socket Unix bên trong container sử dụng trust. Không publish socket này. Không tạo bất kỳ bảng hoặc schema thử nào.

| Role | Quyền quan sát được |
|---|---|
| moment_admin | Chủ DB, superuser bootstrap, chỉ dành cho quản trị |
| moment_app | CONNECT, USAGE public. Không có CREATE trên bất kỳ schema hiện tại, không CREATE/TEMP trên DB, không CREATEDB, CREATEROLE, replication, BYPASSRLS hoặc superuser |
| moment_migrator | CONNECT, USAGE và CREATE trên public. Có thể tạo đối tượng và quản lý đối tượng do mình sở hữu. Không có quyền quản trị cụm, tạo DB hay tạo schema mới trong DB moment |

Schema public thuộc pg_database_owner, tức quyền sở hữu gắn với chủ DB. PUBLIC không có quyền trên DB moment hay schema public. PUBLIC không có CONNECT tới postgres hoặc template1. App và migrator không nhận quyền qua thành viên role khác. Quyền CREATE trên public không bảo đảm có thể ALTER đối tượng của chủ khác, tạo extension hoặc reset cả schema.

**Medium · Cần xử lý trước migration đầu tiên.** pg_default_acl đang trống. [SQL init](../../infra/postgres/init/10-roles.sql) thiết lập quyền ở DB và schema. Bảng và sequence mới do migrator tạo chưa tự cấp DML cho app. Đây là giới hạn chủ động vì chưa có danh sách bảng và mục đích sử dụng. Không cấp quyền toàn bộ public để tránh cho runtime quyền sửa cả _prisma_migrations và các bảng quản trị.

- Phase 06 cần định nghĩa GRANT theo từng bảng và thao tác được duyệt trong cùng đợt migration. Bổ sung USAGE trên sequence cụ thể nếu runtime thực sự cần nextval. Tránh quyền UPDATE trên sequence khi không cần setval. UUID không đòi sequence.
- Nếu sau này dùng default privileges, áp dụng cho đúng role tạo đối tượng và schema dành riêng cho nghiệp vụ. Quyền mặc định không hồi tố, không kế thừa từ default privileges của role khác. Xem [PostgreSQL 17 về quyền mặc định](https://www.postgresql.org/docs/17/sql-alterdefaultprivileges.html) và [quyền đối tượng](https://www.postgresql.org/docs/17/ddl-priv.html). Rà EXECUTE mặc định của PUBLIC nếu bổ sung hàm.
- Thử runtime đọc/ghi đúng tập cho phép, từ chối DDL và truy cập bảng quản trị. Kiểm quyền qua catalog nên tiếp tục chạy được kể cả có bảng thật. Chưa khẳng định Prisma Migrate đã chạy thành công.

## n8n

Đã kiểm SQLite qua header file, volume moment_n8n_data, cấu hình có quyền 600 và đối chiếu encryption key cục bộ mà không in giá trị. Không truy vấn bảng người dùng, bảng credential hay nội dung workflow. Cờ thiết lập công khai showSetupOnFirstLoad hiện là false. Trang đã qua bước thiết lập ban đầu, khác thời điểm báo cáo Phase 05. Không tạo Owner, không thử đăng nhập.

- Editor chỉ trên localhost:5678, hai endpoint health trả 200. Múi giờ tiến trình và lịch là Asia/Ho_Chi_Minh. Bật prune 168 giờ và 1.000 lượt, tắt lưu thành công, lỗi và chạy thủ công theo cấu hình.
- n8n chỉ tham gia moment_automation. Kiểm tra HTTP hai chiều với backend đạt. Không có WEBHOOK_URL ghi đè, chưa có webhook nghiệp vụ. Khi tích hợp, dùng tên n8n:5678 từ backend, xác thực theo chiều và kiểm lại URL sinh ra nếu thay cổng. Không public editor qua Caddy.
- **Medium trước khi xử lý dữ liệu nhạy cảm** · Runner nội bộ bị đánh dấu deprecated và thiếu Python 3. Không cần cài Python cho phạm vi hiện tại. Chỉ cho người tin cậy quản trị instance. Đánh giá [external task runners và cô lập thực thi](https://docs.n8n.io/hosting/configuration/task-runners/) trước khi chạy code do người khác cung cấp hoặc sử dụng dữ liệu thật.

## Caddy

[Caddyfile](../../infra/caddy/Caddyfile.dev) hợp lệ. Chỉ GET/HEAD /api/health được proxy, giữ /api. Header Content-Type là application/json và Cache-Control no-store. Trang chính trả HTML, giải nén được zstd. SPA fallback và năm asset khớp với bản build chỉ đọc. API lạ, đường dẫn nội bộ, quản trị, n8n và file riêng trong bộ thử trả 404.

**Low** · Header Server và X-Powered-By vẫn có thể cho biết công nghệ. Trước khi public cần đánh giá ẩn nhận dạng, CSP tương thích Web Flutter, nosniff và HTTPS. Không dùng HSTS trên HTTP loopback. Caddy hỗ trợ proxy WebSocket nhưng đường dẫn Socket.IO hiện bị chặn có chủ ý. Chỉ mở sau khi xác định handshake, origin, xác thực và timeout. Không đổi Nginx.

## Bash, an toàn dữ liệu và Git

- Cả 7 tệp Bash qua bash -n. Sáu lệnh có quyền thực thi. infra-common.sh được source, không cần bit thực thi. ShellCheck SKIPPED do không được cài sẵn. Đã gọi verify từ /tmp, kiểm nhãn project, cổng, mã thoát, timeout và đường dẫn.
- Bộ kiểm tra có giới hạn 300 giây và tối đa 100 giây chờ khi phải kết thúc. Dùng `./scripts/verify-infra.sh --read-only` khi đang làm việc. Lệnh không có cờ vẫn là bộ đầy đủ. Không dùng pause, xóa volume hoặc ghi dữ liệu vào SQLite. Kiểm tra persistence dựa vào nhận xét role và định danh tệp SQLite, không dựa vào số bảng. Sau khi thay marker hoặc đổi cơ chế lưu trữ cần cập nhật test tương ứng. Mất điện hoặc SIGKILL vẫn có thể ngăn xử lý thoát.
- Git kiểm tra .env bị ignore, tên đường dẫn, kiểu tệp, mẫu token/khóa và đối chiếu bốn giá trị cục bộ. Không đưa runtime, credential, log, APK hoặc dependency vào danh sách commit. Kiểm tra diff, danh sách tệp và blob staged trước commit. Không có thay đổi tài liệu lịch sử Phase 01–04 ngoài phần mục lục chung đã nối ở Phase 05.

## Chuẩn bị Phase 06

1. Chốt mapping và các [đề xuất DB-A đến DB-D](../phase-04/DATABASE_REVIEW.md). Chọn danh sách quyền DML và kiểm tra FK, CHECK cùng index cần SQL riêng trước khi viết migration.
2. Tách ba URL theo mục đích. NestJS chỉ nhận kết nối moment_app. Prisma CLI nhận kết nối migration bằng moment_migrator. Với development, quản trị viên chuẩn bị một DB shadow rỗng tách biệt, ví dụ moment_shadow, do role migration hoặc role shadow chuyên biệt sở hữu. Chỉ cấp quyền reset trong DB thử này. Tuyệt đối không trỏ shadow vào moment, database n8n hoặc bất kỳ DB có dữ liệu cần giữ.
3. Với Prisma 7, cấu hình datasource.url và datasource.shadowDatabaseUrl trong prisma.config.ts bằng biến môi trường riêng của CLI. migrate dev có thể reset DB shadow được cấu hình và phát lại migration để kiểm tra drift. Không cấp CREATEDB hay superuser cho moment_app hoặc migrator để làm việc này. migrate deploy không cần shadow. Tham khảo [Prisma Migrate và shadow database](https://www.prisma.io/docs/orm/prisma-migrate/understanding-prisma-migrate/shadow-database).
4. Cập nhật whitelist .dockerignore và dấu đầu vào build cho schema, cấu hình và mã sinh. Chạy generate ở builder trước TypeScript, chuyển client được sinh và dependency runtime cần thiết vào stage cuối. Tách CLI migration khỏi tiến trình khởi động API. Không đưa URL hoặc khóa thật vào build args, layer hoặc nhãn image.
5. Thử triển khai từ rỗng và nâng cấp trên bản sao có dữ liệu, kiểm tra quyền dương và âm, backup và restore. Giữ Health API hiện tại đo tiến trình, bổ sung readiness phụ thuộc DB khi có kết nối thật. Các mục trên mới là đề xuất.
