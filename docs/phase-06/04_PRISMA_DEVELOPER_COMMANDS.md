# 04 · Lệnh thực hành và xử lý lỗi

## Cài từ lockfile và kiểm tra mã

Chạy trong Bash từ root dự án. Trên máy khác, thay bước nạp node.bash bằng cách kích hoạt Node 24 trên máy đó.

```bash
source ~/.config/moment/node.bash
cd backend
node -v
npm -v
npm ci
npm ls prisma @prisma/client @prisma/adapter-pg pg @types/pg
./node_modules/.bin/prisma version
npm run prisma:format -- --check
npm run prisma:validate
npm run prisma:generate
npm run build
```

Dùng `npm run prisma:format` để ghi định dạng vào file khi đang sửa schema. Cờ `--check` chỉ kiểm tra. Sau checkout mới, cần generate trước khi chạy riêng Jest, typecheck hoặc lint. Các lệnh build và start từ mã nguồn đã tự generate. Không thêm mã sinh vào Git.

## Kiểm tra kết nối trên Ubuntu

Cần PostgreSQL của Moment đang hoạt động. Nếu cụm chưa chạy, xem [cách khởi động](../phase-05/09_DEVELOPER_COMMANDS.md). Lệnh up có thể thay container backend khi cấu hình hoặc image mới. Với cụm cũ chưa có dấu, làm theo [quy trình ghi dấu](../phase-05/08_ENVIRONMENT_AND_SECRETS.md) khi còn đủ hai container dữ liệu.

```bash
# Tại backend
npm run db:check
npm run start:dev:db
```

`db:check` tự build, khởi chạy một Nest context, truy vấn và thoát. Kết quả mong đợi chứa `PASSED`, `database=moment`, `role=moment_app` và `read-only`. `start:dev:db` bật chế độ watch với cấu hình runtime. Dùng Ctrl+C để dừng phiên watch của mình. Nếu chỉ cần Health API, dùng `npm run start:dev`.

## Kiểm tra trong Docker

Chạy từ root khi container backend đã được tạo từ image Phase 06.1. Container Phase 05 đang chạy từ trước chưa có Client và file check.js mới. Image production không chứa CLI nên gọi trực tiếp JavaScript đã biên dịch.

```bash
(source scripts/infra-common.sh && infra_init && infra_compose exec -T backend node dist/infrastructure/database/check.js)
```

## Bộ kiểm tra

```bash
# Tại backend
npm ls --all >/dev/null
npm audit
npm run format:check
npm run typecheck
npm run lint
npm test -- --runInBand
npm run test:e2e -- --runInBand

# Quay về root
cd ..
python3 scripts/tests/test_infra.py
./scripts/verify-infra.sh --read-only
```

Bộ hồi quy dùng fixture tạm. Bộ read-only kiểm tra cụm đang chạy và bỏ qua những bước có thể restart dịch vụ. Không bỏ cờ này nếu cần giữ hoạt động liên tục.

## Xử lý lỗi

| Dấu hiệu | Cách kiểm tra |
|---|---|
| Không tìm thấy generated/prisma/client | Kiểm tra đúng thư mục backend, chạy npm ci rồi prisma:generate bằng script npm của dự án |
| CLI khác phiên bản Client | Xem npm ls và version cục bộ. Khôi phục đúng lockfile. Tránh lấy CLI mới ngẫu nhiên từ registry |
| Không đọc được tệp mật khẩu | Kiểm tra mount app_password hoặc nguồn runtime cấp riêng. Chỉ kiểm tra quyền và sự tồn tại, không in nội dung |
| BLOCKED do dấu volume | Đối chiếu Docker context, bản .env gốc và hai volume. Xem [khôi phục](../phase-05/13_FINAL_HARDENING.md). Không xóa dấu hay tạo khóa thay thế |
| BLOCKED do khóa hạ tầng | Chờ lệnh đang chạy kết thúc. Dùng `lslocks` và `ps` kiểm tra tiến trình bị tạm dừng trong terminal trước khi chạy lại |
| db:check trả mã khác 0 | Xem trạng thái PostgreSQL, role, port và địa chỉ theo [môi trường](02_DATABASE_CONNECTION.md). Kiểm tra quyền từ catalog. Lỗi được rút gọn để tránh lộ thông tin đăng nhập |
| Health API đạt nhưng kết nối lỗi | Endpoint chỉ xác nhận NestJS đang phản hồi. Dùng db:check để thử đúng đường kết nối |
| CLI từ chối URL | Kiểm tra role và tên DB theo [bảng phân quyền](03_DATABASE_ROLES.md). Các lệnh kiểm tra schema hiện tại không cần URL migration |

Không gửi .env, URL có mật khẩu, log thô hoặc đầu ra Compose đã nội suy lên GitHub hay chat.
