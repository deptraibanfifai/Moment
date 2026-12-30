# 10 · Bảo mật và quyền riêng tư

**Xác nhận** — Ảnh riêng tư, kiểm tra quyền ở NestJS, không lưu refresh token rõ trong DB, không chuyển dữ liệu nhạy cảm vào workflow. **Đề xuất** — Mô hình đe dọa, thời hạn và cơ chế dưới đây cần thử nghiệm. Đây không phải tuyên bố tuân thủ pháp lý hay mã hóa đầu cuối. Backend phải đọc được ảnh để xử lý bằng Sharp.

## Tài sản và biên tin cậy

| Tài sản và nguy cơ | Kiểm soát | Chứng cứ cần lấy |
|---|---|---|
| Phiên bị lấy cắp, dò email hoặc OTP | TLS, băm mật khẩu, giới hạn theo IP và tài khoản, thông báo chung, rotate và revoke | Thử mã hết hạn, replay và hai thiết bị |
| Ảnh bị truy cập bằng ID hoặc URL cũ | Policy cấp đối tượng trên mọi tuyến, file ngoài web root, không proxy đường dẫn đĩa | Người thứ ba nhận 404 cả thumbnail lẫn ảnh đầy đủ |
| File giả, ảnh quá lớn, tên file độc hại | Giới hạn tại Caddy và API, stream có ngưỡng, kiểm tra decoder, khóa do server sinh và Sharp giới hạn pixel | Kiểm tra kích thước biên, file hỏng, không có EXIF sau xử lý |
| Caption, tên hiển thị, liên kết không đáng tin | Chỉ render văn bản, không HTML tùy ý, kiểm tra palette, URI và route allowlist, không chuyển hướng tùy ý | Chuỗi giống markup hiển thị như chữ, link ngoài bị bỏ |
| Lộ qua WebSocket, cache hoặc widget | Phòng socket phía server, kiểm tra phiên lại, cache gắn tài khoản và hạn, opt-in | Thu hồi trong khi app nền, sau đó đổi tài khoản |
| Bí mật đi vào workflow và log | Hai credential dịch vụ, quyền tối thiểu, log allowlist, tắt lưu execution | Dùng dữ liệu giả đánh dấu rồi kiểm tra log từng lớp |
| Người vận hành hoặc bản sao lưu | Phân quyền hệ điều hành, volume riêng, mã hóa đĩa/backup và kiểm soát khóa | Diễn tập restore ở môi trường tách biệt, kiểm tra lại lệnh xóa |

## Xác thực theo nền tảng

| Bề mặt | Access token | Refresh và lưu bền | Điểm cần kiểm tra |
|---|---|---|---|
| Web Desktop và Mobile | JWT ngắn hạn trong RAM. Reload gọi refresh | Cookie HttpOnly, Secure, SameSite=Lax, host-only, Path giới hạn tuyến auth. Không localStorage, IndexedDB hoặc URL | Cùng origin qua Caddy là ưu tiên. Kiểm tra Origin và CSRF token gắn phiên trên thao tác dùng cookie, kể cả logout. CORS credentials chỉ cho origin đã duyệt, không wildcard |
| Android | Trong RAM | Kho mã hóa riêng của app, khóa được bảo vệ bằng Android Keystore. Loại khỏi backup. Không ghi vào SharedPreferences thường | Keystore bảo vệ khóa, không chứa trực tiếp chuỗi token. Thử xóa app, đổi khóa và mở lại |
| iOS | Trong RAM | Keychain giới hạn thiết bị, ưu tiên chỉ đọc khi mở khóa, không chia sẻ với widget | Khi khóa máy, chấp nhận trì hoãn làm mới thay vì hạ bảo vệ |
| Widget, service worker | Không lưu JWT người dùng | Chỉ nhận tín hiệu hoặc thumbnail được phép. Token push không phải bằng chứng đăng nhập | Không cho cache route ảnh trong service worker, không mở link ngoài |

- Mật khẩu dùng thư viện Argon2id có salt riêng, tham số theo khuyến nghị OWASP và benchmark bộ nhớ khi chạy đồng thời. Không lưu mật khẩu có thể khôi phục. Mã OTP ngắn dùng bộ sinh ngẫu nhiên an toàn, lưu giá trị kiểm tra có khóa bí mật riêng gắn thử thách và mục đích. Không băm đơn giản một mã ít chữ số. Phản hồi và thời gian khôi phục tránh tiết lộ tài khoản.
- JWT access đề xuất 10 phút, chứa ID chủ thể, phiên, issuer, audience và hạn, không chứa quyền xem ảnh. Kiểm chữ ký bằng thư viện duy trì tốt với thuật toán cố định, kiểm exp, issuer, audience và trạng thái phiên. Giữ khóa ngoài repository. Refresh là chuỗi ngẫu nhiên entropy cao, tối đa 30 ngày kể từ đăng nhập, DB chỉ giữ hash và thông tin vòng đời.
- Một lần refresh thành công đổi token nguyên tử. Các tab phối hợp khóa và thông báo trạng thái, không phát token qua storage. Nếu mất phản hồi ngay lúc rotate và không thể xác định token mới, yêu cầu đăng nhập lại. Reuse thu hồi họ token theo [BR-AUTH-004](04_BUSINESS_RULES.md). Khi login Web dùng cookie, không trả refresh trong JSON. Không nhận refresh của native trên route Web bằng query.
- Đăng xuất xóa token, hủy socket, xóa cache và gỡ liên kết push đúng thiết bị. Web offline không thể xóa trực tiếp HttpOnly cookie. Khóa UI cục bộ, đánh dấu chờ logout, thử lại trước auto-refresh, không tuyên bố đã revoke từ xa nếu server chưa xác nhận. Đổi mật khẩu hoặc xóa tài khoản yêu cầu xử lý server.

## Ma trận quyền Moment đề xuất

| Tác nhân | Xem nội dung | Xem danh sách đã xem | Thả hoặc gỡ reaction | Xóa bài |
|---|---|---|---|---|
| Chủ bài hoạt động, bài còn hiệu lực | Có | Có, lọc quyền hiện tại | Không tự reaction | Có |
| Người nhận còn quyền | Có | Không | Chỉ của mình | Không |
| Bạn không được chọn, bạn mới, đã hủy bạn hoặc có chặn | Không | Không | Không | Không |
| Khách, phiên bị thu hồi, bài bị xóa | Không | Không | Không | Không |
| n8n, widget không qua ứng dụng | Không gọi trực tiếp | Không | Không | Không |

**Quy trình thu hồi** — Đánh dấu từ chối trước, cùng commit ghi sự kiện cần xóa cache. Mọi lần đọc mới, kể cả yêu cầu có ETag hoặc Range nếu hỗ trợ, kiểm tra quyền trước trả byte hay 304. Dùng Cache-Control private, no-store và không cache tại reverse proxy. Thiết bị online loại ảnh khỏi state, image cache, file tạm, widget và thông báo nếu OS cho phép. Nếu không thể xác minh khi resume thì ẩn ảnh cũ. Không thể thu hồi byte đã tải xong, ảnh chụp màn hình, snapshot của launcher offline hoặc push đã giao.

## Vòng đời và giảm dữ liệu · thời hạn đề xuất

| Dữ liệu | Lúc kết thúc sử dụng | Xử lý |
|---|---|---|
| File gốc | Xử lý xong hoặc lỗi | Xóa ngay. Quét phần bỏ sót sau 1 giờ nếu không còn lease |
| Media ready chưa đăng | 24 giờ sau khi sẵn sàng | Xóa nếu chưa gắn bài, không có lịch hợp lệ và không đang ghi |
| Bài đã đăng | Đến khi tác giả xóa hoặc xóa tài khoản | Từ chối ngay ở commit, mục tiêu dọn file trong 24 giờ. Thu hồi một người không phá file dùng chung |
| Cache widget | Logout, chặn, tắt, đổi tài khoản hoặc hết hạn 15 phút | Xóa khi xử lý được, render trống nếu hết hạn, không bảo đảm launcher đã vẽ lại |
| Thử thách, device token | Mã dùng xong/hết hạn, thiết bị thoát hoặc nhà cung cấp báo invalid | Vô hiệu tức thì. Xóa verifier và token không cần thiết. Nếu cần gửi push thì mã hóa token khi lưu |
| Tài khoản bị xóa | Sau xác thực lại | Vô hiệu ngay. Dọn hoặc ẩn danh hồ sơ, bài, tương tác, quan hệ và tác vụ trong 24 giờ. Không khôi phục phiên qua backup |
| Log kỹ thuật, lịch sử giao việc | Log 14 ngày, kết quả giao tối thiểu 7 ngày sau khi hết cửa sổ replay | Chỉ mã tham chiếu, thời gian, trạng thái và thống kê. Loại bỏ header, request body, URL có tham số, IP thô, email, GPS |
| Backup | Luân phiên 30 ngày | Bảo vệ khóa riêng, không phục vụ file trực tiếp. Giữ nhật ký xóa tối thiểu qua thời hạn backup, áp lại trước khi đưa bản khôi phục online |

Nếu dọn lỗi, báo vận hành và tiếp tục khóa quyền. Token push, ảnh riêng và dữ liệu vị trí không được dùng làm analytics. Tắt thông báo không làm mất quyền truy cập lịch sử. Không gửi nội dung nhạy cảm lên màn hình khóa.

## Căn cứ kỹ thuật

[OWASP Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), [khôi phục mật khẩu](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html), [file upload](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html), [quản lý phiên](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html), [CSRF](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html), [RFC 9700 về vòng đời refresh token](https://datatracker.ietf.org/doc/html/rfc9700), [Android Keystore](https://developer.android.com/privacy-and-security/keystore) và [Apple Keychain](https://developer.apple.com/documentation/security/keychain-services).

[↑ Mục lục](INDEX.md)
