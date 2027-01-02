# 09 · Seed Data, Kiểm thử, Backup/Restore và Lệnh Thực hành

**Phase 06.6 · 31/12/2026.**

## 1. Dữ liệu mẫu phát triển (Development Seed)

- Script: [backend/src/infrastructure/database/seed.ts](../../backend/src/infrastructure/database/seed.ts)
- Chặn chạy nếu `NODE_ENV === 'production'`.
- Sử dụng UUID cố định (`SEED_IDS`) và `upsert`, chạy lại nhiều lần không tạo bản ghi trùng và không xóa dữ liệu khác.
- Dữ liệu mẫu giả lập: 4 tài khoản (`an_dev`, `binh_dev`, `chi_dev`, `duy_dev`), thiết bị Web, phiên, refresh token hash, quan hệ bạn bè (`an–binh` active, `an–duy` ended), lời mời `chi → an`, chặn `chi → duy`, 1 Moment của An gửi riêng Bình kèm media variants, view, reaction `❤️`, notification, delivery, outbox event và sync event. Không gửi email thật, không gọi n8n webhook.

## 2. Kiểm thử tự động hóa

| Bộ kiểm thử | Lệnh | Phạm vi & kết quả |
|---|---|---|
| Unit tests | `npm run test` | `database.spec.ts`, `health.controller.spec.ts`, `app.config.spec.ts` (20/20 passed) |
| API E2E | `npm run test:e2e` | `health.e2e-spec.ts` (2/2 passed) |
| DB Integration (`moment_test`) | `npm run db:test` | Migration từ DB rỗng, lặp lại migration, `db-privileges.sh`, 12 ca kiểm thử A–Z (catalog 22/13/28/49/66, seed idempotency, CHECKs, FK RESTRICT, least privilege `moment_app`, cách ly `moment_shadow`, rollback, concurrency `pu_requests_pair`, chống trùng lặp, `/api/health/ready`) |
| Infra unit tests | `python3 scripts/tests/test_infra.py` | 21/21 passed |
| Hạ tầng read-only | `./scripts/verify-infra.sh --read-only` | 15 passed, 5 skipped (chỉ đọc) |

## 3. Backup và Restore PostgreSQL

- **Tạo backup trước khi thay đổi DB:**
  ```bash
  cd ~/Projects/moment
  ./scripts/db-backup.sh
  ```
  Tệp `.dump` (custom format) và `.sha256` được lưu ngoài Git tại `~/.local/share/moment/backups/` với quyền `600`. Script tự kiểm tra khả năng đọc qua `pg_restore --list`.
- **Quy trình restore lên database tạm (không ghi đè `moment` đang chạy):**
  ```bash
  sha256sum -c ~/.local/share/moment/backups/<file>.dump.sha256
  docker exec -i moment-postgres-1 psql -U moment_admin -d postgres -c "CREATE DATABASE moment_restore_check OWNER moment_migrator TEMPLATE template0;"
  docker exec -i moment-postgres-1 pg_restore -U moment_admin -d moment_restore_check --no-owner < ~/.local/share/moment/backups/<file>.dump
  ```

## 4. Lệnh thực hành cho Developer

Chạy trong `backend/` sau khi `source ~/.config/moment/node.bash`:

| Lệnh | Mục đích |
|---|---|
| `npm run db:validate` / `prisma:validate` | Kiểm tra cú pháp `prisma/schema.prisma` |
| `npm run db:generate` / `prisma:generate` | Sinh Prisma Client vào `src/generated/prisma` |
| `npm run db:provision` | Tạo `moment_shadow` và đồng bộ quyền role (idempotent) |
| `npm run db:migrate:status` | Kiểm tra trạng thái migration trên `moment` bằng `moment_migrator` |
| `npm run db:migrate:deploy` | Áp dụng migration đã review lên `moment` |
| `npm run db:privileges` | Cấp quyền tối thiểu cho `moment_app` trên `moment` |
| `npm run db:check` | Kiểm tra kết nối runtime `moment_app` (`SELECT 1`, read-only) |
| `npm run db:backup` | Tạo backup có checksum và kiểm tra `pg_restore --list` |
| `npm run db:test` | Chạy toàn bộ test tích hợp DB trên `moment_test` độc lập |
| `npm run db:seed` | Nạp dữ liệu mẫu phát triển (idempotent, khi chủ động cần) |
| `npm run db:verify` | Chạy chuỗi `validate`, `generate`, `db:check`, `migrate:status` |

### Bàn giao

Test DB tạo một container PostgreSQL 17 riêng trên tmpfs, dùng cổng loopback do Docker cấp và mật khẩu mới cho mỗi lượt. Script dùng image postgres:17.12-bookworm đã có trên máy. Quyền ứng dụng được áp dụng trong một transaction. Đã phục hồi toàn bộ một bản backup Moment trên cluster cô lập khác và đối chiếu nội dung cả 23 bảng public, gồm lịch sử Prisma.
