# 04 · Quan hệ và toàn vẹn tham chiếu

Đọc từ bảng cha sang bảng con. **0..1** nghĩa là cha có thể chưa có con và FK của con cũng là PK hoặc UNIQUE. **0..N** cho phép nhiều con. Cột “Cha/con” là số cha cho mỗi con. Bảng con giữ khóa và module của nó chịu trách nhiệm ghi. Mọi FK dùng **ON UPDATE RESTRICT**, không đổi định danh. ON DELETE áp dụng khi xóa vật lý hàng DB, không chạy khi đặt deleted_at.

| Tên FK và nhãn ERD | Con, cột → cha, cột | Con/cha | Cha/con | ON DELETE | Lý do hoặc ví dụ |
|---|---|---|---|---|---|
| `fk_user_profiles_profile` · profile | `user_profiles(user_id) → users(id)` | 0..1 | 1 | CASCADE | A có tối đa một hồ sơ, xóa theo tài khoản |
| `fk_user_profiles_avatar` · avatar | `user_profiles(avatar_id) → media_assets(id)` | 0..1 | 0..1 | RESTRICT | Một avatar thuộc tối đa một hồ sơ, phải gỡ liên kết rồi mới dọn file |
| `fk_user_settings_preferences` · preferences | `user_settings(user_id) → users(id)` | 0..1 | 1 | CASCADE | Cùng một bộ tùy chọn cho B trên nhiều thiết bị |
| `fk_devices_owns` · owns | `devices(user_id) → users(id)` | 0..N | 1 | RESTRICT | B quản lý D1 và D2, dọn phiên trước khi xóa |
| `fk_sessions_signs` · signs | `sessions(device_id) → devices(id)` | 0..N | 1 | RESTRICT | D1 giữ lịch sử nhiều phiên, không tự xóa khi gỡ push |
| `fk_refresh_tokens_rotates` · rotates | `refresh_tokens(session_id) → sessions(id)` | 0..N | 1 | CASCADE | Xóa hẳn S1 sau retention mới xóa chuỗi R1 |
| `fk_verification_codes_challenges` · challenges | `verification_codes(user_id) → users(id)` | 0..N | 1 | CASCADE | Thử thách không có nghĩa khi xóa hẳn A |
| `fk_friend_requests_sends` · sends | `friend_requests(sender_id) → users(id)` | 0..N | 1 | RESTRICT | An thu hồi yêu cầu đã gửi |
| `fk_friend_requests_receives` · receives | `friend_requests(receiver_id) → users(id)` | 0..N | 1 | RESTRICT | Bình chấp nhận hoặc từ chối |
| `fk_friendships_first` · first | `friendships(low_id) → users(id)` | 0..N | 1 | RESTRICT | An đứng đầu cặp nếu UUID nhỏ hơn |
| `fk_friendships_second` · second | `friendships(high_id) → users(id)` | 0..N | 1 | RESTRICT | Bình đứng sau, quyền hai phía bằng nhau |
| `fk_user_blocks_blocks` · blocks | `user_blocks(blocker_id) → users(id)` | 0..N | 1 | CASCADE | Bình sở hữu chiều chặn |
| `fk_user_blocks_blocked` · blocked | `user_blocks(blocked_id) → users(id)` | 0..N | 1 | CASCADE | Khi xóa hẳn An không cần giữ liên kết |
| `fk_media_assets_uploads` · uploads | `media_assets(owner_id) → users(id)` | 0..N | 1 | RESTRICT | An có nhiều asset, giữ chủ đến khi dọn được |
| `fk_media_variants_renders` · renders | `media_variants(asset_id) → media_assets(id)` | 0..N | 1 | CASCADE | Chỉ được xóa hẳn X1 sau khi kiểm mọi file |
| `fk_moments_publishes` · publishes | `moments(asset_id) → media_assets(id)` | 0..1 | 1 | RESTRICT | Mỗi ảnh X1 chỉ gắn tối đa một bài P |
| `fk_moment_recipients_addressed` · addressed | `moment_recipients(moment_id) → moments(id)` | 0..N | 1 | CASCADE | P chốt riêng B và C, xóa hẳn P gỡ cả hai |
| `fk_moment_recipients_recipient` · recipient | `moment_recipients(user_id) → users(id)` | 0..N | 1 | RESTRICT | Bình nhận nhiều bài, xóa tài khoản chỉ dọn lượt nhận của Bình |
| `fk_moment_recipients_grants` · grants | `moment_recipients(friendship_id) → friendships(id)` | 0..N | 1 | RESTRICT | F1 cấp quyền cho P, không cho xóa F1 khi còn tham chiếu |
| `fk_moment_views_viewed` · viewed | `moment_views(moment_id,user_id) → moment_recipients(moment_id,user_id)` | 0..1 | 1 | CASCADE | Một lượt nhận của Bình có tối đa một hàng viewer |
| `fk_moment_reactions_reacted` · reacted | `moment_reactions(moment_id,user_id) → moment_recipients(moment_id,user_id)` | 0..1 | 1 | CASCADE | Chỉ lượt nhận của Bình giữ emoji của Bình |
| `fk_notifications_inbox` · inbox | `notifications(user_id) → users(id)` | 0..N | 1 | RESTRICT | Bình thấy N1 trong inbox |
| `fk_notifications_actor` · actor | `notifications(actor_id) → users(id)` | 0..N | 1 | RESTRICT | An gây ra sự kiện, dọn liên kết trước khi xóa hẳn |
| `fk_notifications_subject` · subject | `notifications(moment_id) → moments(id)` | 0..N | 0..1 | RESTRICT | P có nhiều thông báo, phải dọn trước khi xóa hẳn P |
| `fk_notifications_invite` · invite | `notifications(request_id) → friend_requests(id)` | 0..N | 0..1 | RESTRICT | Lời mời có thể phát thông báo tới bên nhận |
| `fk_notification_deliveries_attempts` · attempts | `notification_deliveries(notification_id) → notifications(id)` | 0..N | 1 | CASCADE | N1 có thể không gửi push hoặc gửi tới nhiều máy |
| `fk_notification_deliveries_targets` · targets | `notification_deliveries(session_id) → sessions(id)` | 0..N | 1 | RESTRICT | S1 là phiên đích, không chạy sang phiên thay thế |
| `fk_sync_events_changes` · changes | `sync_events(user_id) → users(id)` | 0..N | 1 | CASCADE | Bình có luồng thay đổi riêng cho tất cả phiên |

## Cách bảo vệ từng loại quan hệ

1. **One-to-One** — UserProfile dùng chính user_id làm PK. Một tài khoản chưa đặt tên có thể chưa có hồ sơ. Avatar tùy chọn dùng FK nullable kèm UNIQUE. Muốn dùng làm avatar, service còn phải xác nhận cùng chủ và đúng kind.
2. **One-to-Many qua trung gian** — User có nhiều Session theo đường users → devices → sessions. Mỗi session của A1 gắn một device có chủ bất biến. Không lưu thêm sessions.user_id. Một Session có nhiều thế hệ RefreshToken. Tương tự users → media_assets → moments cho tập bài do A đăng. JOIN bắt buộc giúp tránh ghi hai tác giả khác nhau.
3. **Self-referencing relationship** — FriendRequest và Block là hai cạnh có hướng giữa các hàng users, Friendship là cạnh vô hướng có thời gian. Đây là quan hệ đệ quy ở mức khái niệm được tách thành bảng liên kết có hai FK về users. Không có FK tự trỏ trong cùng một hàng vật lý.
4. **Many-to-Many** — User và Moment qua junction moment_recipients. Cùng một người nhận được nhiều bài. P có thể gửi B, C. Khóa ghép ngăn lặp và FK tới F1 ghi rõ căn cứ được nhận. Tác giả không tự có một recipient.
5. **View và reaction** — Từ Moment đi qua nhiều recipient đến tối đa một view và một trạng thái reaction mỗi lượt. FK ghép kiểm cả hai cột cùng lúc. FK không chứng minh F1 vẫn hoạt động. [Quyền tại thời điểm đọc](11_MEDIA_AND_PRIVACY.md) thuộc backend.
6. **Notification và delivery** — Một hàng inbox của B có thể chưa có push nếu B tắt thông báo, hoặc gửi một lần cho từng phiên đủ điều kiện. subject và invite tùy chọn nhưng CHECK yêu cầu đúng một. Không đi theo chuỗi cascade từ tác giả sang bài của người khác.

## Những chỗ cố ý không dùng FK

outbox_events.aggregate_id, notifications.source_event_id, sync_events.entity_id, idempotency_keys.scope_id/result_id và audit_logs.subject_ref là tham chiếu logic hoặc mã tương quan, có thể còn sau khi đối tượng gốc đã dọn. Không dùng chúng làm giấy phép truy cập. Backend kiểm loại và tra lại, xử lý đích biến mất bằng skip hoặc remove. event_id có thể chung giữa nhiều bảng nhưng không có bảng cha event tổng. Quan hệ này không cộng vào 28 FK. Không có FK từ workflow n8n tới database nghiệp vụ.

**Kiểm soát cascade** — Đóng quyền và lên lịch trước khi dọn. Việc xóa hẳn recipient xóa đúng reaction/view tương ứng. FK RESTRICT buộc giải quyết nguồn bài, thông báo, thiết bị và lịch sử quan hệ trước. Thứ tự xem [retention](14_DATA_LIFECYCLE.md).

[↑ Mục lục database](00_DATABASE_INDEX.md)
