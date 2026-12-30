# 06 · ERD chi tiết theo module

Năm góc nhìn trên [cùng một mô hình](05_MASTER_ERD.md). Một bảng lặp lại trong hai sơ đồ vẫn là cùng một bảng. Tên kiểu lược bỏ độ dài và độ chính xác để dễ đọc. Tra [từ điển](03_DATA_DICTIONARY.md) để biết nullable, default và kiểu Prisma. Mỗi hình chỉ vẽ FK khi có cả hai đầu trong phạm vi.

## Authentication ERD

Hồ sơ và thiết lập có thể vắng. Mỗi token chỉ thuộc một họ, chủ phiên suy qua thiết bị. media_assets xuất hiện vì avatar.

```mermaid
erDiagram
    users {
        uuid id PK
        varchar email_norm UK
        text password_hash
        account_state state
        timestamptz verified_at
        timestamptz deleted_at
        bigint sync_head
        bigint sync_floor
        timestamptz created_at
        timestamptz updated_at
    }
    user_profiles {
        uuid user_id PK, FK
        varchar username UK
        varchar display_name
        varchar bio
        uuid avatar_id FK, UK
        timestamptz created_at
        timestamptz updated_at
    }
    user_settings {
        uuid user_id PK, FK
        boolean searchable
        boolean allow_requests
        boolean push_moments
        boolean push_friends
        boolean push_reactions
        varchar theme
        timestamptz created_at
        timestamptz updated_at
    }
    devices {
        uuid id PK
        uuid user_id FK
        uuid installation_id
        client_platform platform
        varchar label
        boolean push_enabled
        bytea token_cipher
        bytea token_digest UK
        integer token_version
        timestamptz last_seen_at
        timestamptz created_at
        timestamptz updated_at
    }
    sessions {
        uuid id PK
        uuid device_id FK
        timestamptz expires_at
        timestamptz revoked_at
        varchar revoke_reason
        timestamptz last_used_at
        timestamptz created_at
    }
    refresh_tokens {
        uuid id PK
        uuid session_id FK
        integer generation
        bytea token_hash UK
        timestamptz used_at
        timestamptz expires_at
        timestamptz created_at
    }
    verification_codes {
        uuid id PK
        uuid user_id FK
        challenge_purpose purpose
        bytea verifier
        timestamptz issued_at
        timestamptz expires_at
        smallint attempts
        timestamptz closed_at
        timestamptz consumed_at
        timestamptz created_at
    }
    media_assets {
        uuid id PK
        uuid owner_id FK
        media_kind kind
        media_state state
        varchar source_key UK
        varchar source_mime
        bigint source_bytes
        integer source_width
        integer source_height
        bytea source_checksum
        uuid lease_id
        timestamptz lease_until
        timestamptz cleanup_at
        integer cleanup_attempts
        varchar error_code
        timestamptz deleted_at
        timestamptz purged_at
        timestamptz created_at
        timestamptz updated_at
    }
    users ||--o| user_profiles : profile
    media_assets |o..o| user_profiles : avatar
    users ||--o| user_settings : preferences
    users ||..o{ devices : owns
    devices ||..o{ sessions : signs
    sessions ||..o{ refresh_tokens : rotates
    users ||..o{ verification_codes : challenges
    users ||..o{ media_assets : uploads
```

## Friendship ERD

Mỗi cặp có hai vai trò. Hai cạnh đến users biểu diễn hai cột của cùng bản ghi, không phải hai hàng bạn bè.

```mermaid
erDiagram
    users {
        uuid id PK
        varchar email_norm UK
        text password_hash
        account_state state
        timestamptz verified_at
        timestamptz deleted_at
        bigint sync_head
        bigint sync_floor
        timestamptz created_at
        timestamptz updated_at
    }
    friend_requests {
        uuid id PK
        uuid sender_id FK
        uuid receiver_id FK
        request_state state
        timestamptz resolved_at
        timestamptz created_at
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
        timestamptz created_at
    }
    users ||..o{ friend_requests : sends
    users ||..o{ friend_requests : receives
    users ||..o{ friendships : first
    users ||..o{ friendships : second
    users ||--o{ user_blocks : blocks
    users ||--o{ user_blocks : blocked
```

## Moment and Media ERD

Một bài có ít nhất một recipient khi commit. Sau khi dọn người nhận đã xóa, có thể chỉ còn tác giả. View và reaction tham chiếu đúng PK ghép của recipient.

```mermaid
erDiagram
    users {
        uuid id PK
        varchar email_norm UK
        text password_hash
        account_state state
        timestamptz verified_at
        timestamptz deleted_at
        bigint sync_head
        bigint sync_floor
        timestamptz created_at
        timestamptz updated_at
    }
    friendships {
        uuid id PK
        uuid low_id FK
        uuid high_id FK
        timestamptz started_at
        timestamptz ended_at
        varchar end_reason
    }
    media_assets {
        uuid id PK
        uuid owner_id FK
        media_kind kind
        media_state state
        varchar source_key UK
        varchar source_mime
        bigint source_bytes
        integer source_width
        integer source_height
        bytea source_checksum
        uuid lease_id
        timestamptz lease_until
        timestamptz cleanup_at
        integer cleanup_attempts
        varchar error_code
        timestamptz deleted_at
        timestamptz purged_at
        timestamptz created_at
        timestamptz updated_at
    }
    media_variants {
        uuid asset_id PK, FK
        variant_kind kind PK
        varchar storage_key UK
        varchar mime_type
        bigint byte_size
        integer width
        integer height
        bytea checksum
        timestamptz purged_at
        timestamptz created_at
    }
    moments {
        uuid id PK
        uuid asset_id FK, UK
        text caption
        varchar text_color
        varchar background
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
        timestamptz created_at
        timestamptz updated_at
    }
    users ||..o{ friendships : first
    users ||..o{ friendships : second
    users ||..o{ media_assets : uploads
    media_assets ||--o{ media_variants : renders
    media_assets ||..o| moments : publishes
    moments ||--o{ moment_recipients : addressed
    users ||--o{ moment_recipients : recipient
    friendships ||..o{ moment_recipients : grants
    moment_recipients ||--o| moment_views : viewed
    moment_recipients ||--o| moment_reactions : reacted
```

## Notification ERD

Mỗi thông báo có một trong hai nguồn. Các cạnh tùy chọn tới bài và lời mời còn chịu CHECK loại trừ. Đích push khóa vào phiên thay vì token hiện tại của người dùng.

```mermaid
erDiagram
    users {
        uuid id PK
        varchar email_norm UK
        text password_hash
        account_state state
        timestamptz verified_at
        timestamptz deleted_at
        bigint sync_head
        bigint sync_floor
        timestamptz created_at
        timestamptz updated_at
    }
    devices {
        uuid id PK
        uuid user_id FK
        uuid installation_id
        client_platform platform
        varchar label
        boolean push_enabled
        bytea token_cipher
        bytea token_digest UK
        integer token_version
        timestamptz last_seen_at
        timestamptz created_at
        timestamptz updated_at
    }
    sessions {
        uuid id PK
        uuid device_id FK
        timestamptz expires_at
        timestamptz revoked_at
        varchar revoke_reason
        timestamptz last_used_at
        timestamptz created_at
    }
    friend_requests {
        uuid id PK
        uuid sender_id FK
        uuid receiver_id FK
        request_state state
        timestamptz resolved_at
        timestamptz created_at
    }
    media_assets {
        uuid id PK
        uuid owner_id FK
        media_kind kind
        media_state state
        varchar source_key UK
        varchar source_mime
        bigint source_bytes
        integer source_width
        integer source_height
        bytea source_checksum
        uuid lease_id
        timestamptz lease_until
        timestamptz cleanup_at
        integer cleanup_attempts
        varchar error_code
        timestamptz deleted_at
        timestamptz purged_at
        timestamptz created_at
        timestamptz updated_at
    }
    moments {
        uuid id PK
        uuid asset_id FK, UK
        text caption
        varchar text_color
        varchar background
        timestamptz published_at
        timestamptz deleted_at
        bigint version
    }
    notifications {
        uuid id PK
        uuid user_id FK
        uuid actor_id FK
        notice_kind kind
        uuid moment_id FK
        uuid request_id FK
        uuid source_event_id
        timestamptz read_at
        timestamptz revoked_at
        timestamptz created_at
    }
    notification_deliveries {
        uuid id PK
        uuid notification_id FK
        uuid session_id FK
        integer token_version
        delivery_state state
        varchar provider_ref
        timestamptz accepted_at
        timestamptz delivered_at
        varchar error_code
        timestamptz created_at
        timestamptz updated_at
    }
    users ||..o{ devices : owns
    devices ||..o{ sessions : signs
    users ||..o{ friend_requests : sends
    users ||..o{ friend_requests : receives
    users ||..o{ media_assets : uploads
    media_assets ||..o| moments : publishes
    users ||..o{ notifications : inbox
    users ||..o{ notifications : actor
    moments |o..o{ notifications : subject
    friend_requests |o..o{ notifications : invite
    notifications ||..o{ notification_deliveries : attempts
    sessions ||..o{ notification_deliveries : targets
```

## Automation and Outbox ERD

Chỉ sync_events có FK tới chủ. Các bảng vận hành khác cố ý độc lập vòng đời. event_id và aggregate_id là tham chiếu logic, không vẽ như FK. Mối liên hệ theo khóa nghiệp vụ xem [cơ chế giao](12_OUTBOX_AND_AUTOMATION.md).

```mermaid
erDiagram
    users {
        uuid id PK
        varchar email_norm UK
        text password_hash
        account_state state
        timestamptz verified_at
        timestamptz deleted_at
        bigint sync_head
        bigint sync_floor
        timestamptz created_at
        timestamptz updated_at
    }
    outbox_events {
        uuid id PK
        uuid event_id
        varchar event_type
        varchar aggregate_type
        uuid aggregate_id
        bigint event_version
        job_stage stage
        jsonb payload
        job_state status
        integer retry_count
        timestamptz next_retry_at
        timestamptz locked_at
        timestamptz lease_until
        uuid lease_id
        timestamptz accepted_at
        timestamptz processed_at
        varchar error_code
        timestamptz created_at
        timestamptz updated_at
    }
    idempotency_keys {
        uuid scope_id PK
        varchar operation PK
        uuid key_id PK
        bytea request_hash
        operation_state state
        uuid result_id
        varchar result_code
        timestamptz expires_at
        timestamptz created_at
        timestamptz updated_at
    }
    sync_events {
        uuid user_id PK, FK
        bigint seq PK
        uuid event_id
        varchar entity_type
        uuid entity_id
        change_action action
        bigint version
        timestamptz created_at
    }
    audit_logs {
        uuid id PK
        uuid request_id
        varchar action
        varchar outcome
        uuid subject_ref
        timestamptz created_at
    }
    users ||--o{ sync_events : changes
```

[↑ Mục lục database](00_DATABASE_INDEX.md)
