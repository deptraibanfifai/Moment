# 02 · Phân tích và lựa chọn entity

[Mô hình 3NF](01_DATABASE_OVERVIEW.md) dùng 20/21 bảng tham khảo, gộp trách nhiệm của inbox_events và bổ sung hai bảng. Core là nền dữ liệu cho demo C. Extended là phần tăng thêm trong đích 1.0, có cả tính năng đang đề xuất. Ranh giới theo bảng, không có nghĩa phải triển khai mọi cột ngay ở demo.

| Bảng | Module | Phân loại | Vai trò và lý do chọn |
|---|---|---|---|
| `users` | Auth | MVP Core | Danh tính đăng nhập và chốt khóa theo tài khoản. Không gộp bí mật vào hồ sơ hiển thị. Hai mốc sync là dữ liệu điều phối tối thiểu để tuần tự hóa ghi. |
| `user_profiles` | Profiles | MVP Core | Tên duy nhất và thông tin có thể hiển thị. PK dùng chung với users. Chưa có hàng khi chưa hoàn thành onboarding. |
| `user_settings` | Profiles | MVP Extended | Tùy chọn bền vững theo người dùng. Tách cờ riêng tư khỏi dữ liệu mà người khác nhìn thấy. Client demo có thể giữ theme local. |
| `devices` | Devices | MVP Core | Liên kết một cài đặt với một tài khoản. Một hàng cho mỗi cặp chủ và mã cài đặt. Cờ push là công tắc riêng của máy, các cột push cần khi nối M8. |
| `sessions` | Auth | MVP Core | Phiên đăng nhập đồng thời là token family. Suy chủ qua device_id để tránh hai nguồn user_id. Một cài đặt chỉ có một phiên chưa đóng của người đang dùng. |
| `refresh_tokens` | Auth | MVP Core | Chuỗi các thế hệ token thuộc một phiên. Giữ dấu token cũ để phát hiện dùng lại. Thứ tự generation thay cho FK vòng token kế tiếp. |
| `verification_codes` | Auth | MVP Core | Thử thách OTP, tách mục đích và hạn giao khỏi hạn nhập. Tạo hàng trước khi n8n gửi, mã chỉ sinh ở backend. Mã bị thay được đóng vĩnh viễn. |
| `friend_requests` | Friends | MVP Core | Yêu cầu có hướng giữa hai tài khoản. Dùng sender_id, receiver_id tự nhiên. Unique từng phần trên hai biểu thức sắp cặp chống mời chéo. |
| `friendships` | Friends | MVP Core | Một giai đoạn kết bạn của một cặp chuẩn. ID mới cho mỗi giai đoạn. Không giữ FK tới lời mời ngắn hạn. Quyền ảnh phụ thuộc giai đoạn, không phụ thuộc thời hạn giữ lời mời. |
| `user_blocks` | Friends | MVP Core | Chặn có hướng, có thể đồng thời hai chiều. Hai người có quyền gỡ độc lập. PK ghép biểu diễn một chặn đang hiệu lực. |
| `media_assets` | Media | MVP Core | Một lần chuẩn bị media, bao gồm bản gốc tạm. Metadata gốc tách khỏi các biến thể. Lease ngăn hai job cùng công bố. Giữ key để retry xóa ngay cả sau lỗi. |
| `media_variants` | Media | MVP Core | Mỗi biến thể hiển thị hoặc thumbnail của một asset. Tách cột lặp theo file. Mỗi loại có metadata và kết quả xóa riêng. |
| `moments` | Moments | MVP Core | Một bài ảnh riêng đã đăng. Dùng asset.owner_id làm tác giả duy nhất. Không lặp author_id, cần join khi lọc. Một asset chỉ đăng một lần. |
| `moment_recipients` | Moments | MVP Core | Snapshot quyền nhận lúc đăng. Hàng nối không thay friendship_id. Kiểm tra hai đầu giai đoạn trong cùng giao dịch với đăng. |
| `moment_views` | Interactions | MVP Extended | Ghi nhận người mở chi tiết một lần duy nhất. FK ghép vào recipient ngăn người ngoài trở thành viewer. Lần xem cuối chỉ cập nhật theo chiều tăng. |
| `moment_reactions` | Interactions | MVP Core | Một trạng thái phản hồi trên mỗi lượt nhận. Emoji NULL là đã gỡ. Giữ version để loại sự kiện cũ khi đổi hoặc gỡ nhanh. |
| `notifications` | Notifications | MVP Extended | Inbox trong app, độc lập với push. Một thông báo logic theo người nhận. Tham chiếu rõ bài hoặc lời mời. Không lưu caption, tên hoặc ảnh trong thông báo. |
| `notification_deliveries` | Notifications | MVP Extended | Theo dõi kết quả push từng phiên đích. Đích là phiên cụ thể suy ra thiết bị và chủ. Token đổi phải so lại version trước gửi. Retry nằm ở outbox. |
| `outbox_events` | Automation | MVP Core | Một hàng cho mỗi bước phân phối bền vững. Một business event có nhiều bước hoặc đích. id là ID công việc, event_id liên kết các kênh. Aggregate là tham chiếu logic vì có nhiều loại và vòng đời độc lập. |
| `idempotency_keys` | Jobs | MVP Core | Chống lặp API và callback máy ở cùng biên xử lý. Không cần inbox_events khi khóa consumer và kết quả commit cùng thay đổi. Scope do server cấp cho người dùng hoặc service. |
| `sync_events` | Realtime | MVP Extended | Nhật ký thay đổi client riêng mỗi tài khoản. Thứ tự cục bộ dưới khóa user, độc lập retry của n8n. Một event_id chỉ ghi một thay đổi cho một tài khoản. |
| `audit_logs` | System | MVP Extended | Sự kiện vận hành tối thiểu để điều tra lỗi và revoke. Không FK chủ thể đã xóa. Giữ correlation ID, không lưu ảnh, OTP, IP thô, email hoặc nội dung lỗi thô. |
| `inbox_events` | Jobs | Optional | Gộp vào idempotency_keys với scope máy và khóa mỗi bước. Chỉ tách khi nhiều consumer độc lập cần replay payload không nhạy cảm. |
| `media_cleanup_jobs` | Media | Optional | cleanup_at và lease trên asset đủ cho một worker. Chỉ tách nếu cần nhiều bước xóa song song. |
| `friend_pairs` | Friends | Optional | Không cần khi chấp nhận khóa users. Tạo hàng khóa ổn định theo cặp nếu đo được contention lớn. |
| `widget_preferences` | Widget | Future | 1.0 chỉ bật từng máy ở local. Xét khi cần đồng bộ cấu hình ghim hoặc nhiều widget. |
| `conversations`, `messages` | Chat | Future | 1.5 mới cần hội thoại, read marker và trích dẫn theo quyền. |
| `friend_invites`, `streak_days`, `memory_albums` | Social | Future | Link có hạn, ngày cặp và album 1.5. Calendar thường có thể truy vấn từ published_at. |
| `scheduled_moments`, `video_jobs` | Advanced | Future | Hẹn giờ và xử lý video 2.0 có vòng đời khác ảnh đã đăng. |

## Những lựa chọn có thể gộp nhưng không nên

- Gộp sessions với devices làm mất lịch sử các lần login và nhầm push giữa phiên. Gộp refresh_tokens vào sessions chỉ còn token mới nhất nên không nhận biết rõ token đã dùng.
- Gộp recipient, viewer và reaction có thể giảm số bảng nhưng buộc thay đổi liên tục hàng vốn là snapshot quyền và sinh nhiều NULL. Tách ra giúp điều kiện tồn tại viewer rõ ràng.
- Không dùng notifications làm hàng đợi. Đã đọc trong app là hành động người dùng. Provider nhận một push là sự kiện vận hành theo máy. Trộn hai khái niệm làm mất khả năng báo cáo đúng.
- Hai bảng bổ sung có động cơ khác nhau. media_variants loại nhóm thuộc tính lặp trên hai file. sync_events cấp thứ tự thay đổi cho client mà outbox theo lịch retry không cung cấp.

Không có bảng riêng cho Nginx, Caddy, camera, n8n credentials, socket đang mở hoặc form preview. Cơ sở dữ liệu quản trị riêng của n8n nằm ngoài mô hình nghiệp vụ.

[↑ Mục lục database](00_DATABASE_INDEX.md)
