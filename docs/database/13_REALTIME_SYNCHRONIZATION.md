# 13 · Realtime và đồng bộ nhiều thiết bị

**Đề xuất Q06.** PostgreSQL lưu sự thật, Socket.IO chỉ báo có thay đổi. [Socket.IO mặc định có thể mất sự kiện](https://socket.io/docs/v4/delivery-guarantees/). Client không dùng thông điệp đến sau cùng để tự quyết quyền.

## So sánh lựa chọn

| Cách | Ưu điểm | Điểm gãy |
|---|---|---|
| Tải snapshot mới khi mở hoặc reconnect | Ít bảng, đủ demo nhỏ | Phải xóa cache cũ trước tải, tốn băng thông, bỏ qua thu hồi ở trang chưa tải lại nếu chỉ làm mới trang đầu |
| Lọc theo updated_at hay BIGSERIAL | Có vẻ dễ phân trang | Transaction có ID nhỏ commit muộn. Bản hard delete không còn để lọc |
| Dùng chung outbox | Giảm ghi ban đầu | Retry không phản ánh thứ tự commit, một sự kiện có nhiều đích và con, payload nội bộ không dành cho client |
| sync_events riêng theo tài khoản | Có dấu xóa và cursor có thể chứng minh không nhảy qua commit của cùng user | Tốn fan-out ghi và phải khóa theo user. Chọn cho 1.0 sau demo |

## Phản ví dụ và cách cấp cursor

Giao dịch X lấy ID 41 rồi chờ. Y lấy 42 và commit. Client đọc đến 42. X commit sau đó, truy vấn lớn hơn 42 sẽ không bao giờ thấy 41. Timestamp tạo lúc bắt đầu và UUID v7 cũng có vấn đề này. [PostgreSQL không rollback sequence](https://www.postgresql.org/docs/17/transaction-iso.html).

Thay vào đó, dưới cùng transaction nghiệp vụ, khóa users của các tài khoản cần cập nhật theo UUID tăng dần. Giữ khóa đến commit. Tăng sync_head từng tài khoản cho từng thay đổi, insert sync_events với (user_id, seq) và event_id riêng cho mỗi thay đổi logic. Rollback bỏ cả tăng lẫn insert. X đang giữ khóa của B thì Y không thể cấp số tiếp theo cho B trước khi X kết thúc. Hai user không liên quan có thể commit độc lập. Không yêu cầu thứ tự toàn cục.

Một sự kiện có thể chung ID với outbox nếu chỉ một thay đổi trên mỗi user. Nếu một nghiệp vụ thay đổi nhiều tài nguyên trên cùng user thì cấp event_id riêng cho từng dòng hoặc một invalidate bao trùm. version của Moment hoặc reaction lấy từ hàng nguồn. Đối tượng không có version riêng dùng seq cục bộ cho invalidation, không so sánh version giữa hai loại. Không phát payload ảnh hoặc dữ liệu đã mất quyền.

## Hợp đồng REST đề xuất

1. Kiểm tra JWT và phiên, lấy chủ từ server. Cursor opaque gắn user, phiên bản định dạng và seq, truyền BIGINT dưới dạng chuỗi để không mất chính xác trên Web. Không nhận tùy ý user_id từ máy khách. Mỗi thiết bị giữ cursor riêng theo tài khoản, không dùng một last_seen chung trên server.
2. Lần đầu hoặc cursor không hợp lệ, yêu cầu reset. Đọc snapshot ngắn ở REPEATABLE READ lấy trang đầu và sync_head từ cùng snapshot. Không giữ transaction giữa các request. Xóa cache tài khoản trước khi thay thế, tải thêm trang lịch sử bằng cursor riêng, không đưa kết quả cũ về sau khi đã xử lý remove. Mọi lần cấp byte đều kiểm quyền mới.
3. Mở socket đã xác thực và đệm tín hiệu trước lúc lấy snapshot. Khi resume, kết nối lại có backoff, gọi REST kể cả khi không nhận event. Trong mỗi lượt đọc cùng snapshot, lấy floor, head và các hàng có seq lớn hơn cursor, không quá mốc head của đợt, theo seq tăng dần. Giới hạn đề xuất 100 hàng/trang. Nếu cursor dưới floor, vượt head, có lỗ hổng hoặc sai chủ thì full reset.
4. Mỗi hàng được chiếu lại qua policy hiện tại. Mất quyền trả remove theo ID đã biết hoặc invalidate cả phạm vi, không đưa chi tiết cũ vào response. Dù bỏ qua event trùng vẫn tiến cursor qua **tiền tố liên tục** đã xử lý. Nếu lỗi giữa trang, dùng lại cursor cũ và upsert an toàn. Không nhảy thẳng tới head khi còn trang.
5. Lưu cursor sau khi áp dụng an toàn dữ liệu tương ứng, lý tưởng trong cùng transaction local. Nếu chỉ giữ cache trong RAM thì reload phải bắt đầu bằng snapshot thay vì dùng cursor rời. Sau khi đuổi kịp mốc, xử lý tín hiệu đệm bằng lượt REST kế. So event_id và version, bỏ response HTTP cũ bằng số thế hệ phiên hoặc bộ lọc.
6. Hủy quan hệ tạo invalidate cho cả hai phía theo giai đoạn, không cần sinh một dòng cho từng ảnh cũ. Xóa bài tạo remove cho người nhận cũ và tác giả. Xóa user ưu tiên deny bằng policy. Nếu fan-out lớn, khóa user trước, lưu công việc invalidation bền vững rồi phát theo lô. Trước khi hiển thị ảnh cache sau khi mở lại luôn đối chiếu quyền.

## Dọn và đo

Đề xuất giữ 7 ngày. Khóa hàng user, chỉ xóa **tiền tố liên tục** đủ tuổi và nâng sync_floor đến seq cuối bị xóa cùng transaction. Không xóa rời rạc theo timestamp. Ví dụ floor=40, head=60, cursor 40 nhận từ 41, cursor 39 cần reset. Khi dọn song song với đọc, snapshot một trang phải nhất quán, trang kế có thể yêu cầu reset.

Đo số dòng sinh mỗi bài, thời gian chờ khóa tài khoản, tỷ lệ reset và độ trễ hội tụ. Demo ít người có thể dùng snapshot và không ghi log. Nếu chuyển sang gia tăng cần buộc client cũ lấy lại snapshot. Đây là ranh giới mở rộng có chủ đích, chưa cần Redis hoặc Kafka.

[↑ Mục lục database](00_DATABASE_INDEX.md)
