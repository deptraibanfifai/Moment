# 15 · Chuẩn bị tích hợp API

Đây là hợp đồng đề xuất cho Phase 08. DTO là kiểu truyền qua mạng, có phiên bản riêng. Server kiểm tra quyền cho từng thao tác và chuyển mô hình Prisma sang DTO công khai.

| Nguồn Phase 06 | Khác biệt so với demo | DTO và endpoint dự kiến |
|---|---|---|
| User, UserProfile | Person dùng chỉ số số nguyên, byte avatar. DB dùng UUID, username duy nhất, avatarId, trạng thái tài khoản. | AuthRepository và ProfileRepository. POST /auth/login, /auth/verify, /auth/refresh, GET/PATCH /me. PublicProfile gồm id, username, displayName, bio, avatarUrl. |
| UserSetting | Demo lưu theme/locale trên máy. DB có searchable, allowRequests, ba tùy chọn push và theme mặc định system. | GET/PATCH /me/settings. Xác định ưu tiên giữa lựa chọn thiết bị và tài khoản khi đăng nhập. Locale tiếp tục ở client đến khi có hợp đồng đồng bộ. |
| Device, Session | Demo gộp tên và giờ hoạt động. Server quản lý nhiều phiên của một thiết bị. | SessionSummary gồm id, nhãn thiết bị, lastActiveAt, isCurrent. GET /me/sessions, DELETE /me/sessions/{id}. |
| Friendship, FriendRequest, UserBlock | Demo dùng các tập ID. Server phân biệt lời mời có trạng thái và mỗi giai đoạn kết bạn bằng friendshipId. | FriendsRepository. GET /friends, POST /friend-requests, PATCH /friend-requests/{id}, PUT/DELETE /me/blocks/{userId}. Trả DTO quan hệ mới để cập nhật huy hiệu. |
| Moment, MomentRecipient, MediaAsset | Shot gộp byte ảnh, caption và người nhận. Server gắn ảnh với asset, thời điểm xuất bản và từng người nhận theo quan hệ hiện hành. | MediaRepository và MomentsRepository. POST /uploads tạo phiên, tải bytes vào URL ngắn hạn, xác nhận hoàn tất. Sau xác minh quyền, loại, kích thước và trạng thái ready, POST /moments với assetId, caption, recipientIds và khóa idempotency. |
| MomentView, MomentReaction | Demo dùng tập người xem và chỉ số biểu tượng. Server có thời gian và version. | PUT /moments/{id}/view và PUT /moments/{id}/reaction với emoji đã chuẩn hóa. Chỉ trả danh sách người xem cho tác giả. Trả quyền canDelete/canReact và thumbnail được phép xem. |
| Notification | Demo có cờ read. DB có readAt, revokedAt và khóa liên kết tới ảnh hoặc lời mời. | InboxRepository. GET /notifications, PATCH /notifications/{id}. NotificationSummary có id, kind, actor, target, createdAt, readAt. Ẩn nội dung bị thu hồi. |

## Trạng thái và lỗi

Phân biệt khách, đang xác minh, đã xác thực, đang làm mới và phiên hết hạn. Khi nhiều request nhận 401, chỉ làm mới phiên một lần. Thất bại thì bỏ cache riêng tư, quay về đăng nhập. 403 hoặc 404 thu hồi nội dung trên client. 409 yêu cầu đọc lại phiên bản của quan hệ hoặc ảnh. 413 và 415 yêu cầu chọn lại tệp. 422 gắn lỗi vào từng trường. 429 tôn trọng Retry-After. Lỗi mạng khi gửi cho phép thử lại bằng cùng khóa idempotency.

Feed, History và Inbox dùng Page gồm items, nextCursor và hasMore. Cursor opaque gắn với bộ lọc và thứ tự (thời gian, UUID) ổn định. Xóa trang đã cache khi đổi người dùng hoặc quyền xem. Thu hồi URL ảnh khi hủy, đăng xuất hoặc upload lỗi. Server phát sự kiện sau giao dịch qua outbox. Cần thống nhất TTL, cách hủy upload và chính sách cache trước khi thay provider demo.
