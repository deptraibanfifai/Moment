# 03 · Từ điển dữ liệu MVP 1.0

22 bảng, 191 cột. Tất cả là thiết kế đề xuất. Mỗi tiêu đề là tên vật lý. Mã A, B, P, F1… trong ví dụ thay UUID giả, T1 < T2 là thời điểm UTC. Ví dụ là các lát cắt độc lập, không phải lệnh insert hoặc bộ dữ liệu đồng thời.

**Cách đọc** — Dấu — ở Default nghĩa là bên ghi phải cung cấp, NULL là chưa có dữ liệu. UUID v4 (app) được sinh trước khi ghi, không có DB default. now() là mặc định DB, tên enum và chuỗi tại cột mặc định là literal. PK/UQ nhóm phải xét cùng các cột. PU là unique có điều kiện. Tất cả FK dùng **ON UPDATE RESTRICT**. FK phức hợp là một quan hệ. Đọc [cardinality và foreign key](04_RELATIONSHIP_DESIGN.md), [biểu thức CHECK và enum](07_CONSTRAINTS.md), [tất cả index kể cả PK](08_INDEX_STRATEGY.md) và [retention](14_DATA_LIFECYCLE.md) theo tên. Các trường tham chiếu logic không đánh FK được giải thích tại tài liệu quan hệ.

## 01 · `users`

**Auth · MVP Core** — Danh tính đăng nhập và chốt khóa theo tài khoản. FR-AUTH-001, FR-AUTH-010, FR-LIVE-006.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `email_norm` | VARCHAR(254) | `String? @db.VarChar(254)` | Có | NULL | UQ | Địa chỉ đã chuẩn hóa, bỏ khi ẩn danh |
| `password_hash` | TEXT | `String? @db.Text` | Có | NULL | — | Chuỗi Argon2id đã gồm salt và tham số |
| `state` | account_state | `AccountState` | Không | pending | — | Vòng đời tài khoản |
| `verified_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Mốc xác minh email |
| `deleted_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Mốc cắt quyền đăng nhập |
| `sync_head` | BIGINT | `BigInt` | Không | 0 | — | Số thay đổi gần nhất đã cấp cho tài khoản |
| `sync_floor` | BIGINT | `BigInt` | Không | 0 | — | Số lớn nhất thuộc tiền tố log đã dọn |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `id`. **Unique ngoài PK** `uq_users_email`.
- **FK** không có FK đi. **FK đến từ** `user_profiles`, `user_settings`, `devices`, `verification_codes`, `friend_requests`, `friendships`, `user_blocks`, `media_assets`, `moment_recipients`, `notifications`, `sync_events`.
- **CHECK** `ck_users_identity`, `ck_users_email`, `ck_users_verified`, `ck_users_cursor`. **Index thường** `ix_users_pending`.
- **Vòng đời** — Chờ xác minh → hoạt động → khóa và ẩn danh → gỡ sau khi dọn phụ thuộc.
- **Ví dụ rút gọn** — `id=A, email_norm=an@example.invalid, state=active`.

## 02 · `user_profiles`

**Profiles · MVP Core** — Tên duy nhất và thông tin có thể hiển thị. FR-PROFILE-001, FR-PROFILE-003, FR-PROFILE-004.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `user_id` | UUID | `String @db.Uuid` | Không | — | PK, FK profile | Chủ hồ sơ |
| `username` | VARCHAR(24) | `String @db.VarChar(24)` | Không | — | UQ | Tên đã chuẩn hóa để tra cứu chính xác |
| `display_name` | VARCHAR(80) | `String @db.VarChar(80)` | Không | — | — | Tên hiển thị, không cần duy nhất |
| `bio` | VARCHAR(280) | `String? @db.VarChar(280)` | Có | NULL | — | Mô tả ngắn |
| `avatar_id` | UUID | `String? @db.Uuid` | Có | NULL | FK avatar, UQ | Media đã xử lý cho ảnh đại diện |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `user_id`. **Unique ngoài PK** `uq_profiles_name`, `uq_profiles_avatar`.
- **FK** `user_id → users(id)` · DELETE CASCADE • `avatar_id → media_assets(id)` · DELETE RESTRICT. **FK đến từ** không có.
- **CHECK** `ck_user_profiles_name`, `ck_user_profiles_display`. **Index thường** không thêm.
- **Vòng đời** — Tạo khi chọn tên, thay avatar đóng asset cũ, xóa khi ẩn danh.
- **Ví dụ rút gọn** — `user_id=A, username=an_01, display_name=An`.

## 03 · `user_settings`

**Profiles · MVP Extended** — Tùy chọn bền vững theo người dùng. FR-PROFILE-005, FR-PROFILE-007, FR-PROFILE-008.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `user_id` | UUID | `String @db.Uuid` | Không | — | PK, FK preferences | Chủ thiết lập |
| `searchable` | BOOLEAN | `Boolean` | Không | true | — | Có thể tìm theo username |
| `allow_requests` | BOOLEAN | `Boolean` | Không | true | — | Nhận lời mời mới |
| `push_moments` | BOOLEAN | `Boolean` | Không | false | — | Cho nhận push ảnh |
| `push_friends` | BOOLEAN | `Boolean` | Không | false | — | Cho nhận push kết bạn |
| `push_reactions` | BOOLEAN | `Boolean` | Không | false | — | Cho nhận push phản hồi |
| `theme` | VARCHAR(10) | `String @db.VarChar(10)` | Không | system | — | Giá trị giao diện dùng chung |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `user_id`. **Unique ngoài PK** không có.
- **FK** `user_id → users(id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_user_settings_theme`. **Index thường** không thêm.
- **Vòng đời** — Dùng mặc định khi chưa có hàng. Xóa cùng user.
- **Ví dụ rút gọn** — `user_id=B, searchable=true, theme=system`.

## 04 · `devices`

**Devices · MVP Core** — Liên kết một cài đặt với một tài khoản. FR-PROFILE-006, FR-NOTIFY-005, FR-NOTIFY-006.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `user_id` | UUID | `String @db.Uuid` | Không | — | FK owns, UQ nhóm | Chủ liên kết bất biến |
| `installation_id` | UUID | `String @db.Uuid` | Không | — | UQ nhóm | Mã ngẫu nhiên do app tạo, không phải hardware ID |
| `platform` | client_platform | `ClientPlatform` | Không | — | — | Nền tảng client |
| `label` | VARCHAR(80) | `String? @db.VarChar(80)` | Có | NULL | — | Tên thiết bị do người dùng đặt |
| `push_enabled` | BOOLEAN | `Boolean` | Không | false | — | Đã đồng ý nhận trên máy này |
| `token_cipher` | BYTEA | `Bytes? @db.ByteA` | Có | NULL | — | Bản mã token kèm thông tin phiên bản khóa |
| `token_digest` | BYTEA | `Bytes? @db.ByteA` | Có | NULL | UQ | Dấu tra cứu token để chống gán lặp |
| `token_version` | INTEGER | `Int` | Không | 0 | — | Tăng khi cấp, đổi hoặc gỡ token |
| `last_seen_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần hoạt động gần nhất, cập nhật có tiết chế |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `id`. **Unique ngoài PK** `uq_devices_install`, `uq_devices_token`.
- **FK** `user_id → users(id)` · DELETE RESTRICT. **FK đến từ** `sessions`.
- **CHECK** `ck_devices_token`, `ck_devices_version`. **Index thường** không thêm.
- **Vòng đời** — Đăng ký khi login. Gỡ token khi logout, đổi chủ hoặc invalid. Dọn sau các phiên.
- **Ví dụ rút gọn** — `id=D1, user_id=B, platform=android, push_enabled=false`.

## 05 · `sessions`

**Auth · MVP Core** — Phiên đăng nhập đồng thời là token family. FR-AUTH-003, FR-AUTH-008, FR-AUTH-009.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `device_id` | UUID | `String @db.Uuid` | Không | — | FK signs, PU | Liên kết thiết bị |
| `expires_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | — | — | Hạn tuyệt đối của họ |
| `revoked_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Thời điểm đóng sớm hoặc ghi nhận hết hạn |
| `revoke_reason` | VARCHAR(32) | `String? @db.VarChar(32)` | Có | NULL | — | Mã nguyên nhân, không chứa chi tiết cá nhân |
| `last_used_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Theo dõi phiên hoạt động |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `id`. **Unique ngoài PK** `pu_sessions_open`.
- **FK** `device_id → devices(id)` · DELETE RESTRICT. **FK đến từ** `refresh_tokens`, `notification_deliveries`.
- **CHECK** `ck_sessions_expiry`, `ck_sessions_revoke`. **Index thường** `ix_sessions_device`, `ix_sessions_due`.
- **Vòng đời** — Đóng khi hết hạn, đăng nhập thay thế hoặc revoke. Dọn sau token và delivery.
- **Ví dụ rút gọn** — `id=S1, device_id=D1, revoked_at=NULL`.

## 06 · `refresh_tokens`

**Auth · MVP Core** — Chuỗi các thế hệ token thuộc một phiên. FR-AUTH-007, BR-AUTH-004.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `session_id` | UUID | `String @db.Uuid` | Không | — | FK rotates, UQ nhóm, PU | Định danh họ |
| `generation` | INTEGER | `Int` | Không | 0 | UQ nhóm | Thứ tự cấp trong họ |
| `token_hash` | BYTEA | `Bytes @db.ByteA` | Không | — | UQ | Hash của token ngẫu nhiên entropy cao |
| `used_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Lúc rotate thành công |
| `expires_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | — | — | Hạn token không vượt hạn phiên theo service |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `id`. **Unique ngoài PK** `uq_refresh_hash`, `uq_refresh_gen`, `pu_refresh_live`.
- **FK** `session_id → sessions(id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_refresh_tokens_range`, `ck_refresh_tokens_used`. **Index thường** không thêm.
- **Vòng đời** — Tiêu thụ một lần. Giữ đến hết cửa sổ phát hiện reuse của phiên.
- **Ví dụ rút gọn** — `id=R1, session_id=S1, generation=0, used_at=NULL`.

## 07 · `verification_codes`

**Auth · MVP Core** — Thử thách OTP, tách mục đích và hạn giao khỏi hạn nhập. FR-AUTH-002, FR-AUTH-005, FR-AUTH-006.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `user_id` | UUID | `String @db.Uuid` | Không | — | FK challenges, PU nhóm | Người nhận được xác định tại server |
| `purpose` | challenge_purpose | `ChallengePurpose` | Không | — | PU nhóm | Xác minh hoặc đặt lại |
| `verifier` | BYTEA | `Bytes? @db.ByteA` | Có | NULL | — | Giá trị kiểm tra có khóa gắn challenge và purpose |
| `issued_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Thời điểm thực sự phát hành |
| `expires_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | TTL nhập tính từ phát hành |
| `attempts` | SMALLINT | `Int @db.SmallInt` | Không | 0 | — | Số lần nhập sai |
| `closed_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Đánh dấu không được dùng lại |
| `consumed_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Chỉ có khi dùng thành công |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `id`. **Unique ngoài PK** `pu_codes_open`.
- **FK** `user_id → users(id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_verification_codes_attempts`, `ck_verification_codes_issue`, `ck_verification_codes_secret`, `ck_verification_codes_consumed`. **Index thường** `ix_codes_history`.
- **Vòng đời** — Đóng khi hết hạn, gửi lại, sai quá giới hạn hoặc dùng xong. Xóa verifier ngay khi đóng.
- **Ví dụ rút gọn** — `id=V1, user_id=A, purpose=verify, attempts=0, issued_at=NULL`.

## 08 · `friend_requests`

**Friends · MVP Core** — Yêu cầu có hướng giữa hai tài khoản. FR-FRIEND-002, FR-FRIEND-003, BR-FRIEND-002.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `sender_id` | UUID | `String @db.Uuid` | Không | — | FK sends | Bên mời |
| `receiver_id` | UUID | `String @db.Uuid` | Không | — | FK receives | Bên quyết định |
| `state` | request_state | `RequestState` | Không | pending | — | Trạng thái hiện tại |
| `resolved_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Mốc accept, decline hoặc cancel |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `id`. **Unique ngoài PK** `pu_requests_pair`.
- **FK** `sender_id → users(id)` · DELETE RESTRICT • `receiver_id → users(id)` · DELETE RESTRICT. **FK đến từ** `notifications`.
- **CHECK** `ck_friend_requests_self`, `ck_friend_requests_resolution`. **Index thường** `ix_requests_to`, `ix_requests_from`.
- **Vòng đời** — Pending → kết thúc một lần, có thể dọn sau khi hết hạn thông báo.
- **Ví dụ rút gọn** — `id=I1, sender_id=A, receiver_id=B, state=accepted`.

## 09 · `friendships`

**Friends · MVP Core** — Một giai đoạn kết bạn của một cặp chuẩn. FR-FRIEND-006, BR-FRIEND-004, BR-MOMENT-003.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `low_id` | UUID | `String @db.Uuid` | Không | — | FK first, PU nhóm | Đầu nhỏ hơn theo UUID |
| `high_id` | UUID | `String @db.Uuid` | Không | — | FK second, PU nhóm | Đầu lớn hơn theo UUID |
| `started_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm chấp nhận |
| `ended_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Chốt quyền khi kết thúc |
| `end_reason` | VARCHAR(16) | `String? @db.VarChar(16)` | Có | NULL | — | Lý do unfriend, block hoặc deletion |

- **PK** `id`. **Unique ngoài PK** `pu_friendships_active`.
- **FK** `low_id → users(id)` · DELETE RESTRICT • `high_id → users(id)` · DELETE RESTRICT. **FK đến từ** `moment_recipients`.
- **CHECK** `ck_friendships_order`, `ck_friendships_close`. **Index thường** `ix_friendships_reverse`.
- **Vòng đời** — Chỉ đóng, không mở lại. Dọn khi không còn recipient tham chiếu và đã hết thời gian đối soát.
- **Ví dụ rút gọn** — `id=F1, low_id=A, high_id=B, ended_at=NULL`.

## 10 · `user_blocks`

**Friends · MVP Core** — Chặn có hướng, có thể đồng thời hai chiều. FR-FRIEND-007, FR-FRIEND-008.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `blocker_id` | UUID | `String @db.Uuid` | Không | — | PK, FK blocks | Người thực hiện chặn |
| `blocked_id` | UUID | `String @db.Uuid` | Không | — | PK, FK blocked | Người bị chặn |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `blocker_id,blocked_id`. **Unique ngoài PK** không có.
- **FK** `blocker_id → users(id)` · DELETE CASCADE • `blocked_id → users(id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_user_blocks_self`. **Index thường** `ix_blocks_target`.
- **Vòng đời** — Thêm khi chặn, hard delete đúng chiều khi bỏ. Không thay đổi lịch sử friendship.
- **Ví dụ rút gọn** — `blocker_id=B, blocked_id=A`.

## 11 · `media_assets`

**Media · MVP Core** — Một lần chuẩn bị media, bao gồm bản gốc tạm. FR-MEDIA-007, FR-MEDIA-009, FR-MEDIA-011, BR-MEDIA-003.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `owner_id` | UUID | `String @db.Uuid` | Không | — | FK uploads | Chủ upload |
| `kind` | media_kind | `MediaKind` | Không | — | — | Dùng cho avatar hay Moment |
| `state` | media_state | `MediaState` | Không | pending | — | Trạng thái xử lý |
| `source_key` | VARCHAR(255) | `String? @db.VarChar(255)` | Có | NULL | UQ | Khóa tạm private, xóa giá trị sau khi xác nhận đã dọn gốc |
| `source_mime` | VARCHAR(64) | `String? @db.VarChar(64)` | Có | NULL | — | MIME do server nhận diện |
| `source_bytes` | BIGINT | `BigInt?` | Có | NULL | — | Số byte thực đọc |
| `source_width` | INTEGER | `Int?` | Có | NULL | — | Chiều rộng đã kiểm |
| `source_height` | INTEGER | `Int?` | Có | NULL | — | Chiều cao đã kiểm |
| `source_checksum` | BYTEA | `Bytes? @db.ByteA` | Có | NULL | — | SHA-256 phục vụ kiểm tra toàn vẹn, không chia sẻ file theo hash |
| `lease_id` | UUID | `String? @db.Uuid` | Có | NULL | — | Token sở hữu lần xử lý |
| `lease_until` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Hạn tác vụ xử lý |
| `cleanup_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Hẹn quét bản tạm hoặc retry xóa |
| `cleanup_attempts` | INTEGER | `Int` | Không | 0 | — | Số lần dọn thất bại |
| `error_code` | VARCHAR(48) | `String? @db.VarChar(48)` | Có | NULL | — | Mã lỗi đã lọc |
| `deleted_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Mốc ngừng sử dụng asset |
| `purged_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Xác nhận toàn bộ byte đã biến mất |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `id`. **Unique ngoài PK** `uq_media_source`.
- **FK** `owner_id → users(id)` · DELETE RESTRICT. **FK đến từ** `user_profiles`, `media_variants`, `moments`.
- **CHECK** `ck_media_assets_size`, `ck_media_assets_dimensions`, `ck_media_assets_lease`, `ck_media_assets_removed`, `ck_media_assets_retry`, `ck_media_assets_ready`. **Index thường** `ix_media_owner`, `ix_media_cleanup`.
- **Vòng đời** — pending → uploaded → processing → ready hoặc failed → deleted → dọn byte và metadata.
- **Ví dụ rút gọn** — `id=X1, owner_id=A, kind=moment, state=ready, source_key=NULL`.

## 12 · `media_variants`

**Media · MVP Core** — Mỗi biến thể hiển thị hoặc thumbnail của một asset. FR-MEDIA-010, BR-MEDIA-001.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `asset_id` | UUID | `String @db.Uuid` | Không | — | PK, FK renders | Tài nguyên nguồn |
| `kind` | variant_kind | `VariantKind` | Không | — | PK | Mục đích file |
| `storage_key` | VARCHAR(255) | `String @db.VarChar(255)` | Không | — | UQ | Khóa private của file đã xử lý |
| `mime_type` | VARCHAR(64) | `String @db.VarChar(64)` | Không | — | — | MIME đầu ra |
| `byte_size` | BIGINT | `BigInt` | Không | — | — | Kích thước file |
| `width` | INTEGER | `Int` | Không | — | — | Cạnh ngang |
| `height` | INTEGER | `Int` | Không | — | — | Cạnh dọc |
| `checksum` | BYTEA | `Bytes @db.ByteA` | Không | — | — | SHA-256 byte đã mã hóa lại |
| `purged_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Đã xóa vật lý |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `asset_id,kind`. **Unique ngoài PK** `uq_variants_key`.
- **FK** `asset_id → media_assets(id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_media_variants_size`, `ck_media_variants_type`. **Index thường** không thêm.
- **Vòng đời** — Công bố cùng giao dịch ready, đánh dấu sau khi xóa từng file, dọn metadata cùng asset.
- **Ví dụ rút gọn** — `asset_id=X1, kind=thumbnail, width=320, height=320, byte_size=42100`.

## 13 · `moments`

**Moments · MVP Core** — Một bài ảnh riêng đã đăng. FR-MOMENT-001, FR-MOMENT-003, FR-MOMENT-009.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `asset_id` | UUID | `String @db.Uuid` | Không | — | FK publishes, UQ | Media sẵn sàng của tác giả |
| `caption` | TEXT | `String? @db.Text` | Có | NULL | — | Nội dung văn bản, emoji |
| `text_color` | VARCHAR(24) | `String? @db.VarChar(24)` | Có | NULL | — | Tên màu chữ trong palette |
| `background` | VARCHAR(24) | `String? @db.VarChar(24)` | Có | NULL | — | Tên nền trong palette |
| `published_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Mốc đăng bất biến |
| `deleted_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Thu hồi toàn bài |
| `version` | BIGINT | `BigInt` | Không | 1 | — | Phiên bản bài tăng khi xóa |

- **PK** `id`. **Unique ngoài PK** `uq_moments_asset`.
- **FK** `asset_id → media_assets(id)` · DELETE RESTRICT. **FK đến từ** `moment_recipients`, `notifications`.
- **CHECK** `ck_moments_time`, `ck_moments_version`, `ck_moments_colors`. **Index thường** `ix_moments_recent`, `ix_moments_deleted`.
- **Vòng đời** — Đăng → soft delete → hard delete sau dọn file và các tham chiếu.
- **Ví dụ rút gọn** — `id=P, asset_id=X1, caption=Chào buổi sáng, deleted_at=NULL`.

## 14 · `moment_recipients`

**Moments · MVP Core** — Snapshot quyền nhận lúc đăng. FR-MOMENT-004, FR-MOMENT-005, FR-MOMENT-006, BR-MOMENT-003.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `moment_id` | UUID | `String @db.Uuid` | Không | — | PK, FK addressed | Bài được chia sẻ |
| `user_id` | UUID | `String @db.Uuid` | Không | — | PK, FK recipient | Người nhận |
| `friendship_id` | UUID | `String @db.Uuid` | Không | — | FK grants | Giai đoạn cho phép khi gửi |

- **PK** `moment_id,user_id`. **Unique ngoài PK** không có.
- **FK** `moment_id → moments(id)` · DELETE CASCADE • `user_id → users(id)` · DELETE RESTRICT • `friendship_id → friendships(id)` · DELETE RESTRICT. **FK đến từ** `moment_views`, `moment_reactions`.
- **CHECK** không thêm. **Index thường** `ix_recipients_user`, `ix_recipients_epoch`.
- **Vòng đời** — Bất biến. Kết thúc friendship làm mất hiệu lực. Dọn khi xóa bài hoặc tài khoản nhận.
- **Ví dụ rút gọn** — `moment_id=P, user_id=B, friendship_id=F1`.

## 15 · `moment_views`

**Interactions · MVP Extended** — Ghi nhận người mở chi tiết một lần duy nhất. FR-LIVE-005, FR-MOMENT-010.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `moment_id` | UUID | `String @db.Uuid` | Không | — | PK, FK viewed | Bài đã mở |
| `user_id` | UUID | `String @db.Uuid` | Không | — | PK, FK viewed | Người nhận mở |
| `first_viewed_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần đầu, không ghi đè |
| `last_viewed_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Mốc gần nhất |

- **PK** `moment_id,user_id`. **Unique ngoài PK** không có.
- **FK** `moment_id,user_id → moment_recipients(moment_id,user_id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_moment_views_order`. **Index thường** `ix_views_list`.
- **Vòng đời** — Ẩn khi quyền kết thúc, dọn theo recipient hoặc chính sách dữ liệu.
- **Ví dụ rút gọn** — `moment_id=P, user_id=B, first_viewed_at=T1, last_viewed_at=T2`.

## 16 · `moment_reactions`

**Interactions · MVP Core** — Một trạng thái phản hồi trên mỗi lượt nhận. FR-LIVE-003, FR-LIVE-004, BR-LIVE-002.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `moment_id` | UUID | `String @db.Uuid` | Không | — | PK, FK reacted | Bài được phản hồi |
| `user_id` | UUID | `String @db.Uuid` | Không | — | PK, FK reacted | Chủ reaction |
| `emoji` | VARCHAR(32) | `String? @db.VarChar(32)` | Có | NULL | — | Emoji hiện hành trong danh mục |
| `version` | BIGINT | `BigInt` | Không | 1 | — | Số lần thay đổi thực |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `moment_id,user_id`. **Unique ngoài PK** không có.
- **FK** `moment_id,user_id → moment_recipients(moment_id,user_id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_moment_reactions_version`, `ck_moment_reactions_emoji`. **Index thường** không thêm.
- **Vòng đời** — Upsert khi đổi, gỡ giữ tombstone, dọn cùng recipient.
- **Ví dụ rút gọn** — `moment_id=P, user_id=B, emoji=❤️, version=2`.

## 17 · `notifications`

**Notifications · MVP Extended** — Inbox trong app, độc lập với push. FR-NOTIFY-001, FR-NOTIFY-002, FR-NOTIFY-003, FR-NOTIFY-008.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `user_id` | UUID | `String @db.Uuid` | Không | — | FK inbox, UQ nhóm | Chủ hộp thư |
| `actor_id` | UUID | `String @db.Uuid` | Không | — | FK actor | Người thực hiện hành động |
| `kind` | notice_kind | `NoticeKind` | Không | — | — | Loại thông báo |
| `moment_id` | UUID | `String? @db.Uuid` | Có | NULL | FK subject | Bài liên quan đến ảnh hoặc reaction |
| `request_id` | UUID | `String? @db.Uuid` | Có | NULL | FK invite | Lời mời liên quan |
| `source_event_id` | UUID | `String @db.Uuid` | Không | — | UQ nhóm | ID sự kiện nghiệp vụ để chống tạo lặp |
| `read_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Đã đọc thông báo, không phải xem ảnh |
| `revoked_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Ẩn thông báo lỗi thời |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `id`. **Unique ngoài PK** `uq_notices_event`.
- **FK** `user_id → users(id)` · DELETE RESTRICT • `actor_id → users(id)` · DELETE RESTRICT • `moment_id → moments(id)` · DELETE RESTRICT • `request_id → friend_requests(id)` · DELETE RESTRICT. **FK đến từ** `notification_deliveries`.
- **CHECK** `ck_notifications_parties`, `ck_notifications_target`. **Index thường** `ix_notices_feed`, `ix_notices_unread`, `ix_notices_moment`.
- **Vòng đời** — Đọc hoặc thu hồi rồi dọn theo TTL hoặc đối tượng.
- **Ví dụ rút gọn** — `id=N1, user_id=B, actor_id=A, kind=moment, moment_id=P`.

## 18 · `notification_deliveries`

**Notifications · MVP Extended** — Theo dõi kết quả push từng phiên đích. FR-NOTIFY-005, BR-AUTO-002.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `notification_id` | UUID | `String @db.Uuid` | Không | — | FK attempts, UQ nhóm | Thông báo gốc |
| `session_id` | UUID | `String @db.Uuid` | Không | — | FK targets, UQ nhóm | Phiên đích |
| `token_version` | INTEGER | `Int` | Không | — | — | Thế hệ token đích tại khi tạo |
| `state` | delivery_state | `DeliveryState` | Không | queued | — | Trạng thái giao |
| `provider_ref` | VARCHAR(160) | `String? @db.VarChar(160)` | Có | NULL | — | Mã tra soát đã giảm dữ liệu |
| `accepted_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Nhà cung cấp xác nhận nhận |
| `delivered_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Xác nhận tới thiết bị nếu có |
| `error_code` | VARCHAR(48) | `String? @db.VarChar(48)` | Có | NULL | — | Mã lỗi chuẩn |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `id`. **Unique ngoài PK** `uq_deliveries_target`.
- **FK** `notification_id → notifications(id)` · DELETE CASCADE • `session_id → sessions(id)` · DELETE RESTRICT. **FK đến từ** không có.
- **CHECK** `ck_notification_deliveries_token`, `ck_notification_deliveries_receipt`, `ck_notification_deliveries_state`. **Index thường** `ix_deliveries_session`.
- **Vòng đời** — Dừng khi phiên mất quyền, kết thúc hoặc không chắc chắn, dọn sau đối soát.
- **Ví dụ rút gọn** — `id=L1, notification_id=N1, session_id=S1, state=queued, token_version=1`.

## 19 · `outbox_events`

**Automation · MVP Core** — Một hàng cho mỗi bước phân phối bền vững. BR-AUTO-001, FR-AUTH-002, FR-LIVE-002.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `event_id` | UUID | `String @db.Uuid` | Không | — | UQ nhóm | ID sự kiện logic ổn định |
| `event_type` | VARCHAR(64) | `String @db.VarChar(64)` | Không | — | — | Tên sự kiện có namespace |
| `aggregate_type` | VARCHAR(40) | `String @db.VarChar(40)` | Không | — | UQ nhóm | Loại chủ thể tham chiếu |
| `aggregate_id` | UUID | `String @db.Uuid` | Không | — | UQ nhóm | Mã đối tượng đích hoặc tác vụ mờ |
| `event_version` | BIGINT | `BigInt` | Không | — | — | Phiên bản nghiệp vụ tại lúc phát |
| `stage` | job_stage | `JobStage` | Không | — | UQ nhóm | Bước phân phối |
| `payload` | JSONB | `Json @db.JsonB` | Không | {} | — | Envelope mở rộng an toàn, có schemaVersion khi cần |
| `status` | job_state | `JobState` | Không | pending | — | Trạng thái retry |
| `retry_count` | INTEGER | `Int` | Không | 0 | — | Số lần xếp lại sau lỗi |
| `next_retry_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Không claim trước mốc này |
| `locked_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Lúc nhận lease |
| `lease_until` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Hạn sở hữu |
| `lease_id` | UUID | `String? @db.Uuid` | Có | NULL | — | Hàng rào chống ACK muộn |
| `accepted_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Đích của bước xác nhận đã nhận yêu cầu |
| `processed_at` | TIMESTAMPTZ(3) | `DateTime? @db.Timestamptz(3)` | Có | NULL | — | Hoàn tất bước, không suy ra thiết bị đã nhận |
| `error_code` | VARCHAR(48) | `String? @db.VarChar(48)` | Có | NULL | — | Lỗi gần nhất đã lọc |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `id`. **Unique ngoài PK** `uq_outbox_step`.
- **FK** không có FK đi. **FK đến từ** không có.
- **CHECK** `ck_outbox_events_range`, `ck_outbox_events_lock`, `ck_outbox_events_done`, `ck_outbox_events_payload`. **Index thường** `ix_outbox_due`, `ix_outbox_lease`, `ix_outbox_done`.
- **Vòng đời** — Ghi cùng nghiệp vụ, claim bằng lease, xử lý hoặc dead letter, dọn sau đối soát.
- **Ví dụ rút gọn** — `id=J1, event_id=E1, stage=webhook, aggregate_type=delivery, aggregate_id=L1, status=pending`.

## 20 · `idempotency_keys`

**Jobs · MVP Core** — Chống lặp API và callback máy ở cùng biên xử lý. FR-MEDIA-012, BR-MEDIA-003, BR-AUTO-001.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `scope_id` | UUID | `String @db.Uuid` | Không | — | PK | ID chủ hoặc namespace dịch vụ dành riêng |
| `operation` | VARCHAR(48) | `String @db.VarChar(48)` | Không | — | PK | Phạm vi thao tác gồm tên consumer khi nhận event |
| `key_id` | UUID | `String @db.Uuid` | Không | — | PK | Khóa do client gửi hoặc mã bước ổn định |
| `request_hash` | BYTEA | `Bytes @db.ByteA` | Không | — | — | Dấu payload chuẩn hóa |
| `state` | operation_state | `OperationState` | Không | running | — | Trạng thái giữ chỗ |
| `result_id` | UUID | `String? @db.Uuid` | Có | NULL | — | Tham chiếu kết quả mờ có kiểm lại quyền |
| `result_code` | VARCHAR(40) | `String? @db.VarChar(40)` | Có | NULL | — | Mã kết quả không chứa thông tin riêng |
| `expires_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | — | — | Thời điểm được phép dọn |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm ghi lần đầu |
| `updated_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Lần sửa gần nhất |

- **PK** `scope_id,operation,key_id`. **Unique ngoài PK** không có.
- **FK** không có FK đi. **FK đến từ** không có.
- **CHECK** `ck_idempotency_keys_ttl`, `ck_idempotency_keys_result`. **Index thường** `ix_idem_expiry`.
- **Vòng đời** — Giữ qua cửa sổ retry, khi hết hạn chỉ dọn trạng thái cuối. Không phát lại bí mật.
- **Ví dụ rút gọn** — `scope_id=A, operation=publish, key_id=K1, state=succeeded, result_id=P`.

## 21 · `sync_events`

**Realtime · MVP Extended** — Nhật ký thay đổi client riêng mỗi tài khoản. FR-LIVE-006, FR-LIVE-007, BR-LIVE-003.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `user_id` | UUID | `String @db.Uuid` | Không | — | PK, FK changes, UQ nhóm | Tài khoản nhận đồng bộ |
| `seq` | BIGINT | `BigInt` | Không | — | PK | Cursor đơn điệu trong tài khoản |
| `event_id` | UUID | `String @db.Uuid` | Không | — | UQ nhóm | ID thay đổi logic |
| `entity_type` | VARCHAR(40) | `String @db.VarChar(40)` | Không | — | — | Loại tài nguyên hoặc phạm vi cần tải lại |
| `entity_id` | UUID | `String? @db.Uuid` | Có | NULL | — | Tham chiếu mờ, có thể bỏ khi invalidate |
| `action` | change_action | `ChangeAction` | Không | — | — | Cập nhật, xóa hoặc tải lại phạm vi |
| `version` | BIGINT | `BigInt` | Không | — | — | Phiên bản tài nguyên hoặc mốc invalidation |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `user_id,seq`. **Unique ngoài PK** `uq_sync_event`.
- **FK** `user_id → users(id)` · DELETE CASCADE. **FK đến từ** không có.
- **CHECK** `ck_sync_events_value`, `ck_sync_events_entity`. **Index thường** không thêm.
- **Vòng đời** — Log ngắn hạn, xóa tiền tố cùng tăng sync_floor. Xóa theo chủ.
- **Ví dụ rút gọn** — `user_id=B, seq=15, event_id=E1, action=upsert, entity_id=P`.

## 22 · `audit_logs`

**System · MVP Extended** — Sự kiện vận hành tối thiểu để điều tra lỗi và revoke. NFR-06, FR-AUTH-009.

| Column | PostgreSQL Type | Prisma Type | Nullable | Default | Constraints | Description |
|---|---|---|---|---|---|---|
| `id` | UUID | `String @db.Uuid` | Không | UUID v4 (app) | PK | Định danh riêng do backend cấp |
| `request_id` | UUID | `String @db.Uuid` | Không | — | — | Mã tương quan không chứa PII |
| `action` | VARCHAR(64) | `String @db.VarChar(64)` | Không | — | — | Loại thao tác cho phép |
| `outcome` | VARCHAR(32) | `String @db.VarChar(32)` | Không | — | — | Kết quả chuẩn hóa |
| `subject_ref` | UUID | `String? @db.Uuid` | Có | NULL | — | Mã đối soát giả danh ngắn hạn |
| `created_at` | TIMESTAMPTZ(3) | `DateTime @db.Timestamptz(3)` | Không | now() | — | Thời điểm tạo |

- **PK** `id`. **Unique ngoài PK** không có.
- **FK** không có FK đi. **FK đến từ** không có.
- **CHECK** không thêm. **Index thường** `ix_audit_time`, `ix_audit_request`.
- **Vòng đời** — Append-only theo quyền app, worker dọn sau cửa sổ điều tra.
- **Ví dụ rút gọn** — `id=Z1, action=session.revoked, outcome=ok, request_id=Q1`.

[↑ Mục lục database](00_DATABASE_INDEX.md)
