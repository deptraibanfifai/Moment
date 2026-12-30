# 05 · Master Database ERD

Mô hình Proposed. Sơ đồ dùng đúng tên vật lý. Chỉ hiển thị PK, FK và unique đơn cột không điều kiện. Ký hiệu UK trên cột nullable không cấm nhiều NULL. Nét liền khi FK tham gia khóa chính của bảng con, nét đứt cho quan hệ không định danh. Vòng tròn là tùy chọn, chân quạ là nhiều. Đọc [28 quan hệ](04_RELATIONSHIP_DESIGN.md) theo nhãn cạnh. Ba bảng vận hành không có FK xuất hiện độc lập.

```mermaid
erDiagram
    users {
        uuid id PK
        varchar email_norm UK
    }
    user_profiles {
        uuid user_id PK, FK
        varchar username UK
        uuid avatar_id FK, UK
    }
    user_settings {
        uuid user_id PK, FK
    }
    devices {
        uuid id PK
        uuid user_id FK
        bytea token_digest UK
    }
    sessions {
        uuid id PK
        uuid device_id FK
    }
    refresh_tokens {
        uuid id PK
        uuid session_id FK
        bytea token_hash UK
    }
    verification_codes {
        uuid id PK
        uuid user_id FK
    }
    friend_requests {
        uuid id PK
        uuid sender_id FK
        uuid receiver_id FK
    }
    friendships {
        uuid id PK
        uuid low_id FK
        uuid high_id FK
    }
    user_blocks {
        uuid blocker_id PK, FK
        uuid blocked_id PK, FK
    }
    media_assets {
        uuid id PK
        uuid owner_id FK
        varchar source_key UK
    }
    media_variants {
        uuid asset_id PK, FK
        variant_kind kind PK
        varchar storage_key UK
    }
    moments {
        uuid id PK
        uuid asset_id FK, UK
    }
    moment_recipients {
        uuid moment_id PK, FK
        uuid user_id PK, FK
        uuid friendship_id FK
    }
    moment_views {
        uuid moment_id PK, FK
        uuid user_id PK, FK
    }
    moment_reactions {
        uuid moment_id PK, FK
        uuid user_id PK, FK
    }
    notifications {
        uuid id PK
        uuid user_id FK
        uuid actor_id FK
        uuid moment_id FK
        uuid request_id FK
    }
    notification_deliveries {
        uuid id PK
        uuid notification_id FK
        uuid session_id FK
    }
    outbox_events {
        uuid id PK
    }
    idempotency_keys {
        uuid scope_id PK
        varchar operation PK
        uuid key_id PK
    }
    sync_events {
        uuid user_id PK, FK
        bigint seq PK
    }
    audit_logs {
        uuid id PK
    }
    users ||--o| user_profiles : profile
    media_assets |o..o| user_profiles : avatar
    users ||--o| user_settings : preferences
    users ||..o{ devices : owns
    devices ||..o{ sessions : signs
    sessions ||..o{ refresh_tokens : rotates
    users ||..o{ verification_codes : challenges
    users ||..o{ friend_requests : sends
    users ||..o{ friend_requests : receives
    users ||..o{ friendships : first
    users ||..o{ friendships : second
    users ||--o{ user_blocks : blocks
    users ||--o{ user_blocks : blocked
    users ||..o{ media_assets : uploads
    media_assets ||--o{ media_variants : renders
    media_assets ||..o| moments : publishes
    moments ||--o{ moment_recipients : addressed
    users ||--o{ moment_recipients : recipient
    friendships ||..o{ moment_recipients : grants
    moment_recipients ||--o| moment_views : viewed
    moment_recipients ||--o| moment_reactions : reacted
    users ||..o{ notifications : inbox
    users ||..o{ notifications : actor
    moments |o..o{ notifications : subject
    friend_requests |o..o{ notifications : invite
    notifications ||..o{ notification_deliveries : attempts
    sessions ||..o{ notification_deliveries : targets
    users ||--o{ sync_events : changes
```

[Sơ đồ từng module](06_MODULE_ERD.md) giữ đầy đủ cột. Các ràng buộc giữa thời điểm, hai phía cặp và trạng thái được diễn giải ở [07](07_CONSTRAINTS.md). Trạng thái kiểm tra nằm trong [00](00_DATABASE_INDEX.md).

[↑ Mục lục database](00_DATABASE_INDEX.md)
