# 07 · NestJS, media và đồng bộ

**Xác nhận** — TypeScript, Node.js 24 LTS, NestJS, REST, JWT access và refresh token, Swagger/OpenAPI, Prisma ORM với PostgreSQL, Sharp và Socket.IO. **Đề xuất** — Biên module, hợp đồng và chiến lược lỗi dưới đây là đầu vào phân tích, chưa phải schema hoặc mã thực thi.

## Ranh giới module dự kiến

Dưới backend/src có app, common, config, infrastructure và modules. Mỗi module sở hữu controller, use case, policy, repository port, adapter và test. Chỉ export dịch vụ cần thiết. Khởi tạo provider qua Nest DI. Repository dùng Prisma client chung và nhận ngữ cảnh transaction khi cần. Không gọi controller từ module khác.

| Module | Sở hữu | Phụ thuộc hợp lệ |
|---|---|---|
| Auth, Sessions | Xác minh email, credential, JWT, refresh, thu hồi | Identity, Clock, PasswordHasher, Outbox |
| Profiles, Devices | Username, hồ sơ, tùy chọn, đăng ký thiết bị | Identity và policy quan hệ |
| Friends | Lời mời, cặp bạn, chặn, khả năng chia sẻ | Identity, Outbox. Cung cấp truy vấn quyền cho module khác |
| Media, Storage | Nhận file, xử lý Sharp, quyền sở hữu bản chờ, dọn file | StoragePort, Clock. Không tự quyết định ai được đọc bài |
| Moments | Đăng, chọn người nhận, lịch sử, xóa và đọc media thuộc bài | Friends, Media, policy truy cập, Inbox, Outbox |
| Interactions | Lượt xem và emoji | Truy vấn quyền Moment, Outbox, Inbox |
| Notifications, Realtime | Hộp thông báo, gateway, thiết bị, phân phối | Policy đọc được inject và adapter push. Inbox chỉ nhận lệnh ghi tối thiểu |
| Automation, Jobs | Worker, webhook client, xác thực nội bộ, tác vụ theo hạn | Use case công khai của module chủ quản, không sửa thẳng dữ liệu module khác |

Để tránh phụ thuộc vòng, module Friends đóng quan hệ ngay trong giao dịch của nó. Policy đọc luôn đối chiếu phiên quan hệ gốc. Worker chỉ dọn tham chiếu và thông báo hậu kỳ. Tách port Inbox ghi khỏi bộ xử lý phân phối cần đọc Moments.

## Hợp đồng khái niệm

Prefix công khai đề xuất `/api/v1`. Các tên bên dưới là tài nguyên dự kiến, có thể đổi trước khi chốt OpenAPI. ID không đoán theo tên file. Dùng UTC ISO 8601, cursor opaque và giới hạn 20 mục mặc định, tối đa 50.

| Nhóm | Thao tác | Điều kiện chính |
|---|---|---|
| auth | POST register, verify, resend, login, refresh, logout, forgot, reset | Tách purpose của mã. Refresh kiểm tra vòng đời phiên |
| me | GET/PATCH hồ sơ, DELETE tài khoản, GET/DELETE sessions, PUT devices và preferences | Chỉ chủ thể lấy từ session. Xóa tài khoản cần xác thực lại |
| users, friends | GET tìm chính xác, GET danh sách, POST requests, accept/decline, DELETE request hoặc friend, PUT/DELETE block | Khóa cặp, kiểm tra tác nhân và trạng thái |
| media | POST multipart với ảnh và crop, GET trạng thái thao tác, DELETE bản chờ | Chỉ chủ upload, hạn mức trước giải mã |
| moments | POST với mediaId, caption, recipientIds. GET lịch sử/chi tiết, DELETE bài | Kiểm tra quyền trong transaction. Tách lọc sender, from, until, cursor |
| moments/{id} | GET image hoặc thumbnail, GET viewers, PUT view, PUT/DELETE reaction | Cùng policy cho toàn bộ đường đọc. Viewers chỉ tác giả |
| notifications | GET trang inbox, PUT trạng thái đọc | Lọc lại quyền khi trả về, không lộ đối tượng đã chặn |
| sync, operations | GET thay đổi sau cursor hoặc kết quả theo khóa thao tác | Chỉ chủ phiên và phạm vi tài khoản. Không trả lại dữ liệu đã mất quyền |
| internal/v1 | Lệnh xác thực máy-máy của [n8n](08_AUTOMATION_ARCHITECTURE.md) | Prefix riêng ngoài API công khai, không proxy ra Internet |

Phản hồi minh họa, không chứa dữ liệu thật.

```json
{"data":[{"id":"m_demo","publishedAt":"2026-12-29T08:00:00Z"}],"meta":{"nextCursor":null,"requestId":"r_demo"}}
```

```json
{"error":{"code":"RECIPIENTS_CHANGED","message":"Hãy xem lại người nhận.","retryable":false},"meta":{"requestId":"r_demo"}}
```

Khi tạo tài nguyên, trả 201, tác vụ chờ 202, xóa hoàn tất không body 204, ảnh trả binary. DTO sai 400, thiếu phiên 401, thiếu quyền hành động đã biết 403, đối tượng không thấy 404, trạng thái xung đột 409, quá lớn 413, sai loại 415, lỗi xử lý ảnh 422, quá hạn mức 429 kèm Retry-After, phụ thuộc bắt buộc lỗi 503. Exception filter loại stack trace, giữ mã lỗi ổn định để Flutter dịch.

## Đường ghi bền vững

1. Dùng Idempotency-Key riêng cho upload và đăng bài. Phạm vi gồm chủ thể, loại thao tác và khóa. Ràng buộc với dấu vân tay nội dung chuẩn hóa. Khóa cũ khác payload trả 409. Nếu đang xử lý trả 202 và cách tra cứu. Giữ kết quả đề xuất 24 giờ. Tài nguyên đã thu hồi không được phục hồi khi phát lại.
2. Stream giới hạn vào vùng tạm ngoài web root. Xác minh chữ ký file, giải mã có giới hạn pixel và số frame, loại file hỏng. Sharp auto-orient, crop theo preview, resize, tạo thumbnail và mã hóa lại không metadata. Dọn bản gốc kể cả khi lỗi. Không mở transaction trong lúc giải mã.
3. StoragePort cung cấp ghi private, mở luồng đọc, kiểm tra tồn tại, xóa lặp an toàn theo khóa server sinh. Local dùng file tạm và đổi tên cùng filesystem, đánh dấu ready khi đủ hai bản. Adapter S3 sau này dùng object private và đánh dấu hoàn tất sau khi xác nhận ghi, không giả định có rename nguyên tử.
4. Khi đăng, khóa media và các quan hệ theo thứ tự ổn định, kiểm tra [BR-MOMENT-001 đến 003](04_BUSINESS_RULES.md). Commit bài, tập nhận, kết quả thao tác, inbox được phép và outbox cùng lúc. Không gọi mạng trong transaction. Retry có giới hạn nếu transaction xung đột, kiểm tra lại phiên và quyền.
5. DB rollback sau ghi file để lại bản mồ côi. WF-08 chỉ đề nghị dọn, backend kiểm tra lại tham chiếu và khóa trước khi xóa. Khi xóa bài, khóa đọc trong DB trước khi xóa file. Không trông đợi rollback PostgreSQL khôi phục byte.

## Realtime Notification Sequence Diagram

```mermaid
sequenceDiagram
    participant A as NestJS
    participant D as PostgreSQL
    participant W as Worker
    participant S as Socket.IO
    participant F as Flutter
    participant N as n8n
    A->>D: Commit thay đổi và outbox
    W->>D: Nhận việc có lease
    par Kênh realtime
        W->>S: Báo có thay đổi theo tài khoản
        S-->>F: eventId và phiên bản
        F->>A: Đồng bộ theo cursor
        A-->>F: Đối tượng được phép và mã cần bỏ
    and Kênh thông báo
        W->>N: Tác vụ push có xác thực
        N->>A: Gửi nếu còn quyền
        A-->>N: Đã giao cho nhà cung cấp hoặc bỏ qua
    end
```

### Giao thức đồng bộ đề xuất

- Handshake Socket.IO qua TLS với access token trong auth, kiểm tra origin Web, hạn và trạng thái phiên. Server gán room theo người dùng và phiên. Không cho client tùy chọn room. Đóng khi hết hạn hoặc revoke, token mới yêu cầu handshake mới.
- Event tối thiểu có eventId, kind, version và định danh không nhạy cảm nếu cần. Không gửi ảnh, caption hoặc danh sách nhận. Đích gửi và phiên còn hiệu lực được kiểm tra trước emit. Thay đổi quyền gửi invalidation kể cả khi người từng nhận nay mất quyền.
- [Socket.IO mặc định có thể mất sự kiện](https://socket.io/docs/v4/delivery-guarantees/). Không dùng thời điểm client hay eventId làm thứ tự commit. Đề xuất lưu thay đổi đã commit theo tài khoản với cursor tăng theo thứ tự nhìn thấy. Chỉ tiến cursor sau khi áp dụng hết trang. Duy trì bản ghi thu hồi tối thiểu, không trả lại nội dung bị xóa.
- Khi reconnect dùng backoff có jitter, ví dụ 1–30 giây. Kết nối trước, đệm tín hiệu, đồng bộ REST tới mốc ổn định rồi xử lý tín hiệu mới. Cursor hết hạn hoặc phát hiện khoảng trống thì xóa cache riêng cũ, lấy snapshot kèm mốc mới, truy vấn tiếp phần sau mốc. Bản demo C có thể tải lại toàn bộ trang đầu, không giả định đã có đồng bộ gia tăng.
- Theo dõi thời gian xử lý upload, request lỗi, số kết nối, số lượt full sync, tuổi outbox và lỗi adapter. [Giới hạn thông tin log](10_SECURITY_AND_PRIVACY.md).

[↑ Mục lục](INDEX.md)
