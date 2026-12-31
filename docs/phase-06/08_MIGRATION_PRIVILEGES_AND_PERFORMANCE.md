# 08 · Migration, Shadow Database, Phân quyền và Hiệu năng

**Phase 06.3 & 06.4 · 31/12/2026.**

## 1. Shadow Database và Migration

- **Shadow database:** `moment_shadow` được tạo độc lập trên cùng PostgreSQL instance, thuộc sở hữu của `moment_migrator`. `moment_app` bị `REVOKE ALL` trên `moment_shadow` và không thể kết nối.
- **Provisioning idempotent:** Script [scripts/db-provision.sh](../../scripts/db-provision.sh) có thể chạy lại an toàn trên volume đã tồn tại mà không phụ thuộc vào `/docker-entrypoint-initdb.d`.
- **Migration đầu tiên:** `backend/prisma/migrations/20261231023320_init_moment_schema/migration.sql` bao gồm DDL sinh từ `schema.prisma` cộng thêm **49 CHECK constraints** và **18 partial/functional indexes** được rà soát thủ công.
- **Nguyên tắc vận hành:** Luôn chạy migration qua [scripts/with-migration-db.sh](../../scripts/with-migration-db.sh) (dùng `moment_migrator`). Tuyệt đối không dùng `prisma migrate reset` hay `prisma db push --force-reset` trên database `moment`.

## 2. Ma trận phân quyền PostgreSQL

Áp dụng tự động và có thể chạy lại qua [scripts/db-privileges.sh](../../scripts/db-privileges.sh).

| Role | Thuộc tính | Database `moment` | Database `moment_shadow` | Bảng nghiệp vụ (21 bảng) | Bảng `audit_logs` | Bảng `_prisma_migrations` |
|---|---|---|---|---|---|---|
| `moment_app` | `NOSUPERUSER NOCREATEDB NOCREATEROLE` | `CONNECT`, `USAGE` schema `public` (không `CREATE`) | **Bị từ chối** | `SELECT, INSERT, UPDATE, DELETE` | `SELECT, INSERT` (append-only) | **Bị từ chối** |
| `moment_migrator` | `NOSUPERUSER NOCREATEDB NOCREATEROLE` | `CONNECT`, `USAGE, CREATE` schema `public` | Owner (`CONNECT, CREATE, TEMP`) | Owner | Owner | Owner |
| `moment_admin` | `SUPERUSER` (chỉ provisioning & backup) | Toàn quyền quản trị | Toàn quyền quản trị | Toàn quyền | Toàn quyền | Toàn quyền |

## 3. Chiến lược Index và Hiệu năng

Toàn bộ **66 index** (22 PK, 14 UNIQUE, 5 partial unique, 25 B-tree/partial B-tree) phục vụ các truy vấn trọng yếu:
- **Đăng nhập / Profile:** `uq_users_email` (`email_norm`), `uq_profiles_name` (`username`).
- **Phiên & Token:** `pu_sessions_open` (1 phiên mở/thiết bị), `ix_sessions_due` (quét hết hạn), `uq_refresh_hash`, `pu_refresh_live` (1 lá chưa dùng/phiên).
- **Bạn bè & Chặn:** `pu_requests_pair` (biểu thức `LEAST/GREATEST` chặn pending chéo), `pu_friendships_active` & `ix_friendships_reverse` (tra hai chiều active), `ix_blocks_target`.
- **Moment & Feed:** `ix_moments_recent` (`published_at DESC, id DESC WHERE deleted_at IS NULL`) cho cursor pagination, `ix_recipients_user`, `ix_recipients_epoch` (thu hồi nhanh theo `friendship_id`).
- **Inbox, Outbox & Dọn dẹp:** `ix_notices_feed`, `ix_notices_unread`, `ix_outbox_due`, `ix_outbox_lease`, `ix_media_cleanup`, `ix_idem_expiry`.

> **Lưu ý hiệu năng:** Ở Phase 06 mới xác minh cấu trúc index và kích thước rỗng/seed nhỏ. Khi có dữ liệu giả lập quy mô lớn ở Phase 07/08, cần chạy `EXPLAIN (ANALYZE, BUFFERS)` cho các truy vấn feed, bạn bè và outbox worker.

## 4. Tích hợp NestJS & Outbox

- `DatabaseModule` cung cấp `PrismaService` dùng chung một `PrismaClient` (khởi tạo lazy qua `@prisma/adapter-pg`, pool `max: 5`, `connectionTimeoutMillis: 5000`, `idleTimeoutMillis: 10000`) và đóng kết nối sạch trong `onModuleDestroy`.
- `GET /api/health` giữ nguyên độc lập với DB; bổ sung `GET /api/health/ready` kiểm tra `SELECT 1` trong transaction `READ ONLY` với timeout 2000ms, trả HTTP 200 hoặc 503 mà không lộ connection string, mật khẩu hay stack trace.
