# 14 · Vòng đời và lưu giữ dữ liệu

**Toàn bộ thời hạn là Proposed, chưa được phê duyệt.** Thời gian đo từ mốc ghi trong từng hàng. Hết quyền là quyết định đồng bộ tại backend. Dọn dữ liệu là tác vụ có thể trễ và phải quan sát được.

| Entity | Active period | Expiration | Soft delete | Hard delete | Cleanup method |
|---|---|---|---|---|---|
| users | Chờ xác minh hoặc đang dùng | Pending 24 giờ, active đến lúc yêu cầu xóa | state=deleted, deleted_at, bỏ định danh và khóa đăng nhập | Sau khi hết tham chiếu cần thiết, mục tiêu gỡ PII trong 24 giờ | TX-17, dọn theo thứ tự bên dưới |
| user_profiles | Khi có hồ sơ | Xóa tài khoản | Không, ẩn bởi user state | Trong 24 giờ | Gỡ avatar, dọn asset và hồ sơ |
| user_settings | Khi dùng | Xóa tài khoản | Không | Trong 24 giờ | Dọn theo user |
| devices | Liên kết còn sử dụng | Gỡ token ngay khi thoát, invalid hoặc đổi chủ | Không | Sau 90 ngày không dùng và không còn session, sớm hơn khi xóa user | Xóa token_cipher và digest, tăng version, dọn khi hết tham chiếu |
| sessions | Từ login | 30 ngày tuyệt đối hoặc revoke | revoked_at đóng phiên, không phải soft delete | 7 ngày sau đóng khi xong đối soát, ngoại lệ sớm khi xóa user | Vô hiệu ngay, dọn delivery trước session |
| refresh_tokens | Đến lần dùng hoặc hết hạn | Không vượt session | used_at là mốc tiêu thụ | Cùng họ sau đóng | Giữ cả hash cũ khi họ còn mở để phát hiện reuse |
| verification_codes | Tạo chờ, phát hành và nhập | Chờ giao 3 phút, mã 5 phút, sai 5 lần hoặc gửi lại | closed_at và xóa verifier | 24 giờ sau đóng | Giữ lịch sử ngắn cho rate limit, xóa cùng chủ nếu cần |
| friend_requests | Đang pending | Đến lúc trả lời, hủy hoặc chặn | Không, lưu trạng thái cuối | 30 ngày sau resolved, khi đã dọn thông báo | Không dùng làm căn cứ quyền cũ |
| friendships | Giai đoạn mở | Hủy, chặn hoặc khóa tài khoản | ended_at đóng vĩnh viễn | Sau 30 ngày nếu không còn recipient, sớm hơn khi xóa tài khoản đã dọn cạnh | RESTRICT bảo toàn giai đoạn gốc |
| user_blocks | Đến khi bỏ chặn | Bỏ đúng chiều | Không | Ngay khi gỡ hoặc xóa hẳn user | Không tái tạo quan hệ |
| media_assets | Bản tạm hoặc đang được dùng | Tạm bỏ dở 1 giờ, ready chưa dùng 24 giờ, đã gắn đến khi xóa | deleted_at và trạng thái deleted | Sau purge, dọn quan hệ và đối soát 7 ngày | Worker theo cleanup_at và lease, bản gốc xóa ngay sau xử lý |
| media_variants | Còn asset đang dùng | Mất quyền đọc ngay theo chủ | purged_at ghi kết quả xóa byte | Theo asset | Xóa byte mục tiêu trong 24 giờ từ thu hồi toàn asset |
| moments | Đến khi chủ xóa | Chủ xóa hoặc tài khoản bị khóa | deleted_at | Sau purge và 7 ngày đối soát, dọn phụ thuộc trước | Trống caption và style khi thu hồi, không dùng làm thùng rác |
| moment_recipients | Theo bài và quan hệ gốc | Giai đoạn đóng hoặc mất chủ | Không thêm cờ, suy theo friendship và bài | Theo bài hoặc khi xóa người nhận | Không tái cấp, không xóa ảnh của tác giả khác |
| moment_views | Khi lượt nhận hợp lệ | Mất quyền | Ẩn ngay | Theo recipient, có thể dọn sớm 24 giờ sau đóng quan hệ | Xóa theo PK nhận |
| moment_reactions | Khi lượt nhận hợp lệ | Gỡ hoặc mất quyền | Gỡ đặt emoji NULL và tăng version | Theo recipient, dọn sớm như view khi đóng | Thu hồi push cũ trước khi xóa |
| notifications | Inbox còn quyền | 30 ngày từ tạo hoặc mất quyền | revoked_at khi lỗi thời | Sau 30 ngày hoặc dọn sớm cùng tài nguyên | Dọn delivery đã đối soát trước |
| notification_deliveries | Tới khi có kết quả | Cửa sổ push tối đa 24 giờ | Không | 7 ngày sau kết quả cuối nếu hết đối soát | Đích chưa rõ chuyển xử lý riêng, gỡ liên kết trước khi xóa session |
| outbox_events | Pending, processing hoặc retry | Tùy hạn R1–R4 | Không | 7 ngày sau processed và hết replay, dead sau xử lý sự cố và 30 ngày | Dọn lô, không xóa job đang phục hồi |
| idempotency_keys | Khi lệnh có thể lặp | Client 24 giờ, callback giữ qua cửa sổ retry/replay | Không | Callback tối thiểu 7 ngày sau kết thúc bước cuối và sau khi khóa replay | Không tự xóa running/uncertain. Kiểm và phục hồi theo chủ thể |
| sync_events | Từ lúc commit | 7 ngày | Dòng remove là dấu xóa của entity khác | Xóa tiền tố và cập nhật floor cùng lúc | Client cũ buộc reset |
| audit_logs | Quan sát tối thiểu | 14 ngày | Không | Sau 14 ngày | Worker có quyền riêng xóa theo lô |

## Ba kiểu xóa

**Soft delete** đóng quyền trong DB dù byte vẫn còn. **Physical file deletion** là xóa file trong kho private, không nằm trong transaction. **Hard delete** là gỡ hẳn hàng, có thể làm FK cascade. Những cờ used, closed, revoked phản ánh trạng thái nghiệp vụ và không mặc nhiên là soft delete.

Quét file mỗi giờ với WF-08 và worker nội bộ dự phòng. Claim có thời hạn, lần lỗi tăng cleanup_attempts, đặt lại cleanup_at sau 5 phút, 30 phút, 2 giờ rồi mỗi 4 giờ. Báo sớm sau 3 lỗi, báo khẩn khi quá 24 giờ. Sau hạn vẫn giữ tombstone và tiếp tục retry có giám sát. Lỗi quyền filesystem không cho phép đổi sang phục vụ public. Khi không có bằng chứng file đã mất, không gỡ metadata khóa lưu trữ.

## Xóa tài khoản theo thứ tự an toàn

1. Commit TX-17. Đánh dấu user deleted, vô hiệu danh tính, thu hồi session, gỡ token push, xóa verifier, kết thúc các giai đoạn và yêu cầu đang chờ. Không cho worker hoặc client đọc nội dung bằng ID cũ. Ghi yêu cầu dọn theo ID mờ.
2. Thu hồi thông báo cả hai vai trò và hủy delivery còn khả năng phát. Tối thiểu hóa ngay PII và thay thế các tham chiếu lỗi bằng mã an toàn. Dọn thông báo trước khi xóa request, bài hoặc session. Không phục hồi delivery vì phiên login mới.
3. Đối với bài của chính chủ, đặt deleted, làm trống caption và hai màu, xóa file. Gỡ avatar trước asset avatar. Chỉ hard delete bài khi purge xác nhận, các notice đã dọn và worker không còn cần replay. Recipient và tương tác của bài này xóa theo bài. Đối với bài của người khác chỉ gỡ recipient mang ID user đã xóa.
4. Xóa asset khi không còn liên kết và mọi byte đã purge. Dọn request, friendship không còn recipient, các block, thiết bị sau phiên, các khóa thao tác không còn cần thiết. Gỡ sync log, thiết lập và user cuối cùng. Hàng tối thiểu đã ẩn danh có thể tồn tại lâu hơn 24 giờ khi RESTRICT hoặc điều tra sự cố còn hiệu lực. Nếu dọn PII chậm phải cảnh báo riêng.
5. Backup mã hóa luân phiên đề xuất 30 ngày. Giữ danh sách ID xóa tối thiểu ngoài tập backup có thể rollback, hạn dài hơn bản sao cũ nhất. Restore ở môi trường biệt lập, áp lại các lệnh xóa, revoke phiên và chặn gửi outbox cũ trước khi cho truy cập. Nơi giữ danh sách này còn chờ DB-D. Không dùng audit 14 ngày làm nguồn duy nhất cho backup 30 ngày.

Thời hạn ngắn cho mã và nháp giảm lộ dữ liệu. Thời hạn dài hơn cho lịch sử quan hệ, kết quả giao và tombstone giúp phát hiện lặp hoặc phục hồi sự cố. Không khẳng định có thể xóa tức thì snapshot trên thiết bị offline.

[↑ Mục lục database](00_DATABASE_INDEX.md)
