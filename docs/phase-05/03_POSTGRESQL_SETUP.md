# 03 · PostgreSQL 17

Cấu hình mặc định dùng DB `moment` ở `127.0.0.1:5432`, UTF8 và UTC. Mạng Docker dùng `postgres:5432`. Volume `moment_postgres_data` được gắn vào `/var/lib/postgresql/data` theo bố cục PostgreSQL 17.

| Role mặc định | Phạm vi |
|---|---|
| `moment_admin` | Bootstrap và quản trị cụm riêng. Không truyền cho backend |
| `moment_app` | LOGIN, CONNECT DB moment, USAGE trên public. Không tạo bảng, schema, bảng tạm, role, DB, không replication, superuser hay BYPASSRLS |
| `moment_migrator` | LOGIN, CONNECT, USAGE và CREATE trong public để chuẩn bị DDL. Không phải superuser. Chưa cấp quyền tạo DB cho shadow database |

[SQL khởi tạo](../../infra/postgres/init/10-roles.sql) thu hồi quyền mặc định của PUBLIC trong DB và schema, giới hạn kết nối DB quản trị, tách mật khẩu cho từng role. Cần cấp riêng quyền bảng và sequence cần thiết khi có mô hình thực tế. Hiện chưa cấp quyền DML trên bảng nghiệp vụ. SQL tạo một dấu nhận biết ngẫu nhiên trong nhận xét của role runtime để kiểm tra restart, không thêm bảng thử.

Image [PostgreSQL chính thức](https://hub.docker.com/_/postgres) chạy tệp init theo thứ tự tên khi thư mục dữ liệu mới. Lần sau dùng cluster đã có. Sửa SQL hoặc đổi giá trị trong .env không áp lại quyền hoặc mật khẩu cho volume cũ. Nếu init dang dở, đọc log và kiểm tra catalog trước khi lập phương án sửa. Không tự xóa volume.

## Kiểm tra đường kết nối thật

Tại root, chạy lệnh sau trong Bash. Chuỗi lệnh chỉ đọc mật khẩu trong container và truyền tạm cho psql. Không bật shell tracing.

```bash
docker compose -p moment --env-file infra/docker/.env -f infra/docker/compose.dev.yaml \
  exec -T postgres sh -ec '
    export PGPASSWORD="$(cat /run/secrets/app_password)"
    exec psql -XAtw -h 127.0.0.1 -U "$MOMENT_DB_USER" -d "$POSTGRES_DB"
  ' <<'SQL'
SELECT current_database(), current_user, 1;
SHOW server_version;
SHOW server_encoding;
SHOW timezone;
SELECT has_schema_privilege('public','CREATE');
SQL
```

Kết quả mong đợi là `moment|moment_app|1`, phiên bản 17.x, UTF8, UTC và `f`. pg_isready chỉ báo server nhận kết nối, nên phải kiểm tra psql riêng. Kết nối TCP dùng SCRAM. Unix socket nội bộ của image dùng trust trong cụm phát triển này. Chỉ người đáng tin cậy được quyền truy cập Docker. Không chia sẻ đường dẫn socket.

Ở bước tích hợp dữ liệu sau này cần xem lại [mapping](../database/15_PRISMA_MAPPING.md), chọn quyền runtime theo từng bảng, xử lý shadow database riêng và thử restore trên bản sao. Chưa cài Prisma hoặc thực hiện migration nghiệp vụ.
