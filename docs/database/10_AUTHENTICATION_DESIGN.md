# 10 · Xác thực và quản lý thiết bị

**Proposed theo Q05.** Đối chiếu [quyền riêng tư Phase 02](../10_SECURITY_AND_PRIVACY.md) và [TX-01, TX-09, TX-11, TX-14, TX-15, TX-17](09_TRANSACTION_CONCURRENCY.md). Không có giá trị bí mật mẫu.

## Danh tính và vòng đời tài khoản

1. **Register** — Đề xuất chỉ nhận địa chỉ ASCII ở MVP, kiểm cấu trúc, bỏ khoảng trắng hai đầu, lowercase toàn địa chỉ theo quy tắc sản phẩm. Không tự bỏ dấu chấm hoặc hậu tố +. Miền quốc tế phải chuyển IDNA nhất quán trước lưu nếu hỗ trợ. Địa chỉ khác hoa thường sẽ gộp dù một số hệ thống thư có thể phân biệt local part. Email tối đa 254 ký tự. Username trim, lowercase ASCII, từ 3 đến 24 ký tự a–z, 0–9, _. UNIQUE trên giá trị chuẩn hóa chốt cạnh tranh. Người khác không được sửa mật khẩu của tài khoản pending bằng cách đăng ký lại.
2. **Password** — Dùng thư viện Argon2id, salt riêng và tham số bên trong chuỗi hash. Điều chỉnh chi phí sau đo RAM. Tính hash ngoài transaction. Không lưu mật khẩu gốc, không sao chép hash vào audit hoặc email. Tài khoản chưa xác minh không nhận phiên đọc media.
3. **Verification** — Tạo challenge riêng cho verify hoặc reset. Một mã mở mỗi user/purpose. Trước giao, worker khóa challenge kiểm issued_at, closed_at và hạn giao dự kiến 3 phút, sinh mã ngẫu nhiên an toàn trong RAM, lưu verifier có khóa riêng ngoài DB gắn ID và purpose, đặt issued_at và expires_at. Commit trước khi gọi nhà cung cấp. Chỉ gửi qua adapter email của NestJS. Khi kết quả giao mơ hồ, không phát thêm mã tự động.
4. **Resend** — Đề xuất đợi tối thiểu 60 giây kể từ lần xin mã cùng purpose. Đóng hàng cũ, xóa verifier, tạo challenge và event mới. Hết hạn nhập sau 5 phút từ lúc phát hành. Sai lần 5 đóng mã và xóa verifier. Dùng thời gian DB, không tin đồng hồ client. Hai lần nhập đúng cùng lúc chỉ một lần cập nhật được hàng đang mở. Không lưu OTP rõ hoặc hash trần dễ dò.
5. **Forgot/Reset** — Trả cùng trạng thái và thông điệp chung, hạn chế khác biệt thời gian cho email tồn tại và không tồn tại. Không enqueue email vô chủ. Mã verify không dùng cho reset. Chỉ tính hash mật khẩu mới sau giới hạn tài nguyên, kiểm lại mã và user dưới khóa trước commit. Thay hash, tiêu thụ mã và revoke mọi phiên nguyên tử. Tác vụ cũ phải kiểm tra lại challenge.
6. **Account deletion** — Yêu cầu xác thực lại. TX-17 đặt deleted, email_norm và password_hash về NULL, dừng session và mọi truy cập qua chủ thể. Hủy OTP, gỡ thông tin cá nhân, loại thiết bị khỏi push, không cascade theo người gửi sang file của người khác. Thứ tự dọn xem [14](14_DATA_LIFECYCLE.md). Cần duyệt chính sách sử dụng lại tên.

## Session, device và refresh family

Mỗi installation_id là mã app tự sinh, không xác thực chủ thiết bị. devices.user_id không đổi. Một device là một cặp user và cài đặt. Chuyển tài khoản trên cùng cài đặt cần đóng phiên cũ bằng chứng phiên hiện tại hoặc quy trình chuyển đích push đã kiểm chứng, không cho chiếm token chỉ vì biết installation_id. Không tự thu hồi thiết bị khác chỉ dựa vào dữ liệu client.

- Login kiểm tra email, password, trạng thái đã xác minh rồi tạo hoặc dùng lại device. Đóng phiên chưa revoke kể cả đã hết hạn trước khi tạo phiên mới. Đề xuất access JWT 10 phút, refresh family 30 ngày tuyệt đối. Mỗi lần refresh tối đa đến sessions.expires_at. Không lưu JWT vào DB. Mỗi lần cấp quyền kiểm session, device và trạng thái user hiện hành.
- sessions.id là family ID. Token ngẫu nhiên entropy cao chỉ trả cho client một lần, lưu digest tra cứu trong refresh_tokens. Generation khởi đầu 0. Hàng used_at còn lại để nhận biết reuse. Ràng buộc một lá chưa dùng không thay thế kiểm tra expires_at và revoked_at.
- Web dùng access trong RAM, refresh cookie Secure, HttpOnly, SameSite và kiểm CSRF/Origin. Android dùng kho mã hóa với Keystore, iOS Keychain. Không đưa token vào widget, URL, log hoặc bảng idempotency.
- Đăng xuất một máy khóa session đó và gỡ token push tương ứng, ngắt socket sau commit. Đăng xuất tất cả khóa user rồi duyệt toàn bộ thiết bị và phiên, kể cả phiên ở tab khác. Chức năng “tất cả phiên khác” loại session đang dùng. Không chờ worker mới áp dụng revoke.

## Refresh token rotation

```mermaid
sequenceDiagram
    participant D as Thiết bị
    participant A as Auth
    participant P as PostgreSQL
    D->>A: Yêu cầu làm mới
    A->>P: Tra digest và khóa chủ, phiên, thế hệ
    alt Token hiện hành còn hạn
        A->>P: Ghi used rồi thêm thế hệ kế
        P-->>A: Commit
        A-->>D: Cặp thông tin xác thực mới
    else Token đã dùng thuộc họ còn mở
        A->>P: Thu hồi họ và ghi audit
        P-->>A: Commit revoke
        A-->>D: Yêu cầu đăng nhập lại
    else Không tìm thấy hoặc hết hạn
        A-->>D: Từ chối chung
    end
```

**Hai refresh đồng thời** — Client thực hiện single-flight và phối hợp tab. Nếu hai request cùng token vẫn đến, request đầu rotate, request sau thấy used_at và áp dụng chính sách nghiêm ngặt thu hồi cả họ. Có nguy cơ đăng xuất nhầm khi mạng gửi lặp. Chọn bảo vệ phiên hơn tạo cửa sổ replay. Trường hợp mất phản hồi sau commit yêu cầu login lại, không lưu token rõ để trả lại. Không revoke theo digest không tìm thấy.

## Đề xuất giới hạn chống lạm dụng

| Đường gọi | Ngưỡng khởi điểm cần đo | Lớp thực thi |
|---|---|---|
| Login | 5 lần sai mỗi định danh trong 15 phút, 30 lần/IP trong 15 phút | NestJS trì hoãn tăng dần, không khóa vĩnh viễn |
| Register, forgot và resend | 3 yêu cầu/định danh/giờ, 20/IP/giờ và cooldown 60 giây | Limiter áp dụng cả email không tồn tại, challenge lưu cooldown bền vững cho user có thật |
| Verify và reset | 5 lần sai/thử thách, 20/IP/15 phút | attempts trong DB dưới khóa và limiter ngoài transaction |
| Refresh | 10 lần/phút/phiên trước khi xem xét lạm dụng | Kiểm thêm IP, không dùng giới hạn thay cho rotation |

Một API process có thể dùng bộ đếm bộ nhớ với định danh đã giảm dữ liệu, mất khi restart. Các giới hạn an toàn liên quan OTP vẫn nằm trong DB. Chỉ tin địa chỉ client do proxy được cấu hình tin cậy chuyển tiếp. Không thêm Redis. Nếu muốn hạn mức bền vững trên nhiều instance phải quyết định thêm cơ chế riêng.

Tham khảo [OWASP lưu mật khẩu](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), [khôi phục](https://cheatsheetseries.owasp.org/cheatsheets/Forgot_Password_Cheat_Sheet.html) và [RFC 9700 về refresh token rotation](https://datatracker.ietf.org/doc/html/rfc9700#section-4.14).

[↑ Mục lục database](00_DATABASE_INDEX.md)
