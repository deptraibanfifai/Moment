# 06 · Quyết định Web-First và Rà soát Thiết kế Database

**Phase 06.1.3 & 06.2 · 31/12/2026.** Tài liệu này ghi nhận quyết định kiến trúc Flutter Web-First và kết quả rà soát thiết kế database trước khi triển khai Prisma schema và migration.

## 1. Chiến lược Flutter Web-First (Phase 06.1.3)

Chủ dự án chốt giữ nguyên stack **Flutter + Dart + Riverpod + GoRouter + Dio + NestJS + PostgreSQL + Prisma + Socket.IO + n8n + Docker + Caddy**, đồng thời ưu tiên phát triển Web trước:

| Phiên bản | Phạm vi nền tảng & tính năng | Ghi chú triển khai |
|---|---|---|
| **Version 1.0** | Desktop Web, Mobile Web, Tablet Web, Responsive Design, PWA (khi trình duyệt hỗ trợ), Camera trình duyệt, Gallery upload, Realtime (Socket.IO), Web Notification (khi hỗ trợ) | Đích chính của MVP 1.0 |
| **Version 1.5** | Android Application, Android Home Screen Widget (M9), Android Native Integration, M7 Chat, M10 Streak & Memories | Mã Android trong `frontend/android/` được giữ nguyên, chưa build APK ở Phase 06 |
| **Version 2.0** | iOS Application, iOS Widget (WidgetKit), Native features nâng cao, backlog M11 | Mã iOS trong `frontend/ios/` được giữ nguyên |

**Ảnh hưởng lên Database Schema:**
- `client_platform` enum hỗ trợ đầy đủ `web`, `android`, `ios`.
- Bảng `devices` lưu `installation_id`, `push_enabled`, `token_cipher`, `token_digest`, `token_version` dùng chung cho Web Push subscription (1.0) và FCM/APNs token (1.5/2.0). Không có cột hoặc bảng nào phụ thuộc riêng Android.

## 2. Rà soát thiết kế Phase 03 và các điểm DB-A đến DB-D

| Mã | Trạng thái | Phương án áp dụng trong Phase 06 | Lý do |
|---|---|---|---|
| **DB-A** | Proposed (chưa duyệt cuối) | Bảng `users` giữ `email_norm` NULL khi `state = 'deleted'` (đúng `ck_users_identity`). Chưa tạo bảng giữ chỗ username/email riêng | Có thể bổ sung bảng `reserved_handles` hoặc logic tombstone ở Phase 07/08 mà không phá vỡ 22 bảng hiện tại |
| **DB-B** | Proposed (chưa duyệt cuối) | Bảng `sync_events` và `idempotency_keys` hỗ trợ TTL linh hoạt do service quyết định (7 ngày hoặc 30 ngày) | Cấu trúc bảng không khóa cứng TTL trong DDL |
| **DB-C** | Adopted cho MVP | Phân quyền nghiệp vụ đặt tại NestJS; PostgreSQL dùng role tối thiểu `moment_app` (không RLS ở MVP) | Phù hợp Modular Monolith, giảm độ phức tạp vận hành khi chỉ có một backend writer |
| **DB-D** | Pending Approval | Giữ `audit_logs` append-only cho `moment_app` (`SELECT, INSERT`). Nhật ký xóa ngoài DB phục vụ restore sẽ chốt ở pha vận hành | Bảo vệ tính toàn vẹn audit trong DB |

## 3. Phân loại trách nhiệm bảo đảm quy tắc nghiệp vụ

1. **Database tự bảo đảm (PK, FK, UNIQUE, Partial Index, CHECK):**
   - Không tự kết bạn (`ck_friend_requests_self`), không tự chặn (`ck_user_blocks_self`), thứ tự cặp chuẩn (`ck_friendships_order`).
   - Tối đa 1 pending friend request mỗi cặp theo cả hai chiều (`pu_requests_pair`).
   - Tối đa 1 friendship đang mở mỗi cặp (`pu_friendships_active`), cho phép nhiều giai đoạn đã đóng.
   - Không trùng recipient (`moment_recipients_pkey`), tối đa 1 reaction hiện hành (`moment_reactions_pkey`), tối đa 1 view (`moment_views_pkey`).
   - Tối đa 1 session mở mỗi device (`pu_sessions_open`), tối đa 1 refresh token chưa dùng mỗi session (`pu_refresh_live`), tối đa 1 OTP mở mỗi `(user_id, purpose)` (`pu_codes_open`).
   - Kích thước ảnh (<= 10 MiB, <= 20 MP), variant (display <= 1600px, thumbnail <= 320px), payload outbox (JSON object <= 4096 bytes), chống lặp outbox (`uq_outbox_step`) và idempotency (`idempotency_keys_pkey`).
2. **Transaction & Khóa (triển khai ở Phase 07+):**
   - Khóa `users` theo thứ tự UUID trước khi tạo/chấp nhận lời mời kết bạn hoặc hủy kết bạn/block.
   - Xác thực `friendship_id` thuộc đúng cặp `(owner_id, recipient_id)` và đang active khi đăng Moment.
   - Refresh token rotation (phát hiện reuse và thu hồi toàn bộ family).
   - Cấp `sync_events.seq` tuần tự dưới khóa hàng `users`.
3. **Application Service (triển khai ở Phase 07+):**
   - Chuẩn hóa email/username, kiểm tra độ dài caption theo grapheme, mã hóa `token_cipher`, băm Argon2id/SHA-256, kiểm tra quyền đọc ảnh tại thời điểm request (không tin client), dọn file vật lý sau xóa.
