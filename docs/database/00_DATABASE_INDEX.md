# Moment · Phase 03 — Thiết kế database

**Trạng thái Proposed · Pending Approval · 29/12/2026.** Đây là hồ sơ thiết kế cho MVP 1.0. Không có cơ sở dữ liệu, mã triển khai, migration hoặc dữ liệu thật. Quay về [mục lục Moment](../INDEX.md).

## Cách đọc nhanh

- Để báo cáo đồ án, bắt đầu với [01](01_DATABASE_OVERVIEW.md), xem [Master ERD](05_MASTER_ERD.md) rồi trình bày tình huống A gửi riêng B và C trong [11](11_MEDIA_AND_PRIVACY.md).
- Để soát tính đúng, lấy một mã FR ở [16](16_REQUIREMENT_TRACEABILITY.md), đối chiếu cột tại [03](03_DATA_DICTIONARY.md), khóa tại [07](07_CONSTRAINTS.md), transaction tại [09](09_TRANSACTION_CONCURRENCY.md) và kết quả kỳ vọng tại [17](17_DATABASE_TEST_CASES.md).
- Để quyết định triển khai, đọc [các điểm chưa chốt](18_DATABASE_DECISIONS.md), [mapping](15_PRISMA_MAPPING.md) và điều kiện cuối trang. Mọi con số dưới đây thuộc thiết kế dự kiến.

## Quy mô và quy ước đếm

| Hạng mục | Tổng | Quy ước |
|---|---:|---|
| Bảng / cột | 22 / 191 | Core và Extended, không cộng các ý tưởng tương lai |
| Primary key | 22 | Một khóa mỗi bảng, gồm cả PK ghép |
| Quan hệ vật lý / FK | 28 / 28 | 6 quan hệ tối đa 1–1, 22 quan hệ 1–nhiều. Mỗi FK ghép tính một. Không cộng cạnh suy diễn |
| UNIQUE ngoài PK | 14 | Constraint đầy đủ, không tính 5 partial unique index |
| CHECK / enum | 49 / 13 | Mỗi tên là một điều kiện hoặc một miền riêng |
| Index | 66 | 22 PK + 14 UNIQUE + 5 partial unique + 25 non-unique. Có 18 index có predicate trong tổng này |
| Transaction / test | 18 / 34 | Kịch bản thiết kế, chưa chạy SQL |
| Sơ đồ | 12 | 6 ERD và 6 sơ đồ luồng |
| Truy vết | 103 FR, 32 BR, 8 NFR | 74 FR thuộc C/A kể cả A+ và 29 FR để sau |

## Mục lục

| Tài liệu | Nội dung |
|---|---|
| [01_DATABASE_OVERVIEW.md](01_DATABASE_OVERVIEW.md) | Khóa, 3NF, chiến lược tình bạn và ví dụ vấn đáp |
| [02_ENTITY_ANALYSIS.md](02_ENTITY_ANALYSIS.md) | Đánh giá 21 bảng tham khảo và phạm vi triển khai |
| [03_DATA_DICTIONARY.md](03_DATA_DICTIONARY.md) | Từng cột, kiểu PostgreSQL/Prisma, mặc định, ví dụ và vòng đời |
| [04_RELATIONSHIP_DESIGN.md](04_RELATIONSHIP_DESIGN.md) | Mỗi quan hệ, bản số, FK và hành vi xóa |
| [05_MASTER_ERD.md](05_MASTER_ERD.md) | Master ERD với đầy đủ bảng và khóa |
| [06_MODULE_ERD.md](06_MODULE_ERD.md) | Năm ERD chi tiết theo nhóm nghiệp vụ |
| [07_CONSTRAINTS.md](07_CONSTRAINTS.md) | Miền giá trị, constraint, phân công kiểm soát |
| [08_INDEX_STRATEGY.md](08_INDEX_STRATEGY.md) | Danh mục index và đường truy vấn |
| [09_TRANSACTION_CONCURRENCY.md](09_TRANSACTION_CONCURRENCY.md) | Biên commit, khóa, rollback và retry |
| [10_AUTHENTICATION_DESIGN.md](10_AUTHENTICATION_DESIGN.md) | Tài khoản, thiết bị, OTP, rotation và giới hạn |
| [11_MEDIA_AND_PRIVACY.md](11_MEDIA_AND_PRIVACY.md) | Upload ảnh, snapshot người nhận và thu hồi quyền |
| [12_OUTBOX_AND_AUTOMATION.md](12_OUTBOX_AND_AUTOMATION.md) | Outbox, n8n, chống lặp và các cấp ACK |
| [13_REALTIME_SYNCHRONIZATION.md](13_REALTIME_SYNCHRONIZATION.md) | Thứ tự commit, cursor và thiết bị offline |
| [14_DATA_LIFECYCLE.md](14_DATA_LIFECYCLE.md) | Data Retention Matrix và phục hồi dữ liệu |
| [15_PRISMA_MAPPING.md](15_PRISMA_MAPPING.md) | PostgreSQL 17, Prisma 7.10.1 và ngoại lệ cần SQL |
| [16_REQUIREMENT_TRACEABILITY.md](16_REQUIREMENT_TRACEABILITY.md) | Truy vết toàn bộ FR, BR và NFR |
| [17_DATABASE_TEST_CASES.md](17_DATABASE_TEST_CASES.md) | Kịch bản test DB, API và các điểm lỗi |
| [18_DATABASE_DECISIONS.md](18_DATABASE_DECISIONS.md) | Giả định, mâu thuẫn và quyết định cần chốt |

## Bảng theo mốc

**MVP Core · 16 bảng** — `users`, `user_profiles`, `devices`, `sessions`, `refresh_tokens`, `verification_codes`, `friend_requests`, `friendships`, `user_blocks`, `media_assets`, `media_variants`, `moments`, `moment_recipients`, `moment_reactions`, `outbox_events`, `idempotency_keys`.

**MVP Extended · 6 bảng** — `user_settings`, `moment_views`, `notifications`, `notification_deliveries`, `sync_events`, `audit_logs`.

Core hỗ trợ luồng demo C. Extended bổ sung quản lý cài đặt, viewer, inbox, giao push, đồng bộ gia tăng và audit. Một số cột chuẩn bị cho M6/M8 nằm trên bảng Core để tránh tách gượng ép. Có thể dùng log ứng dụng an toàn trong demo trước khi thêm audit_logs. Không cần tạo bảng riêng cho từng workflow hoặc widget.

## Kiểm tra và giới hạn

- Đã phân tích cú pháp và **render ra SVG** trên Chrome headless bằng Mermaid tích hợp sẵn trong VS Code. Đã kiểm tra các hình Friendship lifecycle (01), Master (05), Authentication, Friendship, Moment and Media, Notification, Automation and Outbox (06), Refresh token rotation (10), Media upload lifecycle, Moment lifecycle, Moment permission revocation (11) và Outbox retry lifecycle (12). Không còn hình Phase 03 chưa thử render. Kết quả xác nhận tạo SVG có viewBox và nội dung, chưa đánh giá trực quan mọi trình xem.
- Kiểm tra tĩnh đối chiếu tên bảng, PK/FK, kiểu và khóa đích, bản số, trường trên sơ đồ module, tên index, cột được tham chiếu, mã nghiệp vụ và liên kết. Rà soát logic việc xóa, khóa và các ràng buộc theo kịch bản. Không thể chứng minh bằng Markdown rằng migration, deadlock handling, kế hoạch thực thi, giới hạn tải hoặc quyền ứng dụng đã đúng trên DB thật.
- Đợt kiểm tra cuối bao phủ 194 lượt liên kết Markdown nội bộ trên toàn bộ docs và 30 URL nguồn riêng của Phase 03. Đối chiếu checksum xác nhận các tệp cũ giữ nguyên, riêng INDEX của docs chỉ nối thêm mục mới.
- Chưa có benchmark, kết quả prisma validate hay test nghiệp vụ. Những việc này cần môi trường triển khai được phép. Không dùng con số thiết kế làm kết quả chạy thực.

## Trước Phase 04

Mô hình đã đủ chi tiết để duyệt. Rủi ro chính là mọi writer phải tuân thủ thứ tự khóa, fan-out trên user nhiều bạn, chống gửi trùng khi mất ACK provider, tuổi cache thiết bị, dọn file không cùng transaction và drift khi giữ CHECK hoặc index ngoài Prisma. Xem thêm [rủi ro hệ thống](../14_TECHNICAL_RISKS.md).

Cần chủ dự án xác nhận Q01–Q07, chọn mức Core/Extended cho đợt đầu, chính sách retention và tái sử dụng định danh, phương án migration Prisma, nhà cung cấp và điều kiện khôi phục. Các mục còn lại giữ trạng thái trong [18](18_DATABASE_DECISIONS.md). **Chưa chuyển sang Phase 04.**
