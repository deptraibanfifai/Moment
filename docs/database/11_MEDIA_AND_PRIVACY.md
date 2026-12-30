# 11 · Media và quyền riêng tư

Đề xuất theo Q01–Q04, Q09–Q10. Một file tồn tại trên đĩa không đồng nghĩa với việc có quyền đọc. Ba lớp dữ liệu trả lời ba câu hỏi khác nhau.

- **media_assets** — Ai sở hữu upload, đã kiểm tra xong chưa, khi nào cần dọn?
- **media_variants** — File cụ thể nào có thể đọc, kích thước và checksum của từng bản là gì?
- **moments và moment_recipients** — Đã phát hành chưa, ai được chọn trong giai đoạn quan hệ nào?

## Media upload lifecycle

```mermaid
stateDiagram-v2
    [*] --> pending
    pending --> uploaded: Đủ byte và kiểm sơ bộ
    uploaded --> processing: Worker nhận lease
    processing --> ready: Chốt hai biến thể
    pending --> failed: Gián đoạn
    uploaded --> failed: Định dạng sai
    processing --> failed: Lỗi xử lý
    failed --> pending: Thử lại hợp lệ
    pending --> deleted: Hủy
    uploaded --> deleted: Hủy
    processing --> deleted: Hủy và vô hiệu lease
    failed --> deleted: Bỏ cuộc
    ready --> deleted: Xóa hoặc hết hạn bản nháp
    deleted --> [*]: Dọn byte rồi dọn metadata
```

### Giao thức lưu file

1. Server cấp khóa thao tác U theo người dùng, fingerprint gồm checksum khai báo, thông số crop, loại đích và phiên bản xử lý. Kiểm checksum từ stream trước khi công bố. Không gộp ảnh hai người dựa trên hash. Reserve ID asset và source_key ngẫu nhiên trong vùng private. Không dùng tên file người dùng hoặc URL công khai làm khóa.
2. Ghi file tạm có giới hạn. Kiểm loại thực JPEG/PNG/WebP tĩnh, số frame, 10 MiB và 20 MP đề xuất. Cắt mạng trước khi đủ byte để lại pending có hạn, không có bài. Hỏi trạng thái U trước retry. Chỉ retry cùng dữ liệu khi lease cũ hết và đã dọn key cũ. Nếu thay ảnh hoặc crop tạo ý định mới.
3. Sau khi đóng file hợp lệ, cập nhật uploaded. Worker chuyển processing với lease. Sharp xoay theo EXIF, crop 1:1, tạo display tối đa 1600 và thumbnail tối đa 320 px, không phóng to, loại metadata. Tính checksum, MIME, số byte và kích thước từng bản. Đặt key tách namespace source và variants, chứa ID asset và mã lần xử lý, không ghi đè file của lease khác.
4. Local rename nguyên tử từng file trên cùng filesystem, không có atomic rename cho cả DB lẫn hai file. Sau khi xác minh hai file, TX-16 kiểm lease còn hiện hành, ghi đủ hai biến thể, chuyển ready và chốt U. Thiếu một bản thì không ready. Dọn gốc ngay, chỉ đặt source_key NULL sau khi xác nhận đã mất. Nếu lỗi, hẹn lại cleanup_at kể cả asset đã gắn bài, chỉ dọn file tạm.
5. Trước đăng, kiểm owner, kind=moment, state=ready, hai bản chưa purge, không có bài khác. Asset avatar chỉ gắn hồ sơ đúng chủ, thay avatar trong transaction rồi dọn asset cũ. Không cho dùng cùng asset cho hai mục đích. Biến thể private chỉ mở qua endpoint kiểm quyền, cả khi client dùng Range hoặc yêu cầu 304.
6. Khi dọn quét theo lease, không lấy file đang ghi. GC đối chiếu danh sách key trên đĩa với source_key, storage_key và prefix của lease sống. File mới chưa đủ 1 giờ, không kết nối được DB hoặc không xác nhận được trạng thái thì bỏ qua. Kiểm lại trước unlink. File không tồn tại khi đã xác nhận đúng key coi như thành công. Lưu purged_at từng bản, sau cùng trên asset. Retry và cảnh báo theo [14](14_DATA_LIFECYCLE.md).

**Giới hạn của fingerprint** — Không lưu crop nếu không cần giữ sau xử lý. Đề xuất gửi lại tham số cùng U khi retry. Nếu backend chết sau uploaded và không còn vùng cắt, worker không được tự đoán. Chuyển failed có thể thử lại, yêu cầu client cung cấp lại cùng thông số khớp fingerprint, hoặc dọn khi hết hạn. Một lựa chọn khác cần duyệt là lưu tọa độ chuẩn hóa có thời hạn nếu cần tự phục hồi không cần client.

## Moment lifecycle

```mermaid
stateDiagram-v2
    [*] --> Prepared: Media ready chưa có bài
    Prepared --> Published: Giao dịch đăng thành công
    Prepared --> Abandoned: Hủy trước đăng
    Published --> Published: Thu hồi riêng một người
    Published --> Revoked: Xóa bài hoặc chủ bị khóa
    Revoked --> BytesRemoved: Xóa hết biến thể
    BytesRemoved --> [*]: Hard delete metadata
    Abandoned --> [*]
```

Trạng thái bài được suy ra, không lưu thêm enum trùng với deleted_at, trạng thái tác giả và asset. Khi xóa tài khoản, policy khóa ngay cả các bài chưa được worker quét đánh dấu. Đọc ảnh bắt buộc tham chiếu bài hoặc hồ sơ, không cho truy cập bằng assetId trần. Chủ có quyền preview asset chưa gắn của chính mình theo tuyến riêng, không biến tuyến này thành cách xem lại bài đã xóa.

## Snapshot và predicate đọc

TX-05 chốt tập các cặp **(recipientId, friendshipId)** do màn hình lựa chọn đã xem lại. Server tự tra lại cả hai đầu. Không thêm người mới khi bấm tất cả. Client đưa ID cũ sau khi quan hệ đổi thì gửi lại từ đầu. Dùng một truy vấn kiểm quyền thống nhất hoặc một snapshot nhất quán cho mỗi quyết định đọc.

1. Phiên người đọc hợp lệ, cả chủ media và người đọc active. Bài chưa deleted. Asset thuộc loại moment, ready, chưa bị xóa. Biến thể được yêu cầu chưa purge.
2. Nếu người đọc là chủ asset thì cho xem bài. Nếu không, phải tồn tại recipient đúng PK (bài, người đọc), join **bằng friendship_id đã lưu**, cặp low/high của hàng đó khớp chính xác chủ và người đọc, ended_at NULL và không có block theo bất kỳ chiều nào.
3. Từ chối mặc định. Chi tiết, lịch sử, thumbnail, tải file, widget, deep link và tương tác đều dùng predicate này. Chỉ tác giả có quyền xóa và xem danh sách viewer còn hợp lệ. Reaction/view đòi người nhận, không cho tác giả tự ghi. Không có phiên trả 401, thiếu quyền đọc đối tượng trả 404 như không tồn tại. Không tin payload socket hay bộ nhớ đệm.

### Chứng minh với năm người bạn

A có bạn B, C, D, E, F. P dùng asset X1 do A sở hữu. Chỉ có hai bộ khóa (P,B,F1), (P,C,F2).

| Mốc | A | B | C | D, E, F | Người ngoài hoặc bạn mới G | Lý do |
|---|---|---|---|---|---|---|
| Gửi thành công | Có | Có | Có | Không | Không | Đúng tập đã chốt |
| B hủy bạn | Có | Không | Có | Không | Không | F1 đóng |
| B kết bạn lại bằng F3 | Có | Không | Có | Không | Không | P vẫn tham chiếu F1 |
| C chặn rồi bỏ chặn A | Có | Không | Không | Không | Không | F2 đã đóng, không tự phục hồi |
| A xóa P | Không | Không | Không | Không | Không | Chặn cấp quyền mới ngay cả khi file chưa xóa |

## Moment permission revocation

```mermaid
sequenceDiagram
    actor B as Bình
    participant N as NestJS
    participant P as PostgreSQL
    participant W as Widget và ứng dụng
    B->>N: Hủy bạn với An
    N->>P: Khóa cặp và đóng F1
    N->>P: Ghi invalidation và outbox cùng transaction
    P-->>N: Commit
    B->>N: Mở lại thumbnail của P
    N->>P: Kiểm recipient gắn F1
    P-->>N: Giai đoạn đã đóng
    N-->>B: Không khả dụng
    N-->>W: Đề nghị xóa cache khi online
    W->>N: Đồng bộ lại trước khi hiển thị
```

Widget không tạo view. Cache private gắn thế hệ tài khoản, hạn đề xuất 15 phút. Thu hồi hoặc logout thì xóa file và yêu cầu render ô trống. Offline, launcher giữ ảnh cũ, ảnh chụp màn hình và stream đang truyền có thể còn byte. Chỉ bảo đảm chặn lần cấp quyền mới sau commit, không hứa xóa từ xa mọi bản sao.

[↑ Mục lục database](00_DATABASE_INDEX.md)
