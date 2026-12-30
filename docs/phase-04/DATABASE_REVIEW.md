# Rà soát thiết kế dữ liệu trước khi khởi tạo mã

Ngày 30/12/2026. Đã đọc [hồ sơ Phase 03](../database/00_DATABASE_INDEX.md) và đối chiếu [hợp đồng backend](../07_BACKEND_ARCHITECTURE.md). Đây là rà soát tĩnh. “Confirmed issue” chỉ một khoảng trống chứng minh được trong thiết kế, không phải lỗi đã tái hiện trên PostgreSQL. “Potential risk” phụ thuộc cách triển khai. “Already handled” đã có phương án trong tài liệu. “Recommendation” là đề xuất để kiểm thử ở giai đoạn liên quan.

| # | Nội dung | Phân loại | Bằng chứng và giới hạn | Recommendation |
|---|---|---|---|---|
| 1 | Index trùng | Already handled | So sánh 66 bộ (bảng, thứ tự cột hoặc biểu thức, predicate) trong [chiến lược index](../database/08_INDEX_STRATEGY.md) được 66 bộ khác nhau. Các cặp open/history và unread/feed khác phạm vi | Đo bằng EXPLAIN trên dữ liệu đại diện trước khi bỏ index có tiền tố chung. Không tạo thêm index cho PK/UNIQUE |
| 2 | Đổi tài khoản trên một thiết bị | Potential risk | UNIQUE(user_id, installation_id) cho phép A và B có hai liên kết trên cùng máy. Chỉ token_digest là duy nhất toàn cục, không chứng minh quyền sở hữu máy | Không đổi devices.user_id. Xác minh phiên hoặc bằng chứng chuyển đích, khóa cả hai chủ theo thứ tự, thu hồi phiên và token cũ, tăng token_version rồi mới gắn đích mới. Thử DBT-26 |
| 3 | Chủ session | Already handled | sessions.device_id → devices.user_id → users là đường duy nhất. RESTRICT trên FK cha không tự cấm UPDATE cột user_id bên con | Giới hạn writer, cấm chuyển chủ trên hàng hiện hữu. Kiểm chủ, expiry và revoked_at trên mọi yêu cầu, không tin userId do client gửi |
| 4 | Push sau logout hoặc đổi chủ | Potential risk | Delivery tham chiếu session và token_version nhưng FK không ràng buộc sessions thuộc người nhận thông báo. Provider có thể đã nhận trước lúc revoke | Ngay trước giao phải so notification.user_id với devices.user_id, phiên còn mở, token_version, opt-in, quyền và loại thông báo. Bỏ việc cũ. Push chỉ chứa tham chiếu mờ, mở link phải xác thực lại. Không thể rút push đã giao |
| 5 | Snapshot người nhận | Confirmed issue | Ba FK của moment_recipients chỉ chứng minh ba hàng tồn tại. Ví dụ A gửi B nhưng lưu friendship giữa C và D vẫn có thể qua FK. [TX-05](../database/09_TRANSACTION_CONCURRENCY.md) đã yêu cầu kiểm tại service | Trong cùng transaction khóa và so hai đầu với cặp chuẩn (asset.owner_id, recipient.user_id), kiểm active và block, từ chối cả lô nếu sai. Lặp lại khi đọc. Thêm ca sai cặp và kiểm tra writer ngoài API |
| 6 | Chủ media khi đăng | Potential risk | Chủ bài suy ra từ media_assets.owner_id nên không có hai author_id mâu thuẫn. UNIQUE(asset_id) không chứng minh người gọi là chủ | TX-05 khóa asset, đối chiếu chủ với session, loại moment, ready, hai biến thể chưa purge, chưa dùng. Cấm đổi owner và asset_id sau đăng |
| 7 | Hai refresh cùng lúc | Already handled | TX-09 khóa họ, dùng digest, generation và unique lá chưa dùng. Lần hai có thể bị coi là reuse thật và khóa họ sau khi lần đầu thành công | Gộp refresh ở client, phối hợp tab, không tự lặp sau mất ACK. Thử DBT-14 và DBT-15 với hai kết nối. Commit revoke trước trả lỗi |
| 8 | Cursor hết hạn | Already handled | [Giao thức sync](../database/13_REALTIME_SYNCHRONIZATION.md) tăng head dưới khóa, dọn tiền tố cùng floor. Cursor dưới floor hoặc vượt head buộc reset | Xóa cache cũ, snapshot và mốc cùng phiên đọc nhất quán, phát lại thay đổi sau mốc. Kiểm DBT-21 và DBT-22. Thay đổi thời hạn theo DB-B vẫn chờ duyệt |
| 9 | Kết bạn lại | Already handled | Recipient giữ F1 đã đóng. Giai đoạn F2 không được thay cho F1. Không có cơ chế FK tự cấm mở lại bằng UPDATE ended_at | Chỉ cho đóng một chiều, không sửa friendship_id. Thử DBT-17 trên detail, thumbnail và widget. Cache offline là giới hạn riêng |
| 10 | Prisma 7 | Recommendation | [Mapping](../database/15_PRISMA_MAPPING.md) dự kiến 49 CHECK cần SQL riêng. Trong 18 partial index, 17 có thể dùng Preview partialIndexes. pu_requests_pair dùng LEAST/GREATEST làm khóa biểu thức nên vẫn cần SQL | Nếu không bật Preview, quản lý đủ 18 bằng migration được review. Khi triển khai chốt bộ CLI, Client, adapter-pg cùng 7.10.1. Không tạo hai lần cùng index |

## Điều chỉnh đang chờ duyệt

Các điểm sau khác với [giả định cũ](../database/18_DATABASE_DECISIONS.md). Chưa sửa mô hình hay retention gốc.

| Mã | Trạng thái | Đề xuất mới và ảnh hưởng |
|---|---|---|
| DB-A | Proposed | Giữ username 30 ngày sau xóa, chỉ cho tái dùng email sau khi xóa hoàn tất và xác minh mới. Hiện xóa hồ sơ hoặc đặt email_norm NULL có thể giải phóng sớm. Cần cơ chế giữ chỗ tối thiểu, kiểm tra nguyên tử khi đăng ký và khi đổi tên. Tài khoản mới dùng UUID mới, không nối dữ liệu cũ |
| DB-B | Proposed | Sync 30 ngày thay 7 ngày, khóa client thường 7 ngày thay 24 giờ. Đánh giá dung lượng, dọn theo lô. Khóa automation sống qua toàn bộ retry và replay, không áp TTL chung cho running/uncertain. Cursor quá hạn phải full resync |
| DB-C | Proposed | MVP đặt authorization tại NestJS, giới hạn vai trò DB. Đánh giá RLS khi mở thêm writer hay đường đọc trực tiếp |
| DB-D | Pending Approval | Nhật ký xóa tối thiểu nằm ngoài phạm vi restore của DB nghiệp vụ. Giữ qua bản backup cũ nhất, áp lệnh xóa trước mở dịch vụ và không tự phát lại job cũ. Cần chốt nơi lưu, quyền và kiểm thử phục hồi |

Chưa chạy SQL, tạo Prisma schema hay migration. Các ca DBT tham chiếu [bộ kịch bản](../database/17_DATABASE_TEST_CASES.md) và chưa được thực thi.
