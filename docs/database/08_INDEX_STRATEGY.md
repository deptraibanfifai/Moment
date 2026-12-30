# 08 · Chiến lược index và hiệu năng

Tất cả 25 index đề xuất dùng **B-tree**. Gồm 22 index PK và 14 index UNIQUE do PostgreSQL quản lý, 5 unique index từng phần, 25 index thường. Không tạo index thứ hai trùng với PK hoặc UNIQUE. Loại PU là unique có predicate, không phải UNIQUE constraint dùng làm đích FK. Thứ tự từ trái sang phải, không ghi DESC nghĩa là ASC. Tên PK và UNIQUE cũng là tên index hỗ trợ.

**Chi phí ghi** — U kiểm trùng và thêm entry khi INSERT, sửa khóa phải kiểm lại và tạo entry mới. B thêm entry khi INSERT, sửa cột khóa tốn thêm entry. Hậu tố P nghĩa là luôn tính predicate, chỉ cập nhật index nếu hàng tham gia hoặc đi qua biên predicate. F tính thêm hai biểu thức. Các index tăng WAL, dung lượng, vacuum và có thể làm mất cơ hội HOT update.

| Index | Bảng | Cột hoặc biểu thức theo thứ tự | Loại | Unique | Predicate | Truy vấn và lý do | Ghi |
|---|---|---|---|---|---|---|---|
| `users_pkey` | `users` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_users_email` | `users` | `email_norm` | B-tree UQ | Có | — | Đăng nhập, đăng ký cùng email | U |
| `ix_users_pending` | `users` | `created_at` | B-tree IX | Không | `state='pending'` | Tìm tài khoản chờ quá hạn | BP |
| `user_profiles_pkey` | `user_profiles` | `user_id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_profiles_name` | `user_profiles` | `username` | B-tree UQ | Có | — | Tra chính xác và loại trùng tên chuẩn | U |
| `uq_profiles_avatar` | `user_profiles` | `avatar_id` | B-tree UQ | Có | — | Tránh dùng chung một avatar, cho phép nhiều NULL | U |
| `user_settings_pkey` | `user_settings` | `user_id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `devices_pkey` | `devices` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_devices_install` | `devices` | `user_id, installation_id` | B-tree UQ | Có | — | Tìm máy theo chủ khi login | U |
| `uq_devices_token` | `devices` | `token_digest` | B-tree UQ | Có | — | Một token đang gắn tối đa một máy, NULL khi chưa đăng ký | U |
| `sessions_pkey` | `sessions` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `pu_sessions_open` | `sessions` | `device_id` | B-tree PU | Có | `revoked_at IS NULL` | Một phiên chưa đóng mỗi liên kết | UP |
| `ix_sessions_device` | `sessions` | `device_id, created_at DESC` | B-tree IX | Không | — | Lịch sử phiên, gồm cả đã đóng | B |
| `ix_sessions_due` | `sessions` | `expires_at` | B-tree IX | Không | `revoked_at IS NULL` | Quét phiên quá hạn chưa đóng | BP |
| `refresh_tokens_pkey` | `refresh_tokens` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_refresh_hash` | `refresh_tokens` | `token_hash` | B-tree UQ | Có | — | Tra token mà không lưu bản rõ | U |
| `uq_refresh_gen` | `refresh_tokens` | `session_id, generation` | B-tree UQ | Có | — | Không phát hai token cùng thế hệ | U |
| `pu_refresh_live` | `refresh_tokens` | `session_id` | B-tree PU | Có | `used_at IS NULL` | Tối đa một lá chưa dùng | UP |
| `verification_codes_pkey` | `verification_codes` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `pu_codes_open` | `verification_codes` | `user_id, purpose` | B-tree PU | Có | `closed_at IS NULL` | Chỉ một thử thách chưa đóng mỗi mục đích | UP |
| `ix_codes_history` | `verification_codes` | `user_id, purpose, created_at DESC` | B-tree IX | Không | — | Kiểm cooldown và số lần xin mã | B |
| `friend_requests_pkey` | `friend_requests` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `pu_requests_pair` | `friend_requests` | `least(sender_id, receiver_id), greatest(sender_id, receiver_id)` | B-tree PU | Có | `state='pending'` | Một pending cả hai chiều | UPF |
| `ix_requests_to` | `friend_requests` | `receiver_id, created_at DESC, id DESC` | B-tree IX | Không | — | Danh sách đến và dọn theo người nhận | B |
| `ix_requests_from` | `friend_requests` | `sender_id, created_at DESC, id DESC` | B-tree IX | Không | — | Danh sách đi và dọn theo người gửi | B |
| `friendships_pkey` | `friendships` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `pu_friendships_active` | `friendships` | `low_id, high_id` | B-tree PU | Có | `ended_at IS NULL` | Một quan hệ mở, tra bạn phía low | UP |
| `ix_friendships_reverse` | `friendships` | `high_id, low_id` | B-tree IX | Không | `ended_at IS NULL` | Tra bạn phía high | BP |
| `user_blocks_pkey` | `user_blocks` | `blocker_id, blocked_id` | B-tree PK | Có | — | Định danh tổ hợp, chặn lặp bộ khóa | U |
| `ix_blocks_target` | `user_blocks` | `blocked_id, blocker_id` | B-tree IX | Không | — | Tra chặn ngược khi tìm người và xóa tài khoản | B |
| `media_assets_pkey` | `media_assets` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_media_source` | `media_assets` | `source_key` | B-tree UQ | Có | — | Không dùng trùng file tạm đang theo dõi | U |
| `ix_media_owner` | `media_assets` | `owner_id, created_at DESC` | B-tree IX | Không | — | Tra upload của chủ và dọn tài khoản | B |
| `ix_media_cleanup` | `media_assets` | `cleanup_at, id` | B-tree IX | Không | `cleanup_at IS NOT NULL` | Quét lô đến hạn | BP |
| `media_variants_pkey` | `media_variants` | `asset_id, kind` | B-tree PK | Có | — | Định danh tổ hợp, chặn lặp bộ khóa | U |
| `uq_variants_key` | `media_variants` | `storage_key` | B-tree UQ | Có | — | Bảo vệ một key cho một file | U |
| `moments_pkey` | `moments` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_moments_asset` | `moments` | `asset_id` | B-tree UQ | Có | — | Chống đăng lại media dù đổi khóa | U |
| `ix_moments_recent` | `moments` | `published_at DESC, id DESC` | B-tree IX | Không | `deleted_at IS NULL` | Lịch sử theo ngày và thứ tự ổn định | BP |
| `ix_moments_deleted` | `moments` | `deleted_at` | B-tree IX | Không | `deleted_at IS NOT NULL` | Duyệt bài đã thu hồi | BP |
| `moment_recipients_pkey` | `moment_recipients` | `moment_id, user_id` | B-tree PK | Có | — | Định danh tổ hợp, chặn lặp bộ khóa | U |
| `ix_recipients_user` | `moment_recipients` | `user_id, moment_id` | B-tree IX | Không | — | Duyệt bài nhận của B | B |
| `ix_recipients_epoch` | `moment_recipients` | `friendship_id, moment_id` | B-tree IX | Không | — | Tìm quyền theo giai đoạn khi thu hồi | B |
| `moment_views_pkey` | `moment_views` | `moment_id, user_id` | B-tree PK | Có | — | Định danh tổ hợp, chặn lặp bộ khóa | U |
| `ix_views_list` | `moment_views` | `moment_id, first_viewed_at DESC, user_id DESC` | B-tree IX | Không | — | Danh sách viewer theo thời gian | B |
| `moment_reactions_pkey` | `moment_reactions` | `moment_id, user_id` | B-tree PK | Có | — | Định danh tổ hợp, chặn lặp bộ khóa | U |
| `notifications_pkey` | `notifications` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_notices_event` | `notifications` | `user_id, source_event_id` | B-tree UQ | Có | — | Chống phát trùng cùng sự kiện | U |
| `ix_notices_feed` | `notifications` | `user_id, created_at DESC, id DESC` | B-tree IX | Không | `revoked_at IS NULL` | Phân trang hộp thư | BP |
| `ix_notices_unread` | `notifications` | `user_id, created_at DESC` | B-tree IX | Không | `read_at IS NULL AND revoked_at IS NULL` | Đếm chưa đọc khi tỷ lệ nhỏ | BP |
| `ix_notices_moment` | `notifications` | `moment_id` | B-tree IX | Không | `moment_id IS NOT NULL` | Gỡ thông báo bài | BP |
| `notification_deliveries_pkey` | `notification_deliveries` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_deliveries_target` | `notification_deliveries` | `notification_id, session_id` | B-tree UQ | Có | — | Mỗi thông báo một ý định trên một phiên | U |
| `ix_deliveries_session` | `notification_deliveries` | `session_id` | B-tree IX | Không | — | Hủy việc của phiên bị revoke | B |
| `outbox_events_pkey` | `outbox_events` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `uq_outbox_step` | `outbox_events` | `event_id, stage, aggregate_type, aggregate_id` | B-tree UQ | Có | — | Không lặp bước trên cùng một đích | U |
| `ix_outbox_due` | `outbox_events` | `next_retry_at, id` | B-tree IX | Không | `status IN ('pending','retry')` | Claim theo lịch | BP |
| `ix_outbox_lease` | `outbox_events` | `lease_until, id` | B-tree IX | Không | `status='processing'` | Thu hồi lease treo | BP |
| `ix_outbox_done` | `outbox_events` | `processed_at` | B-tree IX | Không | `status='processed'` | Dọn lô thành công | BP |
| `idempotency_keys_pkey` | `idempotency_keys` | `scope_id, operation, key_id` | B-tree PK | Có | — | Định danh tổ hợp, chặn lặp bộ khóa | U |
| `ix_idem_expiry` | `idempotency_keys` | `expires_at` | B-tree IX | Không | `state IN ('succeeded','failed')` | Dọn khóa hoàn tất | BP |
| `sync_events_pkey` | `sync_events` | `user_id, seq` | B-tree PK | Có | — | Định danh tổ hợp, chặn lặp bộ khóa | U |
| `uq_sync_event` | `sync_events` | `user_id, event_id` | B-tree UQ | Có | — | Chặn một thay đổi được ghi hai lần | U |
| `audit_logs_pkey` | `audit_logs` | `id` | B-tree PK | Có | — | Định danh hàng, tra theo khóa | U |
| `ix_audit_time` | `audit_logs` | `created_at` | B-tree IX | Không | — | Dọn log theo tuổi | B |
| `ix_audit_request` | `audit_logs` | `request_id` | B-tree IX | Không | — | Lần theo một request lỗi | B |

## Chọn đường truy vấn

| Nhu cầu | Đường truy vấn đề xuất và giới hạn |
|---|---|
| Đăng nhập, username | Chuẩn hóa tham số rồi so trực tiếp email_norm hoặc username. Không bọc cột trong lower nếu dùng index thường |
| Danh sách bạn | Hai nhánh theo low_id và high_id với ended_at IS NULL, hợp nhất rồi lấy hồ sơ theo lô. Không cần index riêng cho low_id active |
| Lời mời chờ | Chọn theo sender_id hoặc receiver_id và lọc state. Hai index giữ cả lịch sử để hỗ trợ cleanup. Nếu tỷ lệ pending rất nhỏ mới đánh giá chuyển sang partial |
| Bài mới nhất, lịch sử, widget | Trang đã gửi qua media_owner → moments_asset. Trang nhận qua recipients_user → PK bài. Có thể bắt đầu từ moments_recent rồi kiểm từng recipient bằng PK nếu dữ liệu dày. Hợp nhất hai tập sau lọc quyền, không lấy cả feed toàn cục vào app |
| Lọc theo người gửi hoặc ngày | Khởi từ owner_id nếu chọn tác giả, kiểm recipient. Với ngày dùng khoảng UTC nửa mở trên published_at, tránh ép kiểu cột sang date. Index thời gian toàn hệ thống không bảo đảm nhanh cho hộp thư thưa. Đo trước khi lặp published_at vào recipient |
| Người nhận, viewer, emoji | PK recipient có tiền tố moment_id. views_list cho thứ tự đã xem. PK reaction tra trạng thái một người. Gộp danh sách user theo trang, không query mỗi ảnh |
| Inbox | notices_feed lấy trang, notices_unread đếm tập con chưa đọc. Nếu hầu hết chưa đọc, cân nhắc bỏ index đếm sau khi đo |
| Phiên còn hiệu lực | devices_install lấy tập thiết bị theo chủ, sessions_open tra phiên chưa đóng, sau đó kiểm expires_at. sessions_device vẫn cần cho lịch sử đã đóng |
| Công việc đến hạn | outbox_due, outbox_lease, media_cleanup và idem_expiry chọn lô nhỏ. Predicate theo state cố định, mốc now chỉ ở điều kiện truy vấn |
| Đồng bộ | PK (user_id, seq) lấy dải tiếp theo hoặc dọn tiền tố theo chủ. Không dùng thứ tự created_at để bỏ qua seq |

## Vì sao không thêm index cho mọi FK?

PostgreSQL không tự tạo index phía con cho mọi FK. PK ghép đã phục vụ tiền tố trái. Tra cứu ngược, dọn hàng loạt hoặc xóa cha thường xuyên có thể cần index bổ sung. MVP chấp nhận quét lịch sử friendship đã đóng khi dọn account, tìm notifications theo actor_id/request_id ít dùng và dọn một số bảng nhỏ theo lô. Theo dõi thời gian khóa khi xóa. Nếu các đường này đắt, xem lại actor_id, request_id và hai đầu lịch sử friendship trước. Không giả định partial cho hàng đang mở bao phủ FK lịch sử.

## Rà soát chồng lấn

- Không thêm index đơn cho email_norm, username, token_hash hay asset_id của moments vì UNIQUE đã tạo cây tương ứng. Không thêm index riêng cho moment_id của recipient vì đó là cột đầu PK.
- Các cặp có vẻ trùng nhưng khác phạm vi gồm sessions_open so với sessions_device (phiên mở và toàn lịch sử), notices_unread so với notices_feed (tập chưa đọc nhỏ và tập còn hiển thị), codes_open so với codes_history (challenge mở và lịch sử giới hạn gửi lại). Khi chốt migration, dùng đúng tên có tiền tố pu_, ix_ trong bảng trên.
- Ba index của friend_requests phục vụ ba việc khác nhau. Biểu thức canonical chỉ chặn trùng pending chéo. Danh sách đến và đi cần cột đầu khác nhau. Nếu bổ sung unique cho sender_id,receiver_id không điều kiện thì sẽ cấm gửi lời mời mới sau khi từ chối.

## Phân trang và kiểm chứng về sau

Sắp xếp bài theo (published_at DESC, id DESC). Cursor ràng buộc tài khoản, bộ lọc, cặp khóa cuối và phiên bản định dạng. Trang tiếp theo lấy cặp nhỏ hơn theo thứ tự từ điển. Bài trùng timestamp vẫn có thứ tự. Phải kiểm quyền lại trên từng trang. Cursor lịch sử không thay cho cursor thay đổi vì commit muộn có thể nằm trước trang đã đọc. Offset phù hợp danh sách nhỏ ít thay đổi, chậm ở trang sâu và có thể trùng hoặc bỏ sót khi thêm/xóa.

Sau khi được phép triển khai, thử EXPLAIN trước, sau đó EXPLAIN (ANALYZE, BUFFERS) trên tập giả tách biệt, đối chiếu ước lượng và hàng thực, rows removed, sort tràn đĩa, buffer hits/reads, độ trễ và số query mỗi trang. ANALYZE thực thi truy vấn. Không chạy lệnh ghi trên dữ liệu sản xuất để đo. Tải 1 trang với 1 và 20 bài phải giữ số lượt gọi DB bị chặn trên bởi số truy vấn lô cố định, tránh N+1. Kiểm chứng cả generic plan vì predicate có tham số không luôn chứng minh được điều kiện partial. **Chưa chạy benchmark hoặc SQL**.

Tham khảo [partial indexes](https://www.postgresql.org/docs/17/indexes-partial.html) và [EXPLAIN](https://www.postgresql.org/docs/17/using-explain.html).

[↑ Mục lục database](00_DATABASE_INDEX.md)
