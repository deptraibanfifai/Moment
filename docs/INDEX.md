# Moment · Hồ sơ phân tích và kiến trúc

**Phase 02 · 29/12/2026 · Chờ chủ dự án duyệt.** Câu hỏi xuyên suốt là “Khi An gửi ảnh riêng cho Bình, liệu Chi có thể thấy ảnh từ bất kỳ đường truy cập nào không?”. Bộ tài liệu theo dõi câu hỏi này từ lúc chọn người nhận đến lúc thu hồi ảnh trên thiết bị mất mạng.

- **Muốn chốt phạm vi đồ án** — Đọc [tổng quan](01_PROJECT_OVERVIEW.md), [mốc demo và ngân sách giờ](12_DEVELOPMENT_ROADMAP.md), sau đó xem [Q01–Q07](15_DECISION_LOG.md).
- **Muốn kiểm tra một hành vi** — Tìm mã FR ở [02](02_SOFTWARE_REQUIREMENTS.md), ca sử dụng ở [03](03_USE_CASES.md), điều kiện BR ở [04](04_BUSINESS_RULES.md) và tiêu chí TC ở [11](11_TESTING_STRATEGY.md).
- **Muốn chuẩn bị cho Phase 03** — Đối chiếu [quyền truy cập](10_SECURITY_AND_PRIVACY.md), [giao dịch và đồng bộ](07_BACKEND_ARCHITECTURE.md) và [nhật ký quyết định](15_DECISION_LOG.md). Chưa có ERD, schema hoặc mã triển khai.

## Bản đồ tài liệu

| Tài liệu | Câu hỏi chính |
|---|---|
| [01 · Tổng quan](01_PROJECT_OVERVIEW.md) | Moment phục vụ ai, học gì từ Locket và Locket Dio? |
| [02 · Yêu cầu phần mềm](02_SOFTWARE_REQUIREMENTS.md) | 103 yêu cầu chức năng và 8 tiêu chí phi chức năng thuộc mốc nào? |
| [03 · Ca sử dụng](03_USE_CASES.md) | 12 hành trình diễn ra thế nào, nhánh lỗi ở đâu? |
| [04 · Quy tắc nghiệp vụ](04_BUSINESS_RULES.md) | 32 quy tắc xác định quan hệ, vòng đời ảnh và quyền ra sao? |
| [05 · Kiến trúc hệ thống](05_SYSTEM_ARCHITECTURE.md) | Biên phụ thuộc, monorepo, cổng và tài nguyên được bố trí thế nào? |
| [06 · Kiến trúc Flutter](06_FRONTEND_ARCHITECTURE.md) | State, điều hướng, camera và widget native phối hợp thế nào? |
| [07 · Kiến trúc NestJS](07_BACKEND_ARCHITECTURE.md) | Module nào xử lý transaction, quyền, ảnh và sự kiện? |
| [08 · Tự động hóa](08_AUTOMATION_ARCHITECTURE.md) | WF-01 đến WF-10 gọi ai, lỗi và retry ra sao? |
| [09 · Đặc tả UI/UX](09_UI_UX_SPECIFICATION.md) | 21 màn hình xử lý tải, trống, lỗi và khác biệt nền tảng thế nào? |
| [10 · Bảo mật và riêng tư](10_SECURITY_AND_PRIVACY.md) | Ai được xem gì, lưu token ở đâu, khi nào dọn file? |
| [11 · Kiểm thử](11_TESTING_STRATEGY.md) | 24 ca nghiệp vụ và các bài kiểm tra tự động hóa chứng minh điều gì? |
| [12 · Lộ trình](12_DEVELOPMENT_ROADMAP.md) | M0–M11 cần bao nhiêu thời gian, phụ thuộc nào phải làm trước? |
| [13 · Tương thích](13_PLATFORM_COMPATIBILITY.md) | Web Desktop, Web Mobile, Android và iOS khác nhau ở đâu? |
| [14 · Rủi ro](14_TECHNICAL_RISKS.md) | Cần thử gì sớm và khi nào phải dừng phát hành? |
| [15 · Nhật ký quyết định](15_DECISION_LOG.md) | Điều gì đã chốt và câu hỏi nào còn mở? |

## Cách đọc

**Đã xác nhận** là yêu cầu của chủ dự án, **xác minh** là dữ kiện kèm nguồn và giới hạn kiểm chứng, **đề xuất** là lựa chọn của người thiết kế. Các sơ đồ và ví dụ API đều mô tả hệ thống dự kiến. Mã FR định danh hành vi, BR định danh quy tắc. C là demo nhỏ đề xuất, A hoàn thành đích 1.0, V dành cho 1.5 và L thuộc backlog 2.0. Dấu + là mục tùy duyệt. Mã module không phải thứ tự triển khai.

| Theo dõi ví dụ | Hành trình | Quy tắc | Kiểm chứng |
|---|---|---|---|
| FR-AUTH-002 · OTP | UC-01, UI-05, WF-01 | BR-AUTH-002 | TC-03, 20, 22 |
| FR-FRIEND-002 · Mời chéo | UC-04, UI-14, WF-04 | BR-FRIEND-001, BR-FRIEND-002 | TC-08, 09 |
| FR-MOMENT-005 · Chỉ gửi Bình | UC-06, UI-09, WF-03 | BR-MOMENT-002, BR-MOMENT-003 | TC-13, 14 |
| FR-WIDGET-002 · Chặn sau gửi | UC-05, UC-09, UI-19 | BR-FRIEND-005, BR-WIDGET-001 | TC-10, 23, 24 |

## Tra cứu 12 sơ đồ Mermaid

| Nơi đọc | Sơ đồ |
|---|---|
| [03](03_USE_CASES.md) | Use Case Overview, Authentication Sequence, Friend Request Sequence, Upload Moment Sequence |
| [04](04_BUSINESS_RULES.md) | Friendship State, Moment Lifecycle State |
| [05](05_SYSTEM_ARCHITECTURE.md) | System Context, System Architecture, Deployment Architecture |
| [06](06_FRONTEND_ARCHITECTURE.md) | Widget Update Sequence |
| [07](07_BACKEND_ARCHITECTURE.md) | Realtime Notification Sequence |
| [08](08_AUTOMATION_ARCHITECTURE.md) | n8n Integration |

## Tài liệu giữ nguyên từ Phase 01

[Hướng dẫn môi trường](ENVIRONMENT_SETUP.md) và [báo cáo cài đặt ban đầu](INSTALLATION_REPORT.md) ghi trạng thái ở thời điểm thiết lập. Docker đã chạy ở lần kiểm tra Phase 02. Xem [bảng đối chiếu](13_PLATFORM_COMPATIBILITY.md) trước khi dùng các ghi chú cũ về Docker và Flutter Doctor.

## Phase 03 · Thiết kế cơ sở dữ liệu

Phần trên giữ nguyên hồ sơ Phase 02 tại thời điểm lập. [Mục lục database](database/00_DATABASE_INDEX.md) dẫn đến 19 tài liệu thiết kế PostgreSQL và Prisma 7. Xem [Master ERD](database/05_MASTER_ERD.md), [từ điển dữ liệu](database/03_DATA_DICTIONARY.md), [truy vết yêu cầu](database/16_REQUIREMENT_TRACEABILITY.md) và [quyết định còn chờ duyệt](database/18_DATABASE_DECISIONS.md). Chưa triển khai database thực tế.

## Phase 04 · Khởi tạo monorepo

[Mục lục Phase 04](phase-04/00_INDEX.md) giới thiệu Flutter Bootstrap và NestJS Health API. Xem [lệnh chạy](phase-04/05_DEVELOPMENT_COMMANDS.md), [kết quả kiểm tra](phase-04/07_VALIDATION_REPORT.md) và [rà soát thiết kế dữ liệu](phase-04/DATABASE_REVIEW.md). Các đề xuất DB-A đến DB-D vẫn chờ duyệt.

## Phase 05 · Hạ tầng phát triển

[Mục lục hạ tầng](phase-05/00_INDEX.md) hướng dẫn dùng Docker Compose với PostgreSQL, NestJS, n8n và Caddy. Xem [lệnh vận hành](phase-05/09_DEVELOPER_COMMANDS.md), [tạo Owner n8n](phase-05/05_N8N_SETUP.md) và [báo cáo 20 kiểm tra](phase-05/11_VALIDATION_REPORT.md). Ở cuối Phase 05, Prisma và các chức năng nghiệp vụ chưa được triển khai.

[Phase 05.3](phase-05/13_FINAL_HARDENING.md) cập nhật cách kiểm tra secret khi chỉ còn volume, build lại Flutter Web và khôi phục sau lỗi.

## Phase 06 · Prisma ORM, Web-First Architecture và Database MVP

[Mục lục Phase 06](phase-06/00_INDEX.md) tổng hợp toàn bộ triển khai database MVP 1.0: [quyết định Web-First & rà soát thiết kế](phase-06/06_WEB_FIRST_AND_DESIGN_REVIEW.md), [Schema & ERD thực tế](phase-06/07_SCHEMA_AND_ERD.md), [Migration, phân quyền & hiệu năng](phase-06/08_MIGRATION_PRIVILEGES_AND_PERFORMANCE.md), [Seed, kiểm thử & backup](phase-06/09_TESTING_BACKUP_AND_COMMANDS.md) và [báo cáo tổng kết Phase 06](phase-06/10_PHASE_06_FINAL_REPORT.md). Tài liệu lịch sử Phase 06.1 được giữ nguyên trong cùng thư mục.

## Phase 07 · Midnight Violet

[Frontend Flutter Web](phase-07/00_INDEX.md) · [Thiết kế](phase-07/03_DESIGN_SYSTEM.md) · [Chạy demo](phase-07/12_DEVELOPER_GUIDE.md) · [Kiểm thử](phase-07/11_TESTING_REPORT.md) · [Bàn giao](phase-07/13_FINAL_REPORT.md).
