# 01 · Tổng quan thiết kế PostgreSQL cho Moment

Bài toán trung tâm là lưu **căn cứ được nhận ảnh tại lúc gửi** và kiểm tra **căn cứ còn hiệu lực tại lúc đọc**. Hai thời điểm có thể cách nhau nhiều năm. Nếu An gửi ảnh riêng cho Bình hôm nay, Bình hủy bạn ngày mai và kết bạn lại tuần sau, bài cũ vẫn gắn với quan hệ đã đóng.

**Phạm vi** — Mô hình vật lý đề xuất cho 1.0 trên PostgreSQL 17 với [Prisma ORM 7](15_PRISMA_MAPPING.md). NestJS Modular Monolith là writer nghiệp vụ. Flutter truy cập qua REST và Socket.IO. File private trên đĩa. n8n chỉ điều phối qua API. Chưa tạo DB, DDL, migration, Prisma schema, container hoặc source ứng dụng. Xem [đối chiếu trước thiết kế](18_DATABASE_DECISIONS.md).

## Chuẩn hóa để tránh sai dữ liệu

| Mức | Áp dụng | Sai lệch tránh được |
|---|---|---|
| 1NF | Mỗi người nhận một hàng, mỗi file một biến thể. Không lưu danh sách người nhận dưới dạng CSV hay JSONB | Không phải tách chuỗi để kiểm tra quyền, mỗi recipient có FK riêng |
| 2NF | Với PK (moment_id,user_id), lưu giai đoạn của đúng lượt nhận. Caption thuộc bài, không lặp cho từng bạn | Không có hai caption khác nhau khi tác giả gửi cho hai người |
| 3NF | Tác giả đi qua asset.owner_id, chủ phiên đi qua device.user_id. Delivery không lưu lại token rõ. Mỗi loại dữ liệu có một nguồn cập nhật | Đổi push token không phải sửa mọi delivery, không tạo phiên có user khác chủ thiết bị |
| Ngoại lệ có chủ đích | users.sync_head và sync_floor là trạng thái điều phối có khóa. token_version trên delivery là phiên bản dự kiến khi tạo, khác phiên bản hiện tại. Event và audit giữ mã tương quan ngắn hạn | Phát hiện đích cũ, phân biệt dữ liệu quá hạn và thứ tự ghi |

Không khẳng định mọi bảng log đều chuẩn hóa tuyệt đối như bảng nghiệp vụ. JSONB chỉ dùng cho payload tích hợp có giới hạn và version, không lưu danh sách bạn, file, ảnh Base64 hay bí mật. Metadata kiểm tra và digest là dữ liệu khác với byte ảnh.

## Lựa chọn khóa

| Phương án | Ưu điểm | Chi phí hoặc hạn chế |
|---|---|---|
| UUID v4 | 16 byte, sinh độc lập trước transaction, phù hợp ID công khai và correlation | Khóa ngẫu nhiên giảm locality B-tree. Không dùng độ khó đoán làm quyền |
| UUID v7 | 16 byte, gần thứ tự thời gian nên có thể cải thiện locality | Lộ thời gian gần đúng, không bảo đảm thứ tự commit. Không dựa vào hàm sinh v7 tích hợp trên PostgreSQL 17 |
| BIGINT | 8 byte, phù hợp bộ đếm và cursor theo tài khoản | Sequence toàn cục có thể cấp số trước commit và bỏ lỗ. Cần chuyển sang chuỗi khi qua JSON Web |
| PK ghép | Thể hiện duy nhất tự nhiên của cặp hoặc bộ | FK và truy vấn phải giữ đúng thứ tự cột |

Chọn UUID v4 do backend cấp cho ID độc lập, BIGINT cho seq và version lớn, khóa ghép cho bảng nối và dữ liệu phụ thuộc. Không thêm ID giả nếu PK ghép đã định danh trọn vẹn. Tham khảo [UUID PostgreSQL 17](https://www.postgresql.org/docs/17/datatype-uuid.html) và [RFC 9562](https://www.rfc-editor.org/rfc/rfc9562.html).

## Quy ước vật lý

- Tên bảng danh từ số nhiều và cột snake_case. PK đơn ưu tiên id hoặc chính FK của quan hệ 1–1. Hậu tố _id là định danh, _at và _until là thời điểm, _hash và _digest là giá trị kiểm tra. Tên FK, CHECK và index cố định để đối chiếu catalog.
- TIMESTAMPTZ(3) lưu một instant, không giữ tên múi giờ gốc. Dùng UTC cho phiên DB, chuyển múi giờ ở biên. Lọc ngày theo đầu ngày địa phương đến trước ngày kế tiếp. Q13 cần lưu tên IANA khi thêm streak, không chỉ UTC offset.
- created_at do DB đặt khi insert, không sửa. Hàng có mốc tự nhiên như published_at, started_at hoặc first_viewed_at dùng mốc đó thay cho created_at trùng chức năng. Bảng có updated_at đặt now() khi tạo và backend cập nhật trong mọi đường ghi thực sự thay đổi, kể cả worker. Không giả định default tự chạy lại khi UPDATE. Bảng append-only và hàng chỉ có mốc trạng thái chuyên biệt không cần updated_at.
- Thời gian mặc định trong transaction không dùng làm bằng chứng thứ tự commit. [Đồng bộ](13_REALTIME_SYNCHRONIZATION.md) dùng bộ đếm dưới khóa. Mọi FK bất biến khi đổi ID cha. Hạn dùng và quyền được kiểm tra khi đọc, không chờ batch xóa.

## So sánh cách lưu tình bạn

| Cách | Một cặp A–B | Khi hủy và kết bạn lại | Nhận xét |
|---|---|---|---|
| A · hai cạnh | A→B và B→A | Phải sửa hai hàng nguyên tử và bảo đảm không có cạnh lẻ | Dễ liệt kê một phía nhưng dễ lệch trạng thái |
| B · cặp chuẩn duy nhất suốt đời | low=min(A,B), high=max(A,B) | Mở lại cùng hàng có thể trả lại quyền ảnh cũ | Chỉ phù hợp nếu có thêm cơ chế ghi lịch sử |
| C · một hàng mỗi giai đoạn | Cặp chuẩn cho F1 và F2, mỗi lần có ID riêng | Đóng F1 rồi tạo F2. Quyền gắn F1 không chuyển | Chọn C, kết hợp thứ tự chuẩn của B |

- Request cần hướng gửi, dùng sender_id/receiver_id và unique từng phần theo LEAST, GREATEST khi pending. UNIQUE(sender_id,receiver_id) đơn thuần sẽ bỏ lọt chiều đảo. Với friendship, CHECK low_id < high_id đồng thời loại tự kết bạn. Unique chỉ trên cặp đang mở. Không đặt UNIQUE vô điều kiện cho cặp qua mọi giai đoạn.
- Block có hướng với PK ghép (blocker_id,blocked_id). Một bên gỡ không xóa chặn của bên kia. Mời mới khi còn chặn hoặc đã là bạn bị từ chối. Đóng hàng lịch sử là chuyển một chiều, không cập nhật ended_at về NULL.
- Không ép điều kiện chéo ba bảng bằng CHECK. Mọi luồng ghi khóa cùng hai hàng users trước rồi đọc lại trạng thái. Hai người mời đồng thời chỉ có một pending. Accept và cancel đồng thời chỉ một bên đổi được trạng thái. Xem [TX-02, TX-03, TX-04, TX-12 và TX-13](09_TRANSACTION_CONCURRENCY.md).

## Friendship lifecycle

```mermaid
stateDiagram-v2
    [*] --> None
    None --> Pending: Lời mời hợp lệ đầu tiên
    Pending --> Pending: Lặp hoặc gửi chéo
    Pending --> None: Từ chối hoặc thu hồi
    Pending --> Active: Chấp nhận tạo giai đoạn mới
    Active --> None: Đóng giai đoạn
    Active --> Blocked: Chặn và đóng giai đoạn
    Pending --> Blocked: Chặn và hủy lời mời
    None --> Blocked: Chặn
    Blocked --> Blocked: Còn một chiều chặn
    Blocked --> None: Gỡ hết chặn
```

None, Pending, Active và Blocked là trạng thái suy ra của cặp. Không lưu một cột tổng hợp dễ lệch khỏi các bảng nguồn. Pending đã kết thúc không xóa quyền bằng cách sửa lịch sử đăng. Chính việc đóng F1 làm mọi predicate tham chiếu F1 trả về sai.

## Ba câu hỏi vấn đáp

**Tại sao cần recipient nếu đã có friendship?** Friendship cho biết hai người có thể chia sẻ, recipient chứng minh đã chọn người này cho bài cụ thể. Phải đồng thời có cả hai.

**Tại sao không gửi webhook trong transaction?** PostgreSQL không rollback được HTTP. Ghi outbox cùng thay đổi bảo đảm không có bài đã commit mà mất ý định giao. Bên nhận vẫn phải chống lặp.

**Tại sao không cascade toàn bộ khi xóa tài khoản?** Cascade chỉ biết hàng trong DB. File, cache và công việc đã giao ra ngoài phải dọn có kiểm soát. Đóng quyền ngay, dọn byte và metadata theo thứ tự mới bảo vệ đúng bài của người khác.

[↑ Mục lục database](00_DATABASE_INDEX.md)
