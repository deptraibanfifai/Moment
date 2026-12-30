# 11 · Chiến lược kiểm thử và nghiệm thu

**Đề xuất, chưa chạy test ứng dụng.** Mỗi đợt triển khai sau này ghi phiên bản, môi trường, dữ liệu giả, bước tái hiện, kỳ vọng, kết quả, thời gian và bằng chứng đã che thông tin cá nhân. Chưa có thiết bị thì ghi chưa kiểm chứng, không chuyển thành đạt.

## Các lớp kiểm thử

| Nhóm | Phương pháp đề xuất | Lúc chạy |
|---|---|---|
| Unit Test | Dart và TypeScript với đồng hồ giả, policy, crop, mapping lỗi, state và idempotency | Mỗi thay đổi |
| Integration Test | NestJS, Prisma, PostgreSQL thử biệt lập, storage tạm, giả lập provider, giao dịch cạnh tranh có điểm đồng bộ | Khi thay use case và trước merge |
| API Test | HTTP và OpenAPI, status, DTO, phân trang, auth, lỗi chuẩn hóa, authorization trên từng object | Mỗi tuyến mới |
| Flutter Widget Test | Provider override cho trạng thái tải, trống, lỗi, thành công, theme và điều hướng. Phân biệt với Home Screen Widget native | Mỗi màn hình |
| End-to-End Test | Hai trình duyệt/thiết bị và một tài khoản ngoài tập nhận, đi từ đăng ký đến xóa bài | Sau mỗi luồng dọc |
| Responsive Test | 320, 390, 600, 768, 1024, 1440 px, chữ 200%, bàn phím, landscape, focus, contrast | Khi đổi layout |
| Permission Test | Cho phép, từ chối, từ chối lâu dài, rút quyền khi app nền, camera bận, không hỗ trợ flash | Thiết bị và browser thật |
| Realtime Test | Hai phiên, socket auth, mất kết nối, gửi lặp, đảo thứ tự và expiry, đo thời gian hội tụ | M6, M8 và sau đổi proxy |
| Network Interruption Test | Ngắt trước upload, giữa luồng, ngay sau commit, khi refresh và resume | M1, M4–6 |
| Automation Workflow Test | Webhook thử trong mạng cô lập, provider giả, thời gian giả, execution lỗi, kiểm tra log và replay | Từng WF trước khi publish |
| Cross-platform Test | Chrome desktop, Firefox, Chrome Android, Safari iOS, Android native. Xcode và iPhone khi có macOS | Trước khi tuyên bố hỗ trợ từng nền tảng |
| Performance Test | Tạo tải lặp được, thu p50/p95, RSS, CPU, đĩa, tuổi queue, lượng lỗi, thời gian xuất hiện thumbnail | Trước mỗi mốc demo và release |

## Dữ liệu và tiêu chí từng module 1.0

An có hai phiên A1/A2. Bình và Chi đều là bạn An. Dũng không có quan hệ. Ảnh P chỉ gửi Bình. Ảnh Q gửi Bình và Chi. Dùng fixture JPEG có EXIF GPS giả, ảnh xoay, file trống, ảnh quá giới hạn và nội dung riêng giả có chuỗi đánh dấu. Không dùng email hay ảnh người thật.

| Module và phạm vi FR | Ca bắt buộc | Tiêu chí nghiệm thu |
|---|---|---|
| M0 · BASE 001–005 | TC-01, 02 | Web, Android build được, API và DB kiểm tra được ở môi trường thử. Có lỗi chuẩn, OpenAPI, theme, phục hồi route và log an toàn |
| M1 · AUTH 001–010 | TC-03–06, 20, 22 | Chỉ phiên hợp lệ được vào, OTP đúng mục đích, reset và thu hồi có hiệu lực nhiều thiết bị, có luồng xóa |
| M2 · PROFILE 001–008 | TC-02, 07, 19 | Username duy nhất, hồ sơ và quyền riêng tư lưu đúng, quản lý thiết bị, hai theme |
| M3 · FRIEND 001–009 | TC-08–10 | Lời mời hai chiều đúng quy tắc, không trùng cặp, hủy bạn và chặn khóa quyền cũ |
| M4 · MEDIA 001–012 | TC-11–13 | Chụp hoặc chọn được, preview đúng, file an toàn, thumbnail đúng, hủy và retry không rác lâu dài |
| M5 · MOMENT 001–012 | TC-10, 13–16 | Đăng riêng, nhiều người và tất cả chính xác. Caption, lọc, phân trang, thời gian, lượt xem và xóa đúng quyền |
| M6 · LIVE 001–007 | TC-15–18 | Reaction có thể thu hồi, socket không vượt quyền, mất sự kiện vẫn hội tụ và không trùng |
| M8 · NOTIFY 001–003, 005–008 | TC-18–22 | Thiết bị opt-in nhận thông báo cơ bản, tắt được, không trùng inbox và không lộ ảnh qua link. Tin nhắn chờ M7 |
| M9 · WIDGET 001–004 | TC-23–24 | Android widget trên launcher thật hoặc AVD có ảnh/ô trống đúng, chạm mở đúng quyền, cache được thu hồi ở lần render kế tiếp |

## Ca kiểm thử nghiệp vụ ưu tiên

| Mã | Điều kiện và thao tác | Kết quả cần chứng minh |
|---|---|---|
| TC-01 | Bỏ một biến bắt buộc, sau đó chạy với cấu hình hợp lệ, tạo lỗi DTO | Fail fast an toàn, lỗi có requestId và đúng OpenAPI, log không có giá trị bí mật |
| TC-02 | Đổi theme, kích thước và mở link trước khi đăng nhập | Không tràn hoặc nháy ảnh cũ, sau login trở về đúng đích một lần |
| TC-03 | Đăng ký, thử OTP sai 5 lần, gửi lại, thử mã cũ, mã hết hạn và mã đúng hai lần | Chỉ mã đúng mới nhất kích hoạt một lần. Không thể dùng mã verify để reset |
| TC-04 | Hai tab refresh cùng lúc rồi mô phỏng dùng lại token đã xoay | Client gộp refresh. Reuse thật khóa họ phiên tương ứng, A2 độc lập vẫn hoạt động |
| TC-05 | So sánh forgot với hai email có/không tồn tại. Reset rồi dùng A1 và A2 | Phản hồi chung, reset đúng vô hiệu cả REST và socket cũ |
| TC-06 | Thu hồi A2 từ A1, sau đó xác thực lại và xóa tài khoản | A2 bị khóa ngay, xóa chặn A1, link ảnh, tác vụ đợi và đăng ký push, lịch dọn có việc |
| TC-07 | Đăng ký đồng thời hai username khác hoa thường, sửa avatar/bio và tắt tìm kiếm | Một tài khoản nhận tên, bên còn lại thấy lỗi sửa được. Người lạ không đọc avatar, bio hoặc tìm thấy khi tắt |
| TC-08 | Gửi cùng chiều hai lần rồi thử gửi chéo cùng lúc trên cặp mới | Một pending và một sự kiện tạo. Cần chấp nhận rõ ràng theo BR-FRIEND-002 |
| TC-09 | Chấp nhận đồng thời thu hồi, thử từ chối khi đã kết bạn | Chỉ một chuyển trạng thái thắng. Bên thua tải lại, không có hai quan hệ |
| TC-10 | Bình hủy bạn, chặn hai chiều, gỡ một bên, gỡ hết rồi kết bạn lại | Không truy cập P, Q bằng URL cũ hoặc qua widget. Chi vẫn thấy Q. Quan hệ mới không khôi phục ảnh cũ |
| TC-11 | Từ chối camera, chọn ảnh xoay; thử lens trước/sau và thiết bị thiếu flash | Có fallback, không crash, crop trùng preview, thumbnail vuông và không còn GPS |
| TC-12 | Thử sát 10 MiB, 20 MP và vượt từng giới hạn, sai MIME, ảnh động, file lỗi | Chỉ mẫu hợp lệ qua, trả mã lỗi đúng, không có file gốc tồn đọng |
| TC-13 | Ngắt upload giữa chừng, hủy, thử lại. Ngắt ngay sau commit bài, replay khóa cũ rồi đổi payload | Không quá một bài và một bộ lượt nhận. Payload khác trả 409. Bản tạm quá hạn được dọn |
| TC-14 | Tạo P, Q và tất cả. Thay quan hệ giữa preview và commit. Dũng và Chi dùng ID của P | Không mở rộng tập, không gửi một phần. Truy cập trái phép vào ảnh, thumbnail, viewers, reaction và direct link bị chặn |
| TC-15 | Duyệt trang có bài cùng giờ, lọc gần nửa đêm, caption emoji có nền, chỉ xem lưới rồi mở hai lần | Không lặp hoặc mất bài, đúng múi giờ và màu. Chỉ một lượt xem của Bình sau mở |
| TC-16 | Gửi, đổi và gỡ reaction lặp, xóa P khi A2 đang mở | Tối đa một emoji hiện hành, không tạo thông báo dư. Mọi lượt đọc mới bị khóa khi xóa |
| TC-17 | Socket dùng token hết hạn, cố chọn phòng khác, nhận event lặp và đảo thứ tự | Từ chối phiên/room sai, mỗi phiên bản chỉ áp dụng một lần, không hồi sinh bài xóa |
| TC-18 | Bỏ lỡ một đợt sự kiện, reconnect, thử cursor quá hạn | Bù qua REST hoặc full sync. Sau hoàn tất, hai máy có cùng tập bài được phép |
| TC-19 | Đổi device token, tắt push một máy, thu hồi phiên rồi dùng máy đó cho tài khoản khác | Không gửi đến token cũ hoặc nhầm người. Inbox còn dùng được khi từ chối quyền OS |
| TC-20 | Dừng giả lập n8n 10 phút rồi đăng và đọc ảnh, đăng ký mới, phục hồi | Bài không mất, auth mới vẫn chờ, yêu cầu mã quá hạn bị bỏ. Giao việc hợp lệ không lặp |
| TC-21 | Nhấn push sau khi hủy bạn hoặc xóa, đổi ID trong link | Không mở ảnh, không điều hướng ngoài ứng dụng, clear cache cũ |
| TC-22 | Webhook sai credential, replay, lỗi 429, 5xx và timeout không rõ kết quả | Đúng R1–R4, đối soát trước khi gửi lại, không rò chuỗi đánh dấu, WF-10 không lặp |
| TC-23 | Đặt widget, cập nhật A/B năm lần, đổi tài khoản, rút quyền và mô phỏng hết hạn | Không đọc ảnh từ phiên trước. Đủ kết quả [prototype M9](06_FRONTEND_ARCHITECTURE.md) |
| TC-24 | So sánh app mở, nền, vuốt recent, force-stop, offline rồi mở lại | Ghi độ trễ và giới hạn launcher. Khi có thể vẽ lại thì không hiển thị cache đã thu hồi |

## Bộ thử riêng cho automation

| Workflow | Tình huống phân biệt |
|---|---|
| WF-01, WF-02 | Chỉ giao thử thách mới nhất đúng mục đích. Kiểm tra log cả khi nhà cung cấp lỗi |
| WF-03, WF-04, WF-05 | Xóa bài, thu hồi lời mời và gỡ reaction trước giao. Mỗi trường hợp phải skipped |
| WF-06, WF-07 | Múi giờ khác nhau, đổi tháng, năm nhuận, album rỗng. Không nhắc hai lần cùng ngày |
| WF-08 | Worker gặp file đang ghi, file đã mất, media scheduled và file mồ côi. Chỉ xóa đối tượng không có tham chiếu còn hiệu lực |
| WF-09 | Hủy ngay lúc đến hạn hoặc chạy cùng tick hai lần. Không quá một lần đăng |
| WF-10 | Execution tự động thất bại, thiếu ID, cảnh báo lỗi tiếp. Chỉ mã an toàn và không đệ quy |

## Cách quyết định phát hành

Với NFR-04, dùng 1.000 bài giả, làm nóng 1 phút, đo ba lượt 5 phút với 10 client đọc, đo riêng 30 upload tuần tự và một lần đẩy tải song song để kiểm tra giới hạn. Ghi p95, máy, mạng và lỗi. Kiểm tra cả ngưỡng thiếu đĩa bằng adapter giả. Thử khôi phục backup và áp lại danh sách xóa trước khi cho đọc.

Một module hoàn tất khi ca bắt buộc ở phạm vi phát hành đều đạt, không còn lỗi mất dữ liệu hoặc vượt quyền, có kiểm tra hồi quy cho lỗi đã sửa. Demo C chỉ nghiệm thu FR mang C. Bản 1.0 cần cả A, kèm danh sách rõ các mục + đã duyệt. Thiếu thiết bị đánh dấu còn chặn cho nền tảng đó, không dùng kết quả Web thay cho Android/iOS.

[↑ Mục lục](INDEX.md)
