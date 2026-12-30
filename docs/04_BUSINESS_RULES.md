# 04 · Quy tắc nghiệp vụ và vòng đời quyền

**X** là ràng buộc chủ dự án đã xác nhận. **Đ** là phương án cụ thể đang chờ duyệt. Mọi mốc thời gian do server quyết định. Giao diện có thể giải thích sớm nhưng backend có quyết định cuối.

## Danh tính và phiên

| Mã | Loại | Quy tắc |
|---|---|---|
| BR-AUTH-001 | Đ | Email bỏ khoảng trắng ngoài, so sánh không phân biệt hoa thường, không tự bỏ dấu chấm hoặc phần +. Tài khoản chờ chỉ được xác minh, yêu cầu gửi lại hoặc khởi động lại sau hết hạn. |
| BR-AUTH-002 | Đ | Mã gắn một mục đích và một thử thách, dùng một lần trong 5 phút kể từ phát hành. Sai 5 lần khóa thử thách. Gửi lại cách 60 giây, vô hiệu mã cũ. Không phân biệt email tồn tại trong phản hồi khôi phục. |
| BR-AUTH-003 | X | Mỗi thiết bị quản lý phiên riêng, có thể thu hồi. Không lưu refresh token dạng rõ trong cơ sở dữ liệu. |
| BR-AUTH-004 | Đ | Refresh xoay vòng theo từng phiên. Dùng lại token đã xoay làm thu hồi họ token của phiên đó. Logout hiện tại không ảnh hưởng thiết bị khác. Reset mật khẩu thu hồi tất cả. |
| BR-AUTH-005 | Đ | Xóa tài khoản sau xác thực lại khóa ngay mọi phiên, đường đọc nội dung của tác giả, tư cách nhận, lời mời, tác vụ chờ và đăng ký push. Xóa liên kết xã hội và dữ liệu cá nhân theo [lịch dọn](10_SECURITY_AND_PRIVACY.md). Không xóa ảnh của bạn khác. |
| BR-PROFILE-001 | Đ | Username 3–24 ký tự a–z, 0–9 và _, chuẩn hóa chữ thường, duy nhất khi ghi đồng thời. Tên hiển thị không duy nhất. Tìm chính xác username đã bật tìm kiếm, không trả email, bio hoặc danh sách bạn. |
| BR-PROFILE-002 | Đ | Người lạ được tìm thấy chỉ thấy username và tên hiển thị. Avatar, bio chỉ cho chính chủ và bạn hiện tại. Tùy chọn tắt lời mời chặn yêu cầu mới, không tự hủy yêu cầu đang chờ. |

## Bạn bè

| Mã | Loại | Quy tắc |
|---|---|---|
| BR-FRIEND-001 | Đ | Không tự mời. Hai chiều dùng chung một cặp định danh sắp thứ tự. Serialize thao tác trên cặp, kiểm tra trạng thái trong giao dịch. |
| BR-FRIEND-002 | Đ | Gửi lặp cùng chiều trả lời mời đang chờ, không thêm bản ghi hoặc thông báo. Gửi chéo đồng thời giữ yêu cầu commit đầu tiên. Bên còn lại thấy yêu cầu đến và phải bấm chấp nhận. |
| BR-FRIEND-003 | Đ | Chỉ người nhận được chấp nhận hoặc từ chối, chỉ người gửi được thu hồi. Chỉ chuyển từ đang chờ. Nếu thao tác cạnh tranh đã thắng, báo xung đột và tải lại. |
| BR-FRIEND-004 | Đ | Hủy bạn đóng quan hệ và thu hồi vĩnh viễn các lượt nhận cũ giữa cặp. Kết bạn lại mở quan hệ mới, không phục hồi ảnh cũ. Ảnh của chính tác giả và người nhận khác vẫn còn. |
| BR-FRIEND-005 | Đ | Một bên chặn thì hủy quan hệ và lời mời, ngừng tìm thấy, gửi, xem chéo, chat, push và ghim hai chiều. Ẩn cả phản hồi và thông tin đã xem giữa hai người. Không thông báo danh tính người chặn. |
| BR-FRIEND-006 | Đ | Mỗi bên chỉ gỡ chặn của chính mình. Còn một chiều chặn vẫn bị chặn. Gỡ hết trở về chưa là bạn. Link và QR chỉ mở xác nhận, không vượt chặn hay tự kết bạn. |

### Friendship State Diagram

```mermaid
stateDiagram-v2
    [*] --> None
    None --> Pending: Gửi lời mời
    Pending --> Pending: Lặp hoặc chéo
    Pending --> Friends: Người nhận đồng ý
    Pending --> None: Từ chối hoặc thu hồi
    Friends --> None: Hủy bạn và đóng quyền cũ
    None --> Blocked: Chặn
    Pending --> Blocked: Chặn
    Friends --> Blocked: Chặn
    Blocked --> Blocked: Còn chiều chặn
    Blocked --> None: Gỡ hết chặn
```

## Media, gửi và quyền đọc

| Mã | Loại | Quy tắc |
|---|---|---|
| BR-MEDIA-001 | X | Media luôn private. Backend kiểm tra quyền trên mỗi biến thể. Không cấp URL công khai vĩnh viễn. |
| BR-MEDIA-002 | Đ | Một ảnh tĩnh JPEG, PNG hoặc WebP, tối đa 10 MiB và 20 MP. Không cho ảnh động, SVG hoặc file không giải mã được. Xoay đúng hướng trước khi cắt vuông, không phóng to, cạnh lớn nhất 1600 px, thumbnail 320 px. Mã hóa lại bỏ metadata. |
| BR-MEDIA-003 | Đ | Mất mạng giữ nháp trong phiên nếu còn dữ liệu. Hỏi trạng thái bằng mã thao tác trước khi gửi lại. Hủy chỉ bỏ media chưa gắn bài. Nếu đã đăng thì phải dùng xóa Moment. |
| BR-MOMENT-001 | Đ | Một lần gửi dùng đúng một media sẵn sàng, chưa gắn bài, thuộc người gửi. Caption tùy chọn tối đa 200 cụm ký tự hiển thị, emoji tính theo grapheme, màu/nền chọn từ bảng có sẵn. |
| BR-MOMENT-002 | Đ | Người nhận là tập ID duy nhất khác tác giả, không rỗng. “Tất cả” đóng băng danh sách đã xem lại. Server không tự thêm bạn mới. Nếu bất kỳ người đã chọn không còn hợp lệ, từ chối toàn bộ, cho chọn lại, không âm thầm gửi một phần. |
| BR-MOMENT-003 | Đ | Tác giả đang hoạt động đọc được bài còn hiệu lực của mình. Người khác phải đang hoạt động, có lượt nhận ban đầu chưa thu hồi, quan hệ gốc còn hiệu lực và không có chặn hai chiều. Kiểm tra giống nhau cho chi tiết, thumbnail, tìm kiếm, widget và trích dẫn. |
| BR-MOMENT-004 | Đ | Chỉ tác giả được xóa toàn bài hoặc xem danh sách đã xem còn hợp lệ. Người nhận không thấy người nhận khác. Không được phép và không tồn tại cùng trả 404 khi tra cứu đối tượng, thiếu phiên trả 401. |
| BR-MOMENT-005 | Đ | Xóa làm bài vô hình ngay khi commit, phát tín hiệu thu hồi và dọn byte sau. Không cho khôi phục bằng retry. Hủy bạn chỉ thu hồi từng lượt nhận, không đổi trạng thái chung của bài. |
| BR-MOMENT-006 | Đ | Lịch sử gồm bài mình gửi và được phép nhận, sắp giảm dần theo thời điểm server rồi ID. Ngày địa phương chuyển thành khoảng UTC nửa mở từ đầu ngày tới đầu ngày kế tiếp. |

### Moment Lifecycle State Diagram

Các trạng thái đầu là lần chuẩn bị media. Bài chỉ tồn tại sau lần đăng thành công. Mốc chờ hẹn giờ thuộc backlog.

```mermaid
stateDiagram-v2
    [*] --> Draft
    Draft --> Uploading: Chọn và cắt
    Uploading --> Draft: Lỗi có thể thử lại
    Uploading --> Ready: Kiểm tra và xử lý xong
    Uploading --> Discarded: Hủy
    Ready --> Discarded: Bỏ hoặc hết hạn
    Ready --> Published: Chốt quyền và commit
    Ready --> Scheduled: Đặt lịch bản 2.0
    Scheduled --> Published: Đến hạn và kiểm tra lại
    Scheduled --> Discarded: Hủy hoặc quyền không hợp lệ
    Published --> Revoked: Xóa bài hoặc tài khoản
    Revoked --> Purged: Dọn file thành công
    Purged --> [*]
    Discarded --> [*]
```

## Tương tác, đồng bộ và mở rộng

| Mã | Loại | Quy tắc |
|---|---|---|
| BR-LIVE-001 | Đ | Người nhận mở chi tiết, ảnh hiển thị thành công ở foreground mới ghi nhận lần xem đầu. Thumbnail, widget, push, tải trước và tác giả tự xem không tính. |
| BR-LIVE-002 | Đ | Mỗi người nhận có một reaction hiện hành trên bài. Gửi cùng emoji không sinh thêm sự kiện, đổi thay thế, gỡ lặp thành công. Chỉ tác giả và chủ reaction thấy phản hồi này. |
| BR-LIVE-003 | Đ | Mỗi thiết bị bỏ eventId trùng, bỏ phiên bản đối tượng cũ. Khi không biết đã bỏ sót gì, lấy lại quyền và dữ liệu qua REST. Thu hồi thắng dữ liệu cache cũ. |
| BR-AUTO-001 | X | Lỗi n8n không làm thất bại bài đã commit. Backend chịu trách nhiệm phân quyền và lưu trạng thái bền vững. |
| BR-AUTO-002 | Đ | Trước khi thông báo, kiểm tra lại quyền, phiên, tùy chọn và đối tượng còn hiệu lực. Thông báo quá hạn hoặc bị thu hồi chuyển sang bỏ qua. |
| BR-WIDGET-001 | Đ | Mặc định ẩn. Khi bật, chỉ hiện thumbnail được phép gần nhất. Mất quyền hoặc logout xóa cache, bỏ ghim, yêu cầu vẽ lại. Nếu chưa xác minh lại khi hết hạn thì dùng ô trống. Không hứa xóa snapshot trên thiết bị offline tức thời. |
| BR-CHAT-001 | Đ | Chỉ bạn hiện tại có thể đọc và gửi trong hội thoại đang hoạt động. Trích dẫn mất quyền chỉ hiện ô trống, không chép lại ảnh hoặc caption. |
| BR-MEM-001 | Đ | Một ngày hợp lệ khi mỗi người gửi ít nhất một bài có người kia trong tập nhận, không tính reaction. Chốt lúc 00 giờ theo múi giờ IANA cố định khi tạo quan hệ, mặc định Asia/Ho_Chi_Minh. Thiếu một phía reset, đủ cả hai cộng một lần. |
| BR-MEM-002 | Đ | Lưu kết quả theo ngày đã chốt, không tính lại vì xóa ảnh sau chốt. Hủy quan hệ đóng streak. Album và kỷ niệm luôn lọc theo quyền hiện tại. Ngày 29/2 chỉ nhắc vào năm có ngày tương ứng. |
| BR-ADV-001 | Đ | Hẹn giờ giữ riêng media tới hạn, kiểm tra lại tập đã chọn lúc phát hành. Không còn đủ quyền thì hủy và báo riêng tác giả. Xem một lần chỉ kiểm soát lượt cấp từ server. Vị trí luôn cần opt-in riêng. |

[↑ Mục lục](INDEX.md)
