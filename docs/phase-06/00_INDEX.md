# Phase 06 · Prisma ORM, Web-First Architecture và PostgreSQL Database

Phase 06 được chia thành **Phase 06.1** (tích hợp Prisma Client & kết nối ban đầu) và **Phase 06.2–06.7** (chốt chiến lược Flutter Web-First, triển khai đầy đủ 22 bảng MVP, 49 CHECK, 66 index, shadow database, phân quyền tối thiểu, seed, automated tests và Docker runtime).

## Tài liệu Phase 06.1 (Lịch sử thiết lập ban đầu)

| Thứ tự | Nội dung |
|---|---|
| [01 · Thiết lập Prisma](01_PRISMA_SETUP.md) | ORM, schema, Client và cách chọn phiên bản |
| [02 · Kết nối](02_DATABASE_CONNECTION.md) | NestJS dùng adapter và pool ra sao trên Ubuntu và Docker |
| [03 · Phân quyền](03_DATABASE_ROLES.md) | Tài khoản nào được làm gì, vì sao phải tách DB shadow |
| [04 · Lệnh thực hành](04_PRISMA_DEVELOPER_COMMANDS.md) | Cài dependency, kiểm tra PostgreSQL và xử lý lỗi |
| [05 · Báo cáo Phase 06.1](05_PHASE_06_1_REPORT.md) | Bằng chứng và giới hạn của mốc 06.1 |

## Tài liệu Phase 06 Hoàn chỉnh (06.1.3 – 06.7)

| Thứ tự | Nội dung |
|---|---|
| [06 · Web-First & Rà soát thiết kế](06_WEB_FIRST_AND_DESIGN_REVIEW.md) | Chiến lược Flutter Web-First (1.0 Web, 1.5 Android, 2.0 iOS) và rà soát DB-A..DB-D |
| [07 · Schema & ERD Thực tế](07_SCHEMA_AND_ERD.md) | 22 model, 13 enum, Mermaid ERD theo nhóm nghiệp vụ |
| [08 · Migration, Phân quyền & Hiệu năng](08_MIGRATION_PRIVILEGES_AND_PERFORMANCE.md) | `moment_shadow`, `migrate deploy`, ma trận quyền và chiến lược 66 index |
| [09 · Seed, Kiểm thử, Backup & Lệnh](09_TESTING_BACKUP_AND_COMMANDS.md) | Seed idempotent, bộ test A–Z, backup/restore và lệnh `db:*` |
| [10 · Báo cáo tổng kết Phase 06](10_PHASE_06_FINAL_REPORT.md) | Kết quả nghiệm thu toàn bộ Phase 06 và mức độ sẵn sàng cho Phase 07 |

**Tự kiểm tra** — Thử giải thích vì sao Health API vẫn trả 200 khi DB không truy cập được. Sau đó đọc [truy vấn kiểm tra](../../backend/src/infrastructure/database/check.ts) để tìm ba bằng chứng về database đích, role đang sử dụng và quyền của role.

[Mục lục dự án](../INDEX.md) · [ERD đề xuất](../database/05_MASTER_ERD.md) · [Đối chiếu secret và volume](../phase-05/08_ENVIRONMENT_AND_SECRETS.md)
