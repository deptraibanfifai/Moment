# Phase 06.1 · Prisma ORM và kết nối PostgreSQL

Mục tiêu của bài này là đi từ một chương trình NestJS đến một truy vấn đọc thật trong database `moment`. PostgreSQL đã có từ Phase 05. Trong bài này schema Prisma chỉ khai báo công cụ sinh mã và loại database. Chưa áp dụng ERD vào PostgreSQL.

| Thứ tự | Nội dung |
|---|---|
| [01 · Thiết lập Prisma](01_PRISMA_SETUP.md) | ORM, schema, Client và cách chọn phiên bản |
| [02 · Kết nối](02_DATABASE_CONNECTION.md) | NestJS dùng adapter và pool ra sao trên Ubuntu và Docker |
| [03 · Phân quyền](03_DATABASE_ROLES.md) | Tài khoản nào được làm gì, vì sao phải tách DB shadow |
| [04 · Lệnh thực hành](04_PRISMA_DEVELOPER_COMMANDS.md) | Cài dependency, kiểm tra PostgreSQL và xử lý lỗi |
| [05 · Báo cáo](05_PHASE_06_1_REPORT.md) | Tệp thay đổi, kết quả đo, giới hạn và điều kiện cho bước tiếp theo |

**Tự kiểm tra** — Thử giải thích vì sao Health API vẫn trả 200 khi DB không truy cập được. Sau đó đọc [truy vấn kiểm tra](../../backend/src/infrastructure/database/check.ts) để tìm ba bằng chứng về database đích, role đang sử dụng và quyền của role.

[Mục lục dự án](../INDEX.md) · [ERD đề xuất](../database/05_MASTER_ERD.md) · [Đối chiếu secret và volume](../phase-05/08_ENVIRONMENT_AND_SECRETS.md)
