# 07 · Tài liệu Prisma Schema và ERD Thực tế

**Phase 06.2 · 31/12/2026.** Schema thực tế nằm tại [backend/prisma/schema.prisma](../../backend/prisma/schema.prisma), gồm **22 model** (tương ứng **22 bảng** nghiệp vụ), **13 enum**, **191 cột**, **22 PK**, **28 FK**, **14 UNIQUE**, **5 partial unique**, **49 CHECK** và **66 index**.

> Toàn bộ tên cột, kiểu dữ liệu PostgreSQL (`UUID`, `TIMESTAMPTZ(3)`, `BYTEA`, `JSONB`, `BIGINT`), `ON UPDATE RESTRICT` và `ON DELETE` tuân thủ đúng [Từ điển dữ liệu Phase 03](../database/03_DATA_DICTIONARY.md) và [Quan hệ tham chiếu](../database/04_RELATIONSHIP_DESIGN.md). Không lưu plaintext password, refresh token, OTP hoặc byte ảnh trong PostgreSQL.

## 1. Sơ đồ ERD theo nhóm nghiệp vụ

### Nhóm A · Identity, Auth & Devices

```mermaid
erDiagram
    users ||--o| user_profiles : "profile"
    users ||--o| user_settings : "preferences"
    users ||--o{ devices : "owns"
    users ||--o{ verification_codes : "challenges"
    devices ||--o{ sessions : "signs"
    sessions ||--o{ refresh_tokens : "rotates"

    users {
        uuid id PK
        varchar email_norm UK
        text password_hash
        account_state state
        timestamptz verified_at
        timestamptz deleted_at
        bigint sync_head
        bigint sync_floor
    }
    user_profiles {
        uuid user_id PK, FK
        varchar username UK
        varchar display_name
        uuid avatar_id FK, UK
    }
    devices {
        uuid id PK
        uuid user_id FK
        uuid installation_id
        client_platform platform
        boolean push_enabled
        bytea token_cipher
        bytea token_digest UK
        int token_version
    }
    sessions {
        uuid id PK
        uuid device_id FK
        timestamptz expires_at
        timestamptz revoked_at
    }
    refresh_tokens {
        uuid id PK
        uuid session_id FK
        int generation
        bytea token_hash UK
        timestamptz used_at
    }
```

### Nhóm B · Friendship & Blocking

```mermaid
erDiagram
    users ||--o{ friend_requests : "sends/receives"
    users ||--o{ friendships : "low_id/high_id"
    users ||--o{ user_blocks : "blocks/blocked"

    friend_requests {
        uuid id PK
        uuid sender_id FK
        uuid receiver_id FK
        request_state state
        timestamptz resolved_at
    }
    friendships {
        uuid id PK
        uuid low_id FK
        uuid high_id FK
        timestamptz started_at
        timestamptz ended_at
        varchar end_reason
    }
    user_blocks {
        uuid blocker_id PK, FK
        uuid blocked_id PK, FK
    }
```

### Nhóm C, D, E · Media, Moments & Interactions

```mermaid
erDiagram
    users ||--o{ media_assets : "uploads"
    media_assets ||--o{ media_variants : "renders"
    media_assets ||--o| moments : "publishes"
    moments ||--o{ moment_recipients : "addressed"
    friendships ||--o{ moment_recipients : "grants"
    users ||--o{ moment_recipients : "recipient"
    moment_recipients ||--o| moment_views : "viewed"
    moment_recipients ||--o| moment_reactions : "reacted"

    media_assets {
        uuid id PK
        uuid owner_id FK
        media_kind kind
        media_state state
        varchar source_key UK
    }
    media_variants {
        uuid asset_id PK, FK
        variant_kind kind PK
        varchar storage_key UK
        int width
        int height
    }
    moments {
        uuid id PK
        uuid asset_id FK, UK
        text caption
        timestamptz published_at
        timestamptz deleted_at
        bigint version
    }
    moment_recipients {
        uuid moment_id PK, FK
        uuid user_id PK, FK
        uuid friendship_id FK
    }
    moment_views {
        uuid moment_id PK, FK
        uuid user_id PK, FK
        timestamptz first_viewed_at
        timestamptz last_viewed_at
    }
    moment_reactions {
        uuid moment_id PK, FK
        uuid user_id PK, FK
        varchar emoji
        bigint version
    }
```

### Nhóm F, G, H · Notifications, Outbox, Sync & Audit

```mermaid
erDiagram
    notifications ||--o{ notification_deliveries : "attempts"
    sessions ||--o{ notification_deliveries : "targets"
    users ||--o{ sync_events : "changes"

    notifications {
        uuid id PK
        uuid user_id FK
        uuid actor_id FK
        notice_kind kind
        uuid moment_id FK
        uuid request_id FK
        uuid source_event_id
    }
    notification_deliveries {
        uuid id PK
        uuid notification_id FK
        uuid session_id FK
        delivery_state state
        int token_version
    }
    outbox_events {
        uuid id PK
        uuid event_id
        job_stage stage
        job_state status
        jsonb payload
        timestamptz lease_until
    }
    idempotency_keys {
        uuid scope_id PK
        varchar operation PK
        uuid key_id PK
        operation_state state
    }
    sync_events {
        uuid user_id PK, FK
        bigint seq PK
        uuid event_id
        change_action action
    }
    audit_logs {
        uuid id PK
        uuid request_id
        varchar action
        varchar outcome
    }
```

## 2. Tóm tắt bảng và mục đích sử dụng

| # | Bảng | Mục đích chính |
|---|---|---|
| 1 | `users` | Tài khoản đăng nhập, trạng thái xác minh/xóa và mốc đồng bộ `sync_head`/`sync_floor` |
| 2 | `user_profiles` | `username` duy nhất, `display_name`, `bio`, `avatar_id` |
| 3 | `user_settings` | Tùy chọn tìm kiếm, nhận lời mời, bật/tắt loại push và theme |
| 4 | `devices` | Thiết bị/trình duyệt (`web`, `android`, `ios`) và thông tin push token mã hóa |
| 5 | `sessions` | Phiên đăng nhập (token family), tối đa 1 phiên mở mỗi thiết bị |
| 6 | `refresh_tokens` | Chuỗi token xoay vòng theo `generation`, lưu `token_hash` |
| 7 | `verification_codes` | Thử thách OTP xác minh email / đặt lại mật khẩu, giới hạn 5 lần thử |
| 8 | `friend_requests` | Lời mời kết bạn có hướng, chặn trùng pending hai chiều qua `pu_requests_pair` |
| 9 | `friendships` | Giai đoạn kết bạn theo cặp chuẩn (`low_id < high_id`), đóng vĩnh viễn khi hủy/chặn |
| 10 | `user_blocks` | Chặn có hướng giữa hai tài khoản |
| 11 | `media_assets` | Metadata ảnh nguồn và vòng đời xử lý/dọn file private |
| 12 | `media_variants` | Biến thể `display` (<=1600px) và `thumbnail` (<=320px) |
| 13 | `moments` | Bài ảnh đã đăng gắn `asset_id` duy nhất |
| 14 | `moment_recipients` | Snapshot người nhận và `friendship_id` tại thời điểm đăng |
| 15 | `moment_views` | Ghi nhận lần mở chi tiết đầu tiên và gần nhất |
| 16 | `moment_reactions` | Một trạng thái emoji hiện hành cho mỗi lượt nhận |
| 17 | `notifications` | Hộp thư thông báo trong app, chống trùng theo `(user_id, source_event_id)` |
| 18 | `notification_deliveries` | Trạng thái giao push theo từng phiên đích |
| 19 | `outbox_events` | Transactional Outbox có lease, retry và dead-letter cho webhook/socket/cleanup |
| 20 | `idempotency_keys` | Chống xử lý lặp request API và callback n8n |
| 21 | `sync_events` | Nhật ký thay đổi theo thứ tự `seq` riêng cho từng tài khoản |
| 22 | `audit_logs` | Nhật ký sự kiện bảo mật/vận hành không chứa PII (append-only cho runtime) |
