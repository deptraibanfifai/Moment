# 09 · Biên giao dịch và cạnh tranh

**Proposed.** Mọi ca dưới dùng **RC = READ COMMITTED** kèm khóa và constraint ghi trong từng hàng. Đây là lựa chọn chủ động cho tập tài khoản nhỏ. RC tự nó không ngăn race giữa bước kiểm tra và ghi. Có thể cân nhắc SERIALIZABLE cho đường ghi khó khóa hết predicate, nhưng phải thử lại toàn transaction khi serialization failure.

## Giao thức khóa

1. Xác thực đầu vào, đọc thăm dò để tìm khóa trước, chưa ra quyết định. Bắt đầu transaction ngắn. Với thao tác đã xác thực, khóa users của tất cả bên liên quan theo UUID tăng dần bằng FOR UPDATE, kiểm tra lại phiên, trạng thái tài khoản và quyền **sau khi có khóa**. Login, reset, revoke và job sửa quan hệ cũng tuân thủ. Nếu phát hiện cần thêm người ngoài tập đã khóa thì rollback và bắt đầu lại với tập đầy đủ.
2. Dùng thứ tự cố định tiếp theo khi cần gồm devices → sessions → refresh_tokens hoặc verification_codes → friend_requests → friendships → user_blocks → media_assets → moments → recipients → interactions → notifications → deliveries. Mỗi nhóm khóa theo PK tăng dần. Claim khóa idempotency trước sửa nghiệp vụ, nếu đang bận trả trạng thái chờ, không giữ khóa trong khi gọi mạng. Nếu ghi thêm event, tăng sync_head của users đã khóa và ghi outbox ở cuối.
3. Riêng đăng ký chưa có hàng để khóa nên dùng UNIQUE email làm trọng tài. Với cặp bạn chưa có request, khóa hàng người dùng đã tồn tại. SELECT FOR UPDATE trên kết quả rỗng không tạo khóa cho cặp tương lai.
4. Worker claim outbox hoặc asset trong giao dịch riêng không lấy khóa người dùng sau khi đã claim. Kết thúc claim rồi mới thực hiện công việc. Khi cần ghi trạng thái nghiệp vụ, mở transaction mới theo thứ tự trên và kiểm tra lease. Không giữ transaction khi băm mật khẩu, gọi n8n, upload file, chạy Sharp hoặc gửi push.
5. Mốc nhạy cảm ví dụ expire, used_at và ended_at phải lấy lại từ đồng hồ DB sau khi chờ khóa. now() trong PostgreSQL là thời điểm bắt đầu transaction. Không suy diễn thứ tự commit từ default thời gian.

**Áp dụng theo mốc** — Cột ghi mô tả mô hình đầy đủ 1.0. Ở demo Core, bỏ các thao tác lên bảng Extended chưa có, gồm việc giao push theo phiên, ghi viewer, ghi audit DB và Δ gia tăng. Không bỏ kiểm tra quyền, log an toàn, các khóa bắt buộc hoặc outbox cho email.

**Rollback và retry** — R là rollback mọi write và event trong transaction lỗi. Với deadlock 40P01 hoặc serialization 40001, thử lại toàn giao dịch tối đa 3 lần, jitter tăng dần và giữ khóa nghiệp vụ. Nếu mất ACK commit, tra kết quả trước. Không tự lặp refresh cũ, thao tác có kết quả ngoài DB chưa rõ hoặc lỗi quyền. Vi phạm unique 23505 phải phân loại theo tên constraint, không retry vô hạn. Trường hợp cần ghi nhận lỗi bảo mật phải commit trạng thái phòng vệ trước khi trả lỗi.

## Danh mục 18 kịch bản

Cột “Ghi trong biên” là tập thay đổi phải commit cùng nhau. Đối với thay đổi nhìn thấy ở client, ký hiệu **Δ** gồm sync_events của từng bên cần biết và tín hiệu socket qua TX-10 khi đã bật M6. Demo dùng tải lại REST. Mỗi transaction chỉ có một kết quả cuối cho một ý định.

| Mã và nghiệp vụ | Điều kiện và đọc lại dưới khóa | Ghi trong biên | Isolation, nguy cơ, rollback và retry | Kết quả sau commit |
|---|---|---|---|---|
| TX-01 Đăng ký | Email hợp lệ, hash đã tính ngoài DB. Tra email chuẩn | Tạo users pending, verification_codes và TX-10 WF-01 | RC, hai đăng ký trùng. R, UNIQUE thắng, bên thua trả phản hồi chung, không đổi mật khẩu có sẵn | Tối đa một tài khoản, chưa đăng nhập |
| TX-02 Chấp nhận | Đúng receiver, pending, chưa chặn và chưa có giai đoạn mở | Đóng request accepted, tạo friendship mới, thu thông báo mời, Δ | RC, tranh với cancel/accept. R, bên thua đọc lại, không tạo F2 nếu F1 còn mở | Một giai đoạn hoạt động |
| TX-03 Hủy bạn | Là một đầu của giai đoạn được chỉ định, kiểm đúng ID | Đặt ended_at, end_reason, Δ invalidation cả hai, vô hiệu việc liên quan theo policy | RC, cạnh tranh đăng ảnh. R, lặp cùng ID đã đóng trả thành công, không đụng giai đoạn mới | Không đọc chéo bài cũ sau commit |
| TX-04 Chặn | Hai user khác nhau, đọc hai chiều block, pending và quan hệ | Thêm block theo chiều, đóng giai đoạn mở, cancel pending, Δ, vô hiệu thông báo | RC, gửi chéo hoặc block đồng thời. R, trùng cùng chiều là no-op | Chỉ một hàng mỗi chiều, không tương tác chéo |
| TX-05 Đăng Moment | Có khóa P, asset đúng chủ và ready, chưa gắn, tập không rỗng, kiểm từng ID quan hệ gốc và chặn | Tạo moments, mọi recipient, bỏ hạn dọn ready nhưng giữ lịch dọn gốc nếu source_key còn giá trị, kết quả P, inbox và TX-10 WF-03 cho đích hợp lệ, Δ | RC, đăng trùng hoặc unfriend. R toàn bộ nếu một người sai, replay P đọc kết quả, khác nội dung trả 409 | Một bài hoặc không bài, không gửi một phần |
| TX-06 Xóa Moment | Chủ bài, đọc asset, bài, tập nhận và phiên bản | Đặt deleted_at, tăng version, asset deleted và cleanup_at, ẩn thông báo, Δ remove, TX-10 dọn | RC, cạnh tranh với tải/view. R, xóa lại không tạo sự kiện mới | Lượt đọc mới bị khóa, không chờ file biến mất |
| TX-07 Reaction | Người nhận còn quyền, kiểm version mong đợi, đọc trạng thái | Upsert emoji hoặc NULL, tăng version khi thay đổi, Δ, thu thông báo cũ, WF-05 nếu cần | RC, tranh từ hai máy. R nếu version cũ, trả 409 tải lại, cùng giá trị no-op | Một trạng thái hiện hành |
| TX-08 View | Chi tiết foreground đã hiển thị theo tín hiệu client, kiểm lại quyền | Insert lần đầu hoặc cập nhật last theo giá trị lớn nhất, Δ cho tác giả khi cần | RC, mở đồng thời. R, upsert theo PK, phát lại khóa cũ không đổi first | Một viewer |
| TX-09 Rotate | Tra hash để định vị, khóa chủ, device, session, thế hệ. Đọc lại hạn và used_at | Đánh dấu used trước, tạo generation kế hoặc revoke họ và audit nếu reuse thật | RC, hai refresh. R nếu insert lỗi. Với reuse commit revoke rồi trả lỗi, không retry token đã dùng | Một lá mới hoặc một họ bị chặn |
| TX-10 Tạo outbox | Nằm trong transaction nguồn, biết event_id, mục tiêu, loại và version | Thêm một hàng mỗi stage và đích bằng khóa bước ổn định, không gửi mạng | RC kế thừa nguồn. R cùng nguồn nếu ghi lỗi. Trùng chỉ coi thành công khi cùng ý định | Worker chỉ thấy việc đã commit |
| TX-11 Đăng ký device token | Phiên đúng máy, kiểm chủ token_digest cũ và token_version | Gỡ liên kết cũ nếu chuyển hợp lệ, thay bản mã, digest, tăng version, cờ opt-in | RC, token cùng lúc gắn hai máy. R, nếu tập chủ thay đổi thì đọc lại và khóa theo thứ tự, UNIQUE phân xử | Một đích hiện hành, việc dùng phiên bản cũ bị bỏ |
| TX-12 Gửi lời mời | Hai tài khoản hoạt động, receiver cho phép, kiểm block, quan hệ và pending hai chiều | Tạo pending nếu chưa có, inbox, WF-04, Δ | RC, cạnh tranh hai chiều. R nếu unique va chạm, tra lại và trả pending đúng hướng | Chỉ một lời mời, không tự kết bạn |
| TX-13 Đóng yêu cầu hoặc bỏ chặn | Đọc ID và actor, chỉ sender cancel, receiver decline, blocker gỡ chính chiều mình | Cập nhật từ pending hoặc xóa đúng block, thu thông báo, Δ | RC, tranh accept. R, xung đột trạng thái trả 409, gỡ block đã mất no-op | Không tự phục hồi friendship |
| TX-14 Xác minh và reset | Kiểm cooldown, purpose, challenge mới nhất, hạn, trạng thái, đếm sai | Nếu gửi lại đóng cũ, tạo mới và TX-10. Nếu sai commit tăng attempts. Đúng thì tiêu thụ và kích hoạt hoặc thay hash, revoke mọi phiên khi reset | RC, hai lần sử dụng. R lỗi kỹ thuật, commit bộ đếm sai trước báo lỗi, không cho dùng mã cũ | Tối đa một hành động thành công trên thử thách |
| TX-15 Login hoặc revoke | Login đã so hash, kiểm lại hash chưa đổi và user active. Revoke kiểm đúng chủ phiên | Upsert device, đóng phiên cũ, tạo session và generation 0. Hoặc revoke phiên chọn/tất cả, gỡ token đích | RC, tranh reset và login. R, khi mất refresh trả về phải đăng nhập lại, revoke lặp an toàn | Không có hai phiên mở trên cùng device |
| TX-16 Chuẩn bị media | Cùng chủ và khóa U. Mỗi lần chuyển kiểm trạng thái, lease và hủy | Bốn biên riêng gồm reserve, chốt uploaded, claim processing và công bố hai variants cùng ready và kết quả U. Hủy đánh dấu deleted ở biên riêng | RC, crash hoặc cleanup cạnh tranh. R từng biên, worker quét key bỏ sót và bỏ kết quả lease cũ | Không trỏ tới nửa bộ ảnh |
| TX-17 Xóa tài khoản | Xác thực lại, lấy quan hệ mở và tập bị ảnh hưởng, kiểm lại tập dưới khóa | Khóa user deleted, xóa định danh đăng nhập, revoke phiên/token, đóng quan hệ và mã, Δ theo phạm vi, TX-10 dọn | RC, tranh gửi ảnh. R nếu thiếu bất kỳ bước khóa quyền nào. Việc dọn lớn thực hiện theo lô sau, lặp an toàn | Mọi policy kiểm chủ active đều từ chối ngay |
| TX-18 Claim và hoàn tất job | Chọn lô đến hạn hoặc lease hết hạn. Kết thúc đọc lại trạng thái và lease_id | Biên claim gán lease rồi commit. Biên callback ghi dedup cùng kết quả hoặc tạo bước tiếp theo. Biên ACK cập nhật đúng lease | RC, crash hoặc callback lặp. R từng biên, reclaim sau hạn và đối soát nếu kết quả mơ hồ | Không để worker cũ ghi đè owner mới |

## Chứng minh bằng lịch xen kẽ

- **Đăng và hủy bạn** — A đăng cho B,C. Nếu TX-03 khóa A,B trước, TX-05 sau chờ sẽ thấy F1 đã đóng và từ chối cả tập. Nếu TX-05 thắng, bài tồn tại nhưng sau TX-03 chỉ A và C còn quyền. Không có trạng thái C nhận bài khi giao dịch đăng bị rollback.
- **Hai lần đăng** — Cùng P và fingerprint thì trả cùng momentId. Khác P nhưng cùng asset bị khóa và uq_moments_asset chặn. File đã ghi trước khi rollback vẫn là ready chờ sử dụng hoặc dọn.
- **Đọc và xóa** — Lượt tải dùng truy vấn kiểm quyền mới sát thời điểm mở luồng, không dùng transaction snapshot cũ. Sau TX-06 không cấp luồng mới. Không thể lấy lại byte đã gửi. Nếu upload HTTP vẫn đang chạy thì chưa có bài, TX-16 hủy theo asset và lease.
- **Accept và cancel** — Cùng khóa hai user, cập nhật có điều kiện pending. Nếu accept thắng, cancel không được biến thành hủy bạn. Nếu cancel thắng, accept không sinh friendship.

Tham khảo [PostgreSQL isolation](https://www.postgresql.org/docs/17/transaction-iso.html), [row locks](https://www.postgresql.org/docs/17/explicit-locking.html) và [Prisma transactions](https://www.prisma.io/docs/orm/prisma-client/queries/transactions).

[↑ Mục lục database](00_DATABASE_INDEX.md)
