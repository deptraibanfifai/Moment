# 16 · Truy vết yêu cầu

Đối chiếu [103 FR và 8 NFR](../02_SOFTWARE_REQUIREMENTS.md), [32 BR](../04_BUSINESS_RULES.md), [ca sử dụng](../03_USE_CASES.md) và [TC](../11_TESTING_STRATEGY.md). TX và DBT lần lượt thuộc [giao dịch](09_TRANSACTION_CONCURRENCY.md) và [kiểm thử dữ liệu](17_DATABASE_TEST_CASES.md). Mã ở cột cuối là lớp chính cần chứng minh, không hàm ý các lớp khác được bỏ qua.

| Mã | Phân loại | Số FR |
|---|---|---:|
| D | Covered by database · khóa, FK, CHECK hoặc truy vấn là trọng tâm | 11 |
| B | Covered by backend · cần policy, transaction hay adapter | 46 |
| F | Covered by frontend · UI, phần cứng hoặc trạng thái cục bộ | 12 |
| A | Covered by automation · n8n điều phối với NestJS | 5 |
| X | Deferred · đã xác định nằm ngoài 1.0 | 29 |
| M | Missing design · thiếu hẳn phương án cho FR | 0 |

**Covered** chỉ nói có phương án thiết kế, không phải đã triển khai hay đạt kiểm thử. Dấu — nghĩa là không có BR riêng, không cần bảng, không có transaction đặc biệt hoặc test để sau tùy cột. Ví dụ sửa display name dùng ghi một hàng có kiểm chủ, không phải nghiệp vụ khóa nhiều bảng. Với FR Deferred, bảng nếu có chỉ là điểm tái sử dụng. Constraint có thể là quy tắc service, không nhất thiết là constraint trong catalog.

## M0 · Project Foundation

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-BASE-001 | — | M0 | — | Kiểm cấu hình | — | TC-01 | B |
| FR-BASE-002 | — | M0 | — | Lint và lockfile | — | TC-01 | B |
| FR-BASE-003 | — | M0 | `audit_logs` | requestId, log an toàn | — | DBT-33 | B |
| FR-BASE-004 | — | M0 | — | Hợp đồng API | — | TC-01 | B |
| FR-BASE-005 | — | M0 | — | Theme và route | — | TC-02 | F |

## M1 · Authentication

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-AUTH-001 | BR-AUTH-001 | M1 | `users`, `verification_codes` | uq_users_email | TX-01 | DBT-01 | D |
| FR-AUTH-002 | BR-AUTH-002 | M1 | `verification_codes`, `outbox_events` | pu_codes_open và WF-01 | TX-14, TX-10 | DBT-24, DBT-31 | A |
| FR-AUTH-003 | BR-AUTH-003 | M1 | `sessions`, `devices` | Kiểm email đã xác minh | TX-15 | DBT-13 | B |
| FR-AUTH-004 | BR-AUTH-003, BR-AUTH-004 | M1 | `sessions`, `devices` | Thu hồi phiên hiện tại | TX-15 | DBT-25 | B |
| FR-AUTH-005 | BR-AUTH-002 | M1 | `verification_codes`, `outbox_events` | WF-02, purpose reset | TX-14, TX-10 | DBT-24 | A |
| FR-AUTH-006 | BR-AUTH-002, BR-AUTH-004 | M1 | `users`, `sessions`, `verification_codes` | Tiêu thụ và đóng mọi phiên | TX-14 | DBT-25 | B |
| FR-AUTH-007 | BR-AUTH-004 | M1 | `refresh_tokens`, `sessions` | pu_refresh_live và khóa họ | TX-09 | DBT-14, DBT-15 | D |
| FR-AUTH-008 | BR-AUTH-003 | M1 | `sessions`, `devices` | Lọc đúng chủ | — | DBT-25 | B |
| FR-AUTH-009 | BR-AUTH-003 | M1 | `sessions`, `devices` | Chọn đúng phiên hoặc mọi phiên khác | TX-15 | DBT-25 | B |
| FR-AUTH-010 | BR-AUTH-005 | M1 | `users`, `sessions`, `media_assets` | ck_users_identity và policy xóa | TX-17 | DBT-29, DBT-34 | B |

## M2 · User Profile

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-PROFILE-001 | BR-PROFILE-001 | M2 | `user_profiles` | uq_profiles_name | — | DBT-02 | D |
| FR-PROFILE-002 | BR-PROFILE-002 | M2 | `user_profiles` | ck_user_profiles_display | — | TC-07 | B |
| FR-PROFILE-003 | BR-PROFILE-002, BR-MEDIA-001 | M2 | `user_profiles`, `media_assets` | uq_profiles_avatar và kiểm chủ | TX-16 | TC-07, DBT-30 | B |
| FR-PROFILE-004 | BR-PROFILE-002 | M2 | `user_profiles` | Giới hạn bio và quyền | — | TC-07 | B |
| FR-PROFILE-005 | BR-PROFILE-002 | M2 | `user_settings` | Lọc tìm kiếm, cho phép mời | — | TC-07 | B |
| FR-PROFILE-006 | BR-AUTH-003 | M2 | `devices`, `sessions` | Kiểm chủ thiết bị | TX-15 | DBT-25 | B |
| FR-PROFILE-007 | BR-AUTO-002 | M2 | `devices`, `user_settings` | Loại thông báo và opt-in | TX-11 | DBT-26 | B |
| FR-PROFILE-008 | — | M2 | `user_settings` | Local ở C, theme ở A | — | TC-02 | F |

## M3 · Friend Management

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-FRIEND-001 | BR-PROFILE-001, BR-PROFILE-002 | M3 | `user_profiles`, `user_settings`, `user_blocks` | So tên chính xác và policy | — | TC-07 | B |
| FR-FRIEND-002 | BR-FRIEND-001, BR-FRIEND-002 | M3 | `friend_requests` | pu_requests_pair | TX-12 | DBT-05 | D |
| FR-FRIEND-003 | BR-FRIEND-003 | M3 | `friendships`, `friend_requests` | Khóa cặp, kiểm receiver | TX-02 | DBT-06 | B |
| FR-FRIEND-004 | BR-FRIEND-003 | M3 | `friend_requests` | Chỉ receiver | TX-13 | TC-09 | B |
| FR-FRIEND-005 | BR-FRIEND-003 | M3 | `friend_requests` | Chỉ sender | TX-13 | DBT-06 | B |
| FR-FRIEND-006 | BR-FRIEND-004 | M3 | `friendships`, `moment_recipients` | Đóng giai đoạn cũ | TX-03 | DBT-17 | B |
| FR-FRIEND-007 | BR-FRIEND-005 | M3 | `user_blocks`, `friendships` | user_blocks_pkey | TX-04 | DBT-07 | B |
| FR-FRIEND-008 | BR-FRIEND-006 | M3 | `user_blocks` | Xóa đúng chiều | TX-13 | DBT-07 | B |
| FR-FRIEND-009 | BR-FRIEND-004 | M3 | `friendships`, `friend_requests` | Chỉ giai đoạn mở và lời mời chờ | — | TC-08 | D |
| FR-FRIEND-010 | BR-FRIEND-006 | M3 | — | QR bản 1.5 | — | — | X |
| FR-FRIEND-011 | BR-FRIEND-006 | M3 | — | Link bản 1.5 | — | — | X |

## M4 · Camera & Media

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-MEDIA-001 | — | M4 | — | Quyền camera | — | TC-11 | F |
| FR-MEDIA-002 | — | M4 | — | Lens khả dụng | — | TC-11 | F |
| FR-MEDIA-003 | — | M4 | — | Khả năng flash | — | TC-11 | F |
| FR-MEDIA-004 | — | M4 | — | Picker hệ thống | — | TC-11 | F |
| FR-MEDIA-005 | BR-MEDIA-003 | M4 | — | Nháp RAM | — | TC-13 | F |
| FR-MEDIA-006 | BR-MEDIA-002 | M4 | `media_variants` | Crop và xác nhận backend | TX-16 | TC-11, DBT-30 | F |
| FR-MEDIA-007 | BR-MEDIA-002 | M4 | `media_variants` | ck_media_variants_size | TX-16 | DBT-30 | B |
| FR-MEDIA-008 | BR-MEDIA-002 | M4 | `media_assets` | Chuẩn hóa và bỏ EXIF | TX-16 | DBT-30 | B |
| FR-MEDIA-009 | BR-MEDIA-002 | M4 | `media_assets` | ck_media_assets_size và decoder | TX-16 | DBT-30 | B |
| FR-MEDIA-010 | BR-MEDIA-001, BR-MEDIA-002 | M4 | `media_variants` | media_variants_pkey, kiểm đủ hai loại | TX-16 | DBT-30 | D |
| FR-MEDIA-011 | BR-MEDIA-003 | M4 | `media_assets` | Thu hồi lease | TX-16 | DBT-19, DBT-23 | B |
| FR-MEDIA-012 | BR-MEDIA-003 | M4 | `media_assets`, `idempotency_keys` | Khóa upload U | TX-16 | DBT-11 | B |

## M5 · Moment

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-MOMENT-001 | BR-MOMENT-001, BR-AUTO-001 | M5 | `moments`, `media_assets` | uq_moments_asset | TX-05 | DBT-12 | D |
| FR-MOMENT-002 | BR-MOMENT-001 | M5 | `moments` | Giới hạn grapheme | TX-05 | TC-15 | B |
| FR-MOMENT-003 | BR-MOMENT-001 | M5 | `moments` | ck_moments_colors và palette | TX-05 | TC-15 | F |
| FR-MOMENT-004 | BR-MOMENT-002 | M5 | `moment_recipients`, `friendships` | Chốt tất cả theo giai đoạn | TX-05 | DBT-23 | B |
| FR-MOMENT-005 | BR-MOMENT-002, BR-MOMENT-003 | M5 | `moment_recipients` | Một recipient hợp lệ | TX-05 | DBT-08 | B |
| FR-MOMENT-006 | BR-MOMENT-002 | M5 | `moment_recipients` | Toàn bộ hoặc rollback | TX-05 | DBT-23 | B |
| FR-MOMENT-007 | BR-MOMENT-003, BR-MOMENT-006 | M5 | `moments`, `moment_recipients` | Kiểm quyền mỗi trang | — | DBT-32 | B |
| FR-MOMENT-008 | BR-MOMENT-003 | M5 | `moments`, `media_assets` | Quyền chi tiết và giờ server | — | DBT-08 | B |
| FR-MOMENT-009 | BR-MOMENT-004, BR-MOMENT-005 | M5 | `moments`, `media_assets` | Chỉ chủ thực hiện | TX-06 | DBT-16 | B |
| FR-MOMENT-010 | BR-MOMENT-004, BR-LIVE-001 | M5 | `moment_views` | Chỉ tác giả xem danh sách | — | DBT-10 | B |
| FR-MOMENT-011 | BR-MOMENT-006 | M5 | `media_assets`, `moments` | Lọc owner_id | — | DBT-32 | B |
| FR-MOMENT-012 | BR-MOMENT-006 | M5 | `moments` | Khoảng UTC nửa mở | — | DBT-32 | B |
| FR-MOMENT-013 | BR-MOMENT-006 | M5 | `moments` | Lịch tháng 1.5 | — | — | X |

## M6 · Realtime & Reaction

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-LIVE-001 | BR-AUTH-003 | M6 | `sessions` | Auth và ngắt socket | — | DBT-13 | B |
| FR-LIVE-002 | BR-LIVE-003 | M6 | `sync_events`, `outbox_events` | Tín hiệu và đồng bộ REST | TX-05, TX-10 | DBT-22, DBT-31 | B |
| FR-LIVE-003 | BR-LIVE-002 | M6 | `moment_reactions` | moment_reactions_pkey | TX-07 | DBT-09 | D |
| FR-LIVE-004 | BR-LIVE-002 | M6 | `moment_reactions` | Tăng version nếu thật sự gỡ | TX-07 | DBT-09 | B |
| FR-LIVE-005 | BR-LIVE-001 | M6 | `moment_views` | moment_views_pkey | TX-08 | DBT-10 | D |
| FR-LIVE-006 | BR-LIVE-003 | M6 | `sync_events`, `users` | Kiểm floor, head | — | DBT-21, DBT-22 | B |
| FR-LIVE-007 | BR-LIVE-003 | M6 | `sync_events` | uq_sync_event và client dedup | — | DBT-22 | D |

## M7 · Chat

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-CHAT-001 | BR-CHAT-001 | M7 | — | Chat 1.5 | — | — | X |
| FR-CHAT-002 | BR-CHAT-001 | M7 | — | Chat 1.5 | — | — | X |
| FR-CHAT-003 | BR-CHAT-001 | M7 | — | Chat 1.5 | — | — | X |
| FR-CHAT-004 | BR-CHAT-001 | M7 | — | Chat 1.5 | — | — | X |
| FR-CHAT-005 | BR-CHAT-001 | M7 | — | Chat 1.5 | — | — | X |

## M8 · Notifications

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-NOTIFY-001 | BR-AUTO-001, BR-AUTO-002 | M8 | `notifications`, `notification_deliveries`, `outbox_events` | WF-03 | TX-05, TX-10, TX-18 | DBT-18, DBT-31 | A |
| FR-NOTIFY-002 | BR-AUTO-002 | M8 | `notifications`, `friend_requests` | WF-04 chỉ pending | TX-12, TX-10, TX-18 | TC-22 | A |
| FR-NOTIFY-003 | BR-AUTO-002 | M8 | `notifications`, `moment_reactions` | WF-05 kiểm version | TX-07, TX-10, TX-18 | TC-16 | A |
| FR-NOTIFY-004 | BR-CHAT-001, BR-AUTO-002 | M8 | — | Thông báo chat 1.5 | — | — | X |
| FR-NOTIFY-005 | BR-AUTO-002 | M8 | `devices` | uq_devices_token | TX-11 | DBT-26 | D |
| FR-NOTIFY-006 | BR-AUTO-002 | M8 | `devices`, `user_settings` | Kiểm opt-in từng máy | TX-11 | DBT-26 | B |
| FR-NOTIFY-007 | BR-MOMENT-003 | M8 | `notifications` | Kiểm lại đích | — | TC-21 | B |
| FR-NOTIFY-008 | BR-AUTO-002 | M8 | `notifications` | uq_notices_event, cần duyệt A+ | — | TC-19 | B |

## M9 · Home Screen Widget

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-WIDGET-001 | BR-WIDGET-001 | M9 | — | Opt-in, ô trống | — | TC-23 | F |
| FR-WIDGET-002 | BR-WIDGET-001, BR-MOMENT-003 | M9 | `media_variants`, `moment_recipients` | Xác thực lại quyền, xóa cache | — | TC-23, DBT-17 | B |
| FR-WIDGET-003 | BR-WIDGET-001 | M9 | — | Hệ điều hành cấp lịch | — | TC-24 | F |
| FR-WIDGET-004 | BR-WIDGET-001, BR-MOMENT-003 | M9 | `moments` | Link phải xác thực | — | TC-21 | F |
| FR-WIDGET-005 | BR-WIDGET-001 | M9 | — | Bố cục 1.5 | — | — | X |
| FR-WIDGET-006 | BR-WIDGET-001 | M9 | — | Ghim 1.5 | — | — | X |
| FR-WIDGET-007 | BR-WIDGET-001 | M9 | — | WidgetKit 1.5 | — | — | X |

## M10 · Streak & Memories

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-MEM-001 | BR-MEM-001 | M10 | — | Memories 1.5 | — | — | X |
| FR-MEM-002 | BR-MEM-001 | M10 | — | Memories 1.5 | — | — | X |
| FR-MEM-003 | BR-MEM-001 | M10 | — | Memories 1.5 | — | — | X |
| FR-MEM-004 | BR-MEM-001, BR-AUTO-002 | M10 | — | Memories 1.5 | — | — | X |
| FR-MEM-005 | BR-MEM-002 | M10 | — | Memories 1.5 | — | — | X |
| FR-MEM-006 | BR-MEM-002 | M10 | — | Memories 1.5 | — | — | X |
| FR-MEM-007 | BR-MEM-002 | M10 | — | Memories 1.5 | — | — | X |
| FR-MEM-008 | BR-MEM-002 | M10 | — | Memories 1.5 | — | — | X |

## M11 · Advanced Features

| Requirement ID | Business Rule ID | Module | Database Table | Constraint | Transaction | Test Case | Lớp |
|---|---|---|---|---|---|---|---|
| FR-ADV-001 | — | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-002 | BR-ADV-001 | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-003 | BR-ADV-001 | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-004 | — | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-005 | — | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-006 | BR-ADV-001 | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-007 | BR-MEM-002 | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-008 | — | M11 | — | Backlog 2.0 | — | — | X |
| FR-ADV-009 | — | M11 | — | Backlog 2.0 | — | — | X |

## NFR và chứng cứ cần thu

| Mã | Lớp | Phương án và kiểm chứng |
|---|---|---|
| NFR-01 | B | Kiểm quyền mọi biến thể, không lộ dữ liệu qua log. DBT-08, DBT-16, DBT-33 |
| NFR-02 | D | PK ghép, khóa request, cursor và replay. DBT-12, DBT-18, DBT-21, DBT-22 |
| NFR-03 | A | Dừng n8n 10 phút vẫn commit nghiệp vụ. DBT-31 |
| NFR-04 | B | Trang 20 mục với 10 người dùng, p95 dưới 500 ms và xử lý JPEG 3 MiB dưới 3 giây là mục tiêu, cần đo [theo 08](08_INDEX_STRATEGY.md) |
| NFR-05 | F | Bố cục, quyền camera, bàn phím và theme. TC-02, TC-11 |
| NFR-06 | B | Theo dõi tuổi hàng đợi, lỗi, audit và phục hồi. DBT-19, DBT-28, DBT-33, DBT-34 |
| NFR-07 | B | StoragePort dùng key thay đường dẫn. Cần thử cùng hợp đồng với adapter tương thích S3 sau này |
| NFR-08 | B | Giới hạn job, quota đĩa, đo RSS và swap. DBT-20, DBT-30 và thử tải riêng |

## Ca sử dụng và khoảng trống

- UC-01, UC-02 và UC-10 đi qua M1, TC-03 đến TC-06. UC-03 qua M2 và TC-07. UC-04, UC-05 qua M3 và TC-08 đến TC-10.
- UC-06 qua M4–5 và TC-11 đến TC-14. UC-07 qua M5–6 và TC-15, TC-16. UC-08 qua M6, M8 và TC-17 đến TC-22. UC-09 qua M9 và TC-23, TC-24. UC-11 và UC-12 thuộc lộ trình sau.
- Mọi BR đều được nối ít nhất một lần. BR-CHAT-001, BR-MEM-001, BR-MEM-002 và BR-ADV-001 là định hướng tương lai. BR-FRIEND-006 và BR-WIDGET-001 có phần MVP lẫn phần mở rộng.
- Khoảng trống còn lại là bằng chứng tích hợp, chưa có SLA provider, chưa xác định thời hạn giữ tên cũ, khả năng khôi phục crop khi mất client, nơi lưu danh sách xóa ngoài backup và thủ tục kiểm soát migration tùy chỉnh. FR-NOTIFY-008 là đề xuất có điều kiện. Xem [quyết định](18_DATABASE_DECISIONS.md). Không có kết quả benchmark, test DB hoặc cam kết về launcher trong tài liệu này.

[↑ Mục lục database](00_DATABASE_INDEX.md)
