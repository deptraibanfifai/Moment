# 08 · Tự động hóa bằng n8n

**Xác nhận** — Self-hosted n8n, Webhook, Schedule Trigger, HTTP Request và Error Workflow. Chỉ NestJS quyết định nghiệp vụ. Frontend không gọi n8n, n8n không kết nối DB ứng dụng. **Đề xuất** — Tách điều phối khỏi dữ liệu nhạy cảm bằng tham chiếu tác vụ mờ, dùng một lần theo phạm vi. Các khối JSON chỉ minh họa message, không phải workflow import.

## n8n Integration Diagram

```mermaid
flowchart LR
    A[NestJS] -->|Cùng transaction| D[(Nghiệp vụ và outbox)]
    D --> W[Worker có lease]
    W -->|Webhook đã xác thực| H[WF-01 đến WF-05]
    S[Schedule Trigger] --> J[WF-06 đến WF-09]
    H -->|HTTP Request| I[API nội bộ NestJS]
    J --> I
    I --> P[Adapter email hoặc FCM]
    H -.-> E[WF-10 Error Trigger]
    J -.-> E
    E -->|Mã sự cố| I
```

## Hợp đồng vận hành chung cho cả 10 workflow

1. Trong transaction, NestJS ghi hành động và sự kiện. Worker NestJS nhận lô từ PostgreSQL bằng khóa ngắn hạn, gắn lease, commit trước khi gọi HTTP. Sau crash, lease hết hạn cho phép thử lại. Tách trạng thái socket và automation. [Transactional Outbox](https://docs.aws.amazon.com/prescriptive-guidance/latest/cloud-design-patterns/transactional-outbox.html) cho phép giao lặp, không hứa exactly-once.
2. Mỗi lượt giao có deliveryRef khó đoán gắn loại, đích, hạn và trạng thái phía server. Worker phân tách người nhận/thiết bị trước webhook. Lệnh từ n8n không được thay email, nội dung, người nhận hoặc đường dẫn file. Backend tra tác vụ, kiểm tra quyền mới nhất, khóa chống thực hiện đồng thời và lưu kết quả để replay an toàn.
3. Mạng riêng và HTTPS, hai credential máy-máy khác nhau cho hai chiều. Webhook dùng Header Auth, callback dùng credential giới hạn endpoint. Kèm requestId, thời gian, khóa idempotency. Giới hạn lệch giờ 5 phút, xác thực credential và chặn replay ngoài hạn. Mỗi lần retry đổi mã request, giữ khóa nghiệp vụ. Xoay khóa và ẩn header. Không gửi JWT người dùng, OTP, mật khẩu, token thiết bị, địa chỉ email hoặc ảnh qua n8n.
4. Webhook trả sau khi API nội bộ ghi nhận bền vững hoặc cho kết quả cuối. 202 chỉ là đã nhận việc, không đồng nghĩa người dùng đã nhận. Sau 202, worker backend sở hữu retry tới provider. Nếu timeout sau khi provider có thể đã nhận, tra trạng thái theo mã nhà cung cấp hoặc ghi uncertain để đối soát. Không tự động gửi lại khi không xác minh được và nhà cung cấp thiếu idempotency.
5. Đặt timeout HTTP đề xuất 8 giây mỗi lệnh, 12 giây cho webhook ngoài. Không bật retry chồng ở nhiều lớp. 400/401/403 do hợp đồng hoặc xác thực chuyển lỗi vận hành. 429 theo Retry-After nếu còn hạn, 5xx hoặc lỗi mạng theo chính sách. Hết ngân sách chuyển hàng chờ kiểm tra thủ công, replay chỉ sau kiểm tra hạn và quyền.
6. Đặt EXECUTIONS_DATA_SAVE_ON_SUCCESS và EXECUTIONS_DATA_SAVE_ON_ERROR thành none, EXECUTIONS_DATA_SAVE_ON_PROGRESS và EXECUTIONS_DATA_SAVE_MANUAL_EXECUTIONS thành false. Chỉ chạy tay với dữ liệu giả. Không pin dữ liệu thật. Chỉ log có cấu trúc gồm workflow, requestId ngẫu nhiên, attempt, thời gian, mã kết quả và chỉ số nêu ở mỗi mục. Không phụ thuộc execution ID có thể thiếu khi không lưu. WF-10 không thể tự phát hiện n8n đã tắt, backend theo dõi tuổi outbox và heartbeat.
7. Workflow theo lịch chỉ đánh thức backend, dùng UTC và publish sau này. Backend quyết định cửa sổ địa phương, phân lô, claim từng việc và trả tóm tắt. Không truyền tập người dùng sang n8n. Backend tiếp tục phục vụ chức năng chính, chỉ trì hoãn email/nhắc nhở khi automation ngừng. Không bỏ qua xác minh để bù sự cố.
8. Nếu n8n ngừng lâu, hạn chế số yêu cầu gửi mã chờ theo tài khoản, gộp push có thể thay thế, bỏ qua việc hết hạn và ưu tiên tác vụ xác minh còn hạn khi phục hồi. Worker kiểm tra tuổi và dung lượng hàng đợi. Khi vượt ngưỡng an toàn, tạm từ chối yêu cầu email mới kèm thời gian thử lại, giữ đường đọc và gửi ảnh hoạt động.
9. Với OTP, tạo mã trong RAM tại lúc giao thư bên NestJS. Nếu gửi thất bại chắc chắn trước khi nhà cung cấp nhận, hủy verifier đó rồi thử lại với một mã mới. Nếu trạng thái chưa rõ, không tự tạo mã khác. Yêu cầu gửi lại từ người dùng luôn thay thế thử thách trước. Không cần lưu OTP rõ để replay.

| Chính sách đề xuất | Chủ thể và khoảng chờ sau lần đầu |
|---|---|
| R1 | Outbox thử lại sau 10, 30, 60 giây kèm jitter, dừng nếu thử thách bị thay hoặc quá hạn giao 3 phút. Mã có TTL riêng khi phát hành |
| R2 | Worker thử sau 30 giây, 2 phút, 10 phút, 1 giờ với jitter, không sau hạn tác vụ. Hủy khi đích mất quyền |
| R3 | Lịch chạy sau quét bù việc chưa claim. Sau khi claim, backend thử sau 1, 5, 15 phút nếu còn cửa sổ. Không nhân đôi batch |
| R4 | Một lần thử lại sau 30 giây, gộp sự cố, không tạo đệ quy |

P0 cần cho demo, P1 cho 1.0, P2 cho 1.5, P3 cho backlog. Tất cả ID dưới đây là giả lập. Khóa chống lặp chi tiết do server suy ra từ tham chiếu.

## WF-01 · Email Verification

**P0 · C** — Đưa mã xác minh tới email chờ kích hoạt.

- **Trigger và node** — Webhook auth.verify → IF (loại và định dạng) → Edit Fields (danh sách cho phép) → HTTP Request → IF (phân loại kết quả) → Respond to Webhook. Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/mail/verify`. Chỉ tài khoản chờ, thử thách mới nhất chưa quá hạn gửi. API tạo OTP ngay trước khi gửi qua adapter email, chỉ giữ giá trị kiểm tra. Không trả địa chỉ hoặc OTP cho n8n.
- **Lỗi, retry và chống lặp** — R1 theo challengeId và purpose verify. Nếu lỗi không rõ đã gửi, kiểm tra trạng thái nhà cung cấp, tránh sinh mã mới trong retry. Quá hạn thì đề nghị người dùng gửi lại.
- **Log cho phép** — mail.verify, mã kết quả và tuổi tác vụ.

Đầu vào webhook và kết quả mẫu HTTP 202 theo thứ tự.

```json
{"eventId":"e01","kind":"verify","deliveryRef":"d01"}
```

```json
{"ref":"e01","result":"accepted"}
```

## WF-02 · Forgot Password

**P1 · A** — Giao chỉ dẫn đặt lại mật khẩu theo yêu cầu hợp lệ.

- **Trigger và node** — Webhook auth.recover → IF (loại và định dạng) → Edit Fields (danh sách cho phép) → HTTP Request → IF (phân loại kết quả) → Respond to Webhook. Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/mail/recover`. Backend phản hồi chung ngay cả khi email không tồn tại, chỉ xếp việc cho tài khoản hợp lệ. Kiểm tra đúng purpose reset, chưa dùng, chưa có yêu cầu mới hơn. API gửi trực tiếp như WF-01.
- **Lỗi, retry và chống lặp** — R1 theo challengeId và purpose reset. Bỏ yêu cầu cũ, không tự reset. Lỗi vĩnh viễn không tiết lộ cho bên gọi.
- **Log cho phép** — mail.reset, kết quả tổng hợp, không phân biệt tài khoản.

Đầu vào webhook và kết quả mẫu HTTP 202 theo thứ tự.

```json
{"eventId":"e02","kind":"recover","deliveryRef":"d02"}
```

```json
{"ref":"e02","result":"accepted"}
```

## WF-03 · New Moment Notification

**P1 · A** — Báo có ảnh mới cho đúng từng người nhận.

- **Trigger và node** — Webhook moment.published → IF (loại và định dạng) → Edit Fields (danh sách cho phép) → HTTP Request → IF (phân loại kết quả) → Respond to Webhook. Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/push/moment`. Mỗi delivery ứng với một thiết bị. Bài còn hiển thị, chủ phiên còn trong tập nhận, cho phép push, chưa quá 24 giờ. Chỉ dùng nội dung chung. API gửi qua FCM.
- **Lỗi, retry và chống lặp** — R2 theo eventId và deviceRef. Token không hợp lệ thì gỡ liên kết và dừng. Không phát lại bài hay tạo thêm inbox.
- **Log cho phép** — push.moment, số gửi và số bỏ qua.

Đầu vào webhook và kết quả mẫu HTTP 200 theo thứ tự.

```json
{"eventId":"e03","kind":"new_moment","deliveryRef":"d03"}
```

```json
{"ref":"e03","result":"dispatched"}
```

## WF-04 · Friend Request Notification

**P1 · A** — Nhắc người nhận xử lý yêu cầu kết bạn.

- **Trigger và node** — Webhook friend.requested → IF (loại và định dạng) → Edit Fields (danh sách cho phép) → HTTP Request → IF (phân loại kết quả) → Respond to Webhook. Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/push/friend`. Chỉ lời mời chờ đến đúng người, chưa thu hồi, chưa chặn. Mở màn hình yêu cầu sau xác thực. Ví dụ đã chấp nhận trước khi job chạy.
- **Lỗi, retry và chống lặp** — R2 theo requestRef, lần chuyển trạng thái và deviceRef. Bỏ qua lời mời đã kết thúc, không retry lỗi quyền.
- **Log cho phép** — push.friend, số yêu cầu không còn hiệu lực.

Đầu vào webhook và kết quả mẫu HTTP 200 theo thứ tự.

```json
{"eventId":"e04","kind":"friend_request","deliveryRef":"d04"}
```

```json
{"ref":"e04","result":"skipped"}
```

## WF-05 · Reaction Notification

**P1 · A** — Báo tác giả có phản hồi mới.

- **Trigger và node** — Webhook reaction.changed → IF (loại và định dạng) → Edit Fields (danh sách cho phép) → HTTP Request → IF (phân loại kết quả) → Respond to Webhook. Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/push/reaction`. Đợi cửa sổ gộp 30 giây do backend đặt khi xếp việc. Chỉ phiên bản mới nhất còn reaction, tác giả còn quyền và hai bên chưa chặn nhau.
- **Lỗi, retry và chống lặp** — R2 theo reactionRef, version và deviceRef. Đã gỡ hoặc bị thay thế thì bỏ qua. Không gửi emoji trong push.
- **Log cho phép** — push.reaction, số đã gộp và kết quả.

Đầu vào webhook và kết quả mẫu HTTP 200 theo thứ tự.

```json
{"eventId":"e05","kind":"reaction","deliveryRef":"d05"}
```

```json
{"ref":"e05","result":"dispatched"}
```

## WF-06 · Streak Reminder

**P2 · V** — Nhắc khi ngày hiện tại sắp kết thúc mà một phía còn thiếu ảnh.

- **Trigger và node** — Schedule Trigger mỗi 15 phút UTC → Date & Time (UTC) → Edit Fields (khóa lần chạy) → HTTP Request → IF (phân loại kết quả) → Edit Fields (tổng hợp). Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/jobs/streak-reminders`. Backend quy đổi múi giờ cặp, chỉ nhắc trong 20–21 giờ địa phương nếu còn bạn, streak đang hoạt động, chưa đủ lượt và có opt-in. Tạo giao việc push nội bộ.
- **Lỗi, retry và chống lặp** — R3 theo cặp, ngày địa phương và bên cần nhắc. Bỏ việc khi đã qua cửa sổ, không nhắc bù ngày cũ.
- **Log cho phép** — streak.due, tổng số đủ điều kiện.

Đầu vào sau chuẩn hóa lịch và kết quả mẫu HTTP 202 theo thứ tự.

```json
{"runId":"b06","job":"streak","tick":"2026-12-29T08:00:00Z"}
```

```json
{"ref":"b06","result":"queued"}
```

## WF-07 · Monthly Memory Recap

**P2 · V** — Chuẩn bị album tháng trước và báo sẵn sàng.

- **Trigger và node** — Schedule Trigger mỗi giờ UTC → Date & Time (UTC) → Edit Fields (khóa lần chạy) → HTTP Request → IF (phân loại kết quả) → Edit Fields (tổng hợp). Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/jobs/monthly-recaps`. Trong ngày đầu tháng địa phương sau 08 giờ, tài khoản bật Memories và có ảnh còn quyền. API tổng hợp tham chiếu, không trả file. Không dựng video ở 1.5.
- **Lỗi, retry và chống lặp** — R3 theo tài khoản và tháng mục tiêu. Chạy bù trong 3 ngày đầu, bỏ album rỗng, thử lại từng tác vụ lỗi.
- **Log cho phép** — recap.month, số album và số bỏ qua.

Đầu vào sau chuẩn hóa lịch và kết quả mẫu HTTP 202 theo thứ tự.

```json
{"runId":"b07","job":"monthly","tick":"2026-12-29T08:00:00Z"}
```

```json
{"ref":"b07","result":"queued"}
```

## WF-08 · Storage Cleanup

**P1 · A** — Dọn bản tạm mồ côi và biến thể đã thu hồi.

- **Trigger và node** — Schedule Trigger mỗi giờ ở phút 20 UTC → Date & Time (UTC) → Edit Fields (khóa lần chạy) → HTTP Request → IF (phân loại kết quả) → Edit Fields (tổng hợp). Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/jobs/storage-cleanup`. Backend nhận lô tối đa 50, kiểm tra lại trước xóa. Bỏ file đang ghi, đã gắn bài, đang được giữ hợp lệ hoặc đã hẹn giờ. Không cấp quyền filesystem cho n8n.
- **Lỗi, retry và chống lặp** — R3 theo khóa đối tượng và thế hệ xóa. File đã mất coi là đã dọn. Lỗi I/O cô lập từng file, cảnh báo khi vượt hạn. Worker backend vẫn dọn tối thiểu khi n8n tắt.
- **Log cho phép** — cleanup.run, số file, byte thu hồi, không ghi đường dẫn.

Đầu vào sau chuẩn hóa lịch và kết quả mẫu HTTP 202 theo thứ tự.

```json
{"runId":"b08","job":"cleanup","tick":"2026-12-29T08:20:00Z"}
```

```json
{"ref":"b08","result":"queued"}
```

## WF-09 · Scheduled Moment

**P3 · L** — Kích hoạt phát hành các ảnh đến hạn.

- **Trigger và node** — Schedule Trigger mỗi phút UTC → Date & Time (UTC) → Edit Fields (khóa lần chạy) → HTTP Request → IF (phân loại kết quả) → Edit Fields (tổng hợp). Nhánh lỗi sau phân loại đi Stop And Error với mã đã làm sạch.
- **API** — `POST /internal/v1/jobs/scheduled-moments`. Backend chọn lịch đang chờ đến hạn, khóa và kiểm tra lại quyền, tập nhận và media. Chỉ backend chuyển sang đã đăng, sinh WF-03 sau commit.
- **Lỗi, retry và chống lặp** — R3 theo scheduleRef và phiên bản lịch. Đã hủy thì dừng. Quá 15 phút đề xuất hết hạn và báo tác giả, không gửi muộn ngoài ý muốn.
- **Log cho phép** — schedule.due, số đăng, hủy và độ trễ.

Đầu vào sau chuẩn hóa lịch và kết quả mẫu HTTP 202 theo thứ tự.

```json
{"runId":"b09","job":"publish_due","tick":"2026-12-29T08:00:00Z"}
```

```json
{"ref":"b09","result":"queued"}
```

## WF-10 · Error Handler

**P0 · C** — Báo lỗi vận hành mà không chuyển tiếp dữ liệu thực thi.

- **Trigger và node** — Error Trigger của WF-01 đến WF-09 → Edit Fields (chỉ giữ trường an toàn) → IF (loại vòng lặp) → HTTP Request → IF (phân loại kết quả) → Edit Fields (tổng hợp). Lỗi cuối chỉ ghi bộ đếm.
- **API** — `POST /internal/v1/ops/incidents`. Chỉ nhận lỗi tự động. Lọc cho phép mã workflow, mã lỗi chuẩn hóa, bucket thời gian. Không gửi nguyên error, URL, stack hay input. Tạo cảnh báo khi lỗi nghiêm trọng hoặc lặp.
- **Lỗi, retry và chống lặp** — R4 theo workflow, nhóm lỗi và cửa sổ 15 phút. Không gắn chính WF-10 làm error workflow của nó. Nếu API lỗi, dùng chỉ số cục bộ đã làm sạch.
- **Log cho phép** — ops.failure, số lần và mã nhóm lỗi.

Đầu vào sau lọc lỗi và kết quả mẫu HTTP 202 theo thứ tự.

```json
{"incidentRef":"x10","workflow":"WF-03","code":"UPSTREAM_TIMEOUT","bucket":"2026-12-29T08:00Z"}
```

```json
{"ref":"x10","result":"recorded"}
```

## Kiểm tra trước khi bật

Thử webhook giả với credential sai, replay, request hết hạn, node timeout và dữ liệu giả có chuỗi đánh dấu nhạy cảm. Xác minh kho execution, log proxy và alert không chứa chuỗi đánh dấu. Thử workflow kích hoạt tự động vì Error Trigger không thay thế kiểm thử lỗi thủ công. Khi webhook dừng, kiểm tra queue tăng có giới hạn và không nghẽn đường đăng ảnh.

Tài liệu n8n về [Webhook](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/), [Schedule Trigger](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.scheduletrigger/), [Error Workflow](https://docs.n8n.io/flow-logic/error-handling/) và [lưu execution](https://docs.n8n.io/hosting/configuration/environment-variables/executions/). Kiểm tra lại tùy chọn khi cố định phiên bản container.

[↑ Mục lục](INDEX.md)
