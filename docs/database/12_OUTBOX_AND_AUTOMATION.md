# 12 · Transactional Outbox và n8n

**Proposed theo Q06 và Q11.** NestJS sở hữu database nghiệp vụ, quyết định gửi gì và cho ai. n8n gọi webhook và API nội bộ có xác thực máy-máy theo [10 workflow](../08_AUTOMATION_ARCHITECTURE.md). Không cấp credential PostgreSQL cho n8n. Mục tiêu là **at-least-once với tác dụng lặp an toàn**, không cam kết exactly-once hay chắc chắn thiết bị nhận.

## Bốn loại dữ liệu khác nhau

| Nơi lưu | Một hàng nghĩa là | Định danh và cách thử lại |
|---|---|---|
| outbox_events | Một bước có thể claim của một sự kiện tới một đích | id là mã bước. event_id là mã logic. UNIQUE(event_id, stage, aggregate_type, aggregate_id) chặn cùng bước và đích |
| idempotency_keys | Kết quả áp dụng một lệnh trong namespace của client hoặc consumer | PK(scope_id, operation, key_id). Callback dùng namespace máy riêng, operation gồm workflow và phiên bản, key_id là ID bước ổn định chứ không chỉ event_id |
| notifications | Một thông báo nhìn thấy trong app | Một user và source_event_id. Đọc inbox không đồng nghĩa mở ảnh |
| notification_deliveries | Một ý định push tới một phiên cụ thể | Một notification và session. Kiểm token_version trước gửi, không lưu token trong hàng này |

sync_events là nguồn thay đổi client có retention riêng. Không dùng trạng thái processed để dọn dữ liệu đồng bộ. Không cần inbox_events khi consumer ghi được khóa và kết quả cùng transaction. Nếu sau này nhiều hệ thống xử lý độc lập, mỗi hệ thống phải có sổ chống lặp riêng.

## Một ví dụ từ đầu đến cuối

1. A gửi P cho B và C. TX-05 tạo P, hai recipient, thông báo cho mỗi người theo cùng sự kiện E1. Với mỗi phiên đủ điều kiện tạo một delivery. Cho phiên S1 của B có L1, ghi bước J1 với event_id=E1, stage=webhook, event_type=moment.published, aggregate_type=delivery, aggregate_id=L1 và event_version là phiên bản đối tượng nguồn. Bước socket riêng theo tài khoản. Không rollback bài vì không có token.
2. Worker claim J1, gọi WF-03 với mã tham chiếu opaque, ví dụ deliveryRef=J1. Payload JSONB chỉ chứa envelope allowlist như `{"schemaVersion":1}`. Không chứa OTP, JWT, refresh token, password, tên người, email, device token, caption, đường dẫn file, ảnh hoặc chuỗi lỗi tự do. Không dùng JSONB thay FK recipient. Credential, requestId mới và thời gian nằm trên giao thức.
3. n8n gọi API nội bộ. Server xác minh credential đúng phạm vi, freshness, mục tiêu, trạng thái bài, người nhận và đăng ký hiện tại. Khóa J1 theo namespace consumer, kiểm fingerprint. Nếu hợp lệ, commit kết quả dedup và bước provider J2 cùng E1, cùng L1, stage khác trong một transaction. Hoặc ghi skipped khi đích đã mất quyền. Callback lặp trả cùng kết quả an toàn, không xếp J2 lần hai. Chỉ nhận 202 ở bước giao tiếp nếu kết quả đã ghi bền vững.
4. Sau khi workflow xác nhận hoàn tất phần điều phối, J1 processed. J2 tự có lease, retry và đối soát. Adapter NestJS kiểm lại quyền ngay trước gọi provider ngoài transaction. Receipt nhà cung cấp và receipt thiết bị được lưu trên L1. Nếu J2 được tạo mà mất ACK của J1, replay J1 tra idempotency, độc lập với kết quả của J2.
5. Nếu provider không có khóa idempotency và kết quả chưa rõ sau crash, chuyển L1 hoặc khóa thao tác sang uncertain, dừng gửi mù. Tra mã nhà cung cấp hoặc yêu cầu xử lý thủ công. Đối với OTP, không phát lại mã không còn trong RAM. Yêu cầu gửi lại chủ động tạo thử thách mới, vô hiệu cũ.

### Ý nghĩa các mốc

| Mốc | Dữ liệu chứng minh | Không suy ra |
|---|---|---|
| n8n nhận webhook | accepted_at trên bước webhook khi nhận ACK xác thực, hoặc callback xác nhận đã nhận. Nếu trả đồng bộ cuối workflow thì hai mốc có thể cùng lúc | Chưa chắc workflow hoàn tất |
| Workflow xong | processed_at của bước webhook sau kết quả cuối thành công hoặc skip có ghi nhận. Nếu chỉ có 202 tiếp nhận thì chờ callback kết thúc hoặc query lại | Chưa chắc provider đã nhận |
| Provider nhận | accepted_at của delivery và provider_ref nếu có, trạng thái accepted | Không chứng minh push đã tới máy |
| Thiết bị xác nhận | delivered_at sau receipt hợp lệ nếu kênh cung cấp. Không có chứng cứ thì để NULL | Không tính là read_at hay view |

## Outbox retry lifecycle

```mermaid
stateDiagram-v2
    [*] --> pending
    pending --> processing: Claim đến hạn
    processing --> processed: Hoàn tất hoặc skip hợp lệ
    processing --> retry: Lỗi tạm hoặc lease hết
    retry --> processing: Tới lịch và còn hạn
    processing --> dead: Lỗi cuối hoặc cần đối soát
    retry --> dead: Hết ngân sách
    dead --> retry: Người vận hành duyệt replay
    processed --> [*]: Qua retention
    dead --> [*]: Đã xử lý sự cố và hết hạn
```

### Giao thức worker

- Duyệt pending/retry đến hạn theo next_retry_at và id, đề xuất 20 hàng/lô. Giao dịch ngắn dùng [FOR UPDATE SKIP LOCKED](https://www.postgresql.org/docs/17/sql-select.html) chọn các hàng chưa bị claim. Chỉ dùng cho hàng đợi. Đặt locked_at, lease_until và lease_id mới rồi commit. Khởi điểm lease 60 giây, tối đa hai HTTP call đồng thời, chỉ claim đủ việc có thể bắt đầu kịp hoặc gia hạn dưới đúng lease.
- Cập nhật kết quả có điều kiện theo id, processing, lease_id còn hạn. Xóa ba trường lease khi rời processing. ACK của chủ cũ không ghi đè chủ mới. Lease không ngăn được tác dụng ngoài hệ thống, vì vậy vẫn cần idempotency ở đích. Quét lease quá hạn riêng theo ix_outbox_lease. Nếu trạng thái sending mơ hồ, đối soát trước khi cấp lại.
- Khi retry tăng retry_count, đặt next_retry_at với jitter và error_code chuẩn. R1 cho email sau 10/30/60 giây trong cửa sổ 3 phút. R2 cho push sau 30 giây, 2 phút, 10 phút và 1 giờ, hạn tối đa 24 giờ hoặc khi mất quyền. Không nhân ngân sách ở hai tầng. Giao callback xong thì dừng retry webhook, chuyển ngân sách còn lại và hạn gốc cho bước provider qua tra cứu bước gốc. Không dọn bước gốc trước khi con kết thúc.
- 429 tôn trọng thời gian chờ, 5xx có thể retry nếu an toàn. Lỗi xác thực, sai hợp đồng hoặc quá số lần chuyển dead và cảnh báo. Công việc lỗi thời được skip có mã kết quả, không gửi lại. Quyết định theo trạng thái nguồn và event_version, không giả định thứ tự nhận. Replay dead giữ nguyên key, phải có lý do, audit, kiểm hạn và quyền. Dọn theo [14](14_DATA_LIFECYCLE.md).
- Worker dừng sau commit nhưng trước webhook thì lease hết cho phép xử lý tiếp. n8n tắt vẫn nhận bài, lượt xem và đọc lịch sử. Email chờ không được dùng để đăng nhập. Theo dõi tuổi event, dead letter, lease hết hạn và số uncertain tại backend vì WF-10 không tự giám sát khi n8n tắt.

## Ánh xạ workflow theo đích

| Workflow | Đích nghiệp vụ và khóa |
|---|---|
| WF-01, WF-02 | aggregate_type=challenge, aggregate_id=verification_codes.id. Kiểm purpose, thử thách còn mới nhất, trạng thái mở và hạn. Job provider chỉ tạo verifier trước giao |
| WF-03, WF-04, WF-05 | delivery trỏ đến từng phiên. Kiểm lại recipient, pending hoặc reaction hiện hành. WF-05 đặt next_retry_at trễ 30 giây để bỏ phiên bản đã bị thay thế |
| WF-06, WF-07 | Future. Schedule Trigger đánh thức API. Dự kiến khóa cặp/ngày/người hoặc tài khoản/tháng khi triển khai 1.5 |
| WF-08 | Claim asset đến hạn bằng lease. Dùng event cleanup khi thu hồi chủ động, job định kỳ quét bù. Cùng quyền claim dù backend hoặc n8n kích hoạt. File và thế hệ không tái sử dụng |
| WF-09 | Future. Cần phiên bản lịch, trạng thái hủy và kiểm lại quyền khi phát hành |
| WF-10 | Khóa incident theo workflow, mã lỗi và cửa sổ thời gian. Audit tối thiểu, không đưa raw execution hoặc tự gọi vòng |

Nguồn thiết kế [AWS Transactional Outbox](https://docs.aws.amazon.com/prescriptive-guidance/latest/cloud-design-patterns/transactional-outbox.html) và [n8n execution data](https://docs.n8n.io/hosting/configuration/environment-variables/executions/).

[↑ Mục lục database](00_DATABASE_INDEX.md)
