# 02 · Đặc tả yêu cầu phần mềm

**Phạm vi xác nhận** — M0–M11, nền tảng, công nghệ và ba đích phát hành theo yêu cầu chủ dự án. Bảng dưới chuẩn hóa chức năng thành kết quả có thể kiểm tra. Chi tiết như cách phân trang, điều kiện thu hồi và giới hạn là **đề xuất** theo [quy tắc](04_BUSINESS_RULES.md). Dấu + đánh dấu chức năng bổ sung hoặc có điều kiện, chưa cam kết.

**Đọc cột mốc** — C là bản demo tối thiểu đề xuất, A là phần thêm để đạt 1.0, V thuộc 1.5, L chỉ thuộc backlog 2.0. Bản 1.0 gồm C và A. Việc chia C/A và xếp các tính năng chưa ấn định bản phát hành cần chủ dự án duyệt. Mã giữ nguyên khi đổi mốc. Ánh xạ hành trình ở [03](03_USE_CASES.md), nghiệm thu ở [11](11_TESTING_STRATEGY.md).

## M0 · Project Foundation

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-BASE-001 | C | Chuẩn bị monorepo, tách cấu hình theo môi trường và kiểm tra biến bắt buộc khi khởi động. |
| FR-BASE-002 | C | Chuẩn hóa format, lint, kiểm thử, quản lý dependency và lockfile cho cả hai ứng dụng. |
| FR-BASE-003 | C | Ghi log có requestId và ánh xạ ngoại lệ sang lỗi API an toàn, nhất quán. |
| FR-BASE-004 | C | Công bố hợp đồng REST có phiên bản bằng Swagger/OpenAPI và mẫu phản hồi phân trang. |
| FR-BASE-005 | C | Tạo theme Material 3, điều hướng có kiểm tra phiên và thành phần dùng chung cho biểu mẫu, ảnh, trạng thái tải/lỗi. |

## M1 · Authentication

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-AUTH-001 | C | Đăng ký bằng email và mật khẩu, chưa cấp quyền xem ảnh khi chưa xác minh. |
| FR-AUTH-002 | C | Gửi, gửi lại và kiểm tra OTP xác thực email qua n8n, xử lý hết hạn và sai mã. |
| FR-AUTH-003 | C | Đăng nhập bằng email đã xác minh, tạo phiên riêng trên từng thiết bị. |
| FR-AUTH-004 | C | Đăng xuất phiên hiện tại và xóa trạng thái riêng trên thiết bị. |
| FR-AUTH-005 | A | Yêu cầu khôi phục mật khẩu qua email với phản hồi không tiết lộ tài khoản. |
| FR-AUTH-006 | A | Xác nhận mã khôi phục, đặt mật khẩu mới và vô hiệu các phiên cũ. |
| FR-AUTH-007 | C | Làm mới JWT access token bằng refresh token xoay vòng. |
| FR-AUTH-008 | A | Xem danh sách phiên nhiều thiết bị và nhận biết phiên hiện tại. |
| FR-AUTH-009 | A | Thu hồi phiên được chọn hoặc mọi phiên khác. |
| FR-AUTH-010 | A | Xác thực lại để xóa tài khoản và thu hồi quyền truy cập. |

## M2 · User Profile

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-PROFILE-001 | C | Đặt và kiểm tra username duy nhất. |
| FR-PROFILE-002 | C | Xem và chỉnh sửa tên hiển thị, thông tin cơ bản của chính mình. |
| FR-PROFILE-003 | A | Đổi hoặc gỡ avatar qua quy trình xử lý ảnh riêng tư. |
| FR-PROFILE-004 | A | Sửa bio, hiển thị theo quyền của người xem. |
| FR-PROFILE-005 | A | Điều chỉnh quyền tìm thấy hồ sơ và khả năng nhận lời mời. |
| FR-PROFILE-006 | A | Quản lý thiết bị từ hồ sơ, liên kết đến quản lý phiên. |
| FR-PROFILE-007 | A | Đặt tùy chọn thông báo theo loại và thiết bị. |
| FR-PROFILE-008 | C | Chọn Light Mode, Dark Mode hoặc theo hệ thống. |

## M3 · Friend Management

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-FRIEND-001 | C | Tìm theo username, chỉ hiện hồ sơ tối thiểu được phép. |
| FR-FRIEND-002 | C | Gửi yêu cầu kết bạn và thấy trạng thái chờ. |
| FR-FRIEND-003 | C | Chấp nhận lời mời đến để tạo quan hệ hai chiều. |
| FR-FRIEND-004 | C | Từ chối lời mời đến. |
| FR-FRIEND-005 | C | Thu hồi lời mời đã gửi khi còn chờ. |
| FR-FRIEND-006 | C | Hủy kết bạn và dừng quyền chia sẻ giữa hai bên. |
| FR-FRIEND-007 | C | Chặn người khác, ẩn nội dung và ngăn tương tác hai chiều. |
| FR-FRIEND-008 | C | Bỏ chặn mà không tự phục hồi quan hệ. |
| FR-FRIEND-009 | C | Xem, phân trang danh sách bạn bè và lời mời đến/đi. |
| FR-FRIEND-010 | V | Tạo và quét QR để mở luồng gửi lời mời. |
| FR-FRIEND-011 | V | Tạo, chia sẻ và thu hồi đường dẫn mời có hạn sử dụng. |

## M4 · Camera & Media

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-MEDIA-001 | C | Xin quyền camera khi cần và chụp ảnh trực tiếp. |
| FR-MEDIA-002 | A | Chuyển camera trước/sau nếu có nhiều camera. |
| FR-MEDIA-003 | A | Điều khiển flash nếu phần cứng và API hỗ trợ. |
| FR-MEDIA-004 | C | Chọn một ảnh từ thư viện hoặc bộ chọn file. |
| FR-MEDIA-005 | C | Xem trước, chụp lại hoặc bỏ bản nháp. |
| FR-MEDIA-006 | C | Cắt vuông 1:1 và xác nhận vùng ảnh trước khi gửi. |
| FR-MEDIA-007 | C | Nén ảnh và giới hạn kích thước hiển thị ở backend. |
| FR-MEDIA-008 | C | Sửa orientation trước khi cắt và loại EXIF, nhất là GPS, khi mã hóa lại. |
| FR-MEDIA-009 | C | Xác minh định dạng thực, dung lượng và số pixel, từ chối dữ liệu không an toàn. |
| FR-MEDIA-010 | C | Tạo thumbnail và lưu các bản ảnh ở vùng private. |
| FR-MEDIA-011 | A | Hủy upload đang chạy và thu gom bản tạm. |
| FR-MEDIA-012 | C | Thử lại sau mất mạng mà không tạo bài trùng. |

## M5 · Moment

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-MOMENT-001 | C | Đăng từ media sẵn sàng của chính mình và hiển thị xác nhận thành công. |
| FR-MOMENT-002 | C | Thêm caption văn bản có emoji. |
| FR-MOMENT-003 | A | Chọn màu chữ và nền caption có độ tương phản phù hợp. |
| FR-MOMENT-004 | C | Gửi tới toàn bộ tập bạn đã xem lại trước lúc xác nhận. |
| FR-MOMENT-005 | C | Chọn chính xác một người nhận. |
| FR-MOMENT-006 | C | Chọn nhiều bạn cụ thể, bỏ chọn trước khi gửi. |
| FR-MOMENT-007 | C | Xem lịch sử đã gửi và nhận có phân trang. |
| FR-MOMENT-008 | C | Mở chi tiết và xem thời điểm đăng theo múi giờ hiển thị. |
| FR-MOMENT-009 | C | Chủ ảnh xóa Moment và thu hồi ảnh ở mọi đường đọc. |
| FR-MOMENT-010 | A | Chủ ảnh xem danh sách người thực sự mở ảnh. |
| FR-MOMENT-011 | A | Lọc lịch sử theo người gửi. |
| FR-MOMENT-012 | A | Lọc theo khoảng ngày địa phương. |
| FR-MOMENT-013 | V | Duyệt Calendar View và mở ảnh trong ngày. |

## M6 · Realtime & Reaction

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-LIVE-001 | A | Kết nối Socket.IO bằng phiên được xác thực và ngắt khi phiên hết hiệu lực. |
| FR-LIVE-002 | A | Nhận tín hiệu Moment mới, cập nhật lịch sử mà không tải lại toàn trang. |
| FR-LIVE-003 | C | Gửi hoặc đổi một emoji trên ảnh còn quyền. |
| FR-LIVE-004 | C | Thu hồi reaction của mình. |
| FR-LIVE-005 | A | Đánh dấu đã xem khi mở chi tiết và đồng bộ cho tác giả. |
| FR-LIVE-006 | A | Kết nối lại có backoff, bù thay đổi sau mất mạng bằng REST. |
| FR-LIVE-007 | A | Loại sự kiện lặp hoặc cũ, hội tụ giữa các thiết bị. |

## M7 · Chat

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-CHAT-001 | V | Phản hồi riêng từ màn hình ảnh tới tác giả. |
| FR-CHAT-002 | V | Gửi tin nhắn văn bản trong hội thoại hai người. |
| FR-CHAT-003 | V | Trích dẫn Moment dưới dạng tham chiếu có kiểm tra quyền khi mở. |
| FR-CHAT-004 | V | Đánh dấu đã đọc theo hội thoại. |
| FR-CHAT-005 | V | Duyệt lịch sử hội thoại theo trang. |

## M8 · Notifications

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-NOTIFY-001 | A | Nhận thông báo có Moment mới qua n8n và kênh được phép. |
| FR-NOTIFY-002 | A | Nhận thông báo lời mời kết bạn. |
| FR-NOTIFY-003 | A | Nhận thông báo reaction mới. |
| FR-NOTIFY-004 | V | Nhận thông báo tin nhắn riêng. |
| FR-NOTIFY-005 | A | Đăng ký, cập nhật và thu hồi Device Token theo phiên và thiết bị. |
| FR-NOTIFY-006 | A | Bật/tắt thông báo và tôn trọng quyền của hệ điều hành. |
| FR-NOTIFY-007 | A | Mở đúng nội dung bằng deep link, kiểm tra lại quyền sau đăng nhập. |
| FR-NOTIFY-008 | A+ | Duyệt hộp thông báo trong ứng dụng và đánh dấu đã đọc kể cả khi tắt push. |

## M9 · Home Screen Widget

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-WIDGET-001 | A | Thêm và bật Android App Widget cơ bản cho ảnh nhận gần nhất hoặc trạng thái trống. |
| FR-WIDGET-002 | A | Đồng bộ thumbnail riêng tư sang vùng dùng chung có hạn, xóa khi mất quyền. |
| FR-WIDGET-003 | A | Yêu cầu cập nhật từ foreground hoặc background khi hệ điều hành cho phép. |
| FR-WIDGET-004 | A | Chạm widget mở đúng Moment qua deep link đã kiểm tra. |
| FR-WIDGET-005 | V | Hỗ trợ nhiều kích thước và cấu hình riêng từng widget. |
| FR-WIDGET-006 | V | Ghim một người bạn và chỉ hiện ảnh còn quyền từ người đó. |
| FR-WIDGET-007 | V | Cung cấp phiên bản iOS dùng WidgetKit và App Group. |

## M10 · Streak & Memories

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-MEM-001 | V | Tính streak hai chiều giữa một cặp bạn. |
| FR-MEM-002 | V | Chốt ngày theo múi giờ cặp, reset khi không đủ điều kiện. |
| FR-MEM-003 | V | Xem lịch sử streak, mốc cao nhất và hiện tại. |
| FR-MEM-004 | V | Nhắc trước hạn khi người dùng bật. |
| FR-MEM-005 | V | Xem tổng hợp kỷ niệm theo tháng. |
| FR-MEM-006 | V | Xem ảnh cùng ngày năm trước nếu còn quyền. |
| FR-MEM-007 | V | Tạo album tự động theo thời gian, không nhân bản media. |
| FR-MEM-008 | V | Xem thống kê tương tác cá nhân. |

## M11 · Advanced Features

| Mã | Mốc | Hành vi quan sát được |
|---|---|---|
| FR-ADV-001 | L | Hỗ trợ video ngắn với giới hạn riêng. |
| FR-ADV-002 | L | Hẹn giờ gửi, đổi hoặc hủy lịch trước khi phát hành. |
| FR-ADV-003 | L | Đánh dấu nội dung chỉ mở một lần với giới hạn chống sao chép được giải thích. |
| FR-ADV-004 | L | Tạo Time Capsule chỉ mở được khi đến hạn. |
| FR-ADV-005 | L | Gợi ý caption theo thời tiết. |
| FR-ADV-006 | L | Thêm caption theo vị trí sau đồng ý rõ ràng. |
| FR-ADV-007 | L | Tạo video recap bằng FFmpeg. |
| FR-ADV-008 | L | Đa ngôn ngữ cho giao diện và thông báo. |
| FR-ADV-009 | L+ | Thử cá nhân hóa hoặc AI nếu có lợi ích, ngân sách và cơ chế đồng ý riêng. |

## Yêu cầu phi chức năng

Các ngưỡng số là mục tiêu thử nghiệm đề xuất trên máy hiện tại, chưa phải kết quả đo hay SLA. [Chiến lược kiểm thử](11_TESTING_STRATEGY.md) quy định cách đo.

| Mã | Tiêu chí kiểm chứng |
|---|---|
| NFR-01 · Riêng tư | Mọi yêu cầu tải ảnh, thumbnail, xem và tương tác phải qua kiểm tra backend. Không rò nội dung qua log, push hay đường dẫn tĩnh. |
| NFR-02 · Nhất quán | Retry cùng ý định chỉ có một kết quả nghiệp vụ. Thiết bị bị mất sự kiện hội tụ sau đồng bộ thành công. |
| NFR-03 · Khả dụng | Khi n8n dừng 10 phút, đăng nhập tài khoản đã xác minh, gửi và đọc ảnh vẫn chạy. Tác vụ quá hạn không hồi sinh khi khởi động lại. |
| NFR-04 · Hiệu năng | Với 10 người đồng thời trên mạng nội bộ, p95 API danh sách 20 mục dưới 500 ms, xử lý ảnh JPEG 3 MiB dưới 3 giây ở một tác vụ Sharp, đo riêng thời gian truyền. |
| NFR-05 · Trải nghiệm | Không tràn ngang ở 320–1440 px, hỗ trợ chữ 200%, bàn phím, nhãn đọc màn hình, hai theme và từ chối quyền. |
| NFR-06 · Vận hành | Có thể truy một lỗi qua requestId/eventId mà không biết nội dung. Theo dõi tuổi outbox, dung lượng, lỗi xử lý và diễn tập khôi phục trước dữ liệu thật. |
| NFR-07 · Khả chuyển | Flutter tách adapter Web/native, NestJS thay kho local bằng S3-compatible mà không đổi hợp đồng đọc private. |
| NFR-08 · Tài nguyên | Một tiến trình API, giới hạn công việc ảnh, cảnh báo khi ổ trống dưới 10 GiB. Không yêu cầu chạy đồng thời IDE nặng, emulator và toàn bộ dịch vụ. |

## Ngoài phạm vi nghiệm thu

Không phát hành iOS khi chưa kiểm thử trên macOS, không cam kết widget tức thời, không bảo đảm thu hồi ảnh đã chụp màn hình. Không mở API công khai cho khách xem ảnh. Thiết kế dữ liệu chi tiết sẽ được xem xét riêng.

[↑ Mục lục](INDEX.md)
