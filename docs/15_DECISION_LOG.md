# 15 · Nhật ký quyết định

**Mốc 29/12/2026 · Phase 02**. Trạng thái “đã chốt” căn cứ yêu cầu của chủ dự án. “Chờ duyệt” là khuyến nghị để phân tích thống nhất trong bộ tài liệu, chưa phải phê duyệt. Khi thay đổi, ghi ngày, người duyệt, lý do, phương án thay thế và mã bị thay thế. Không tái sử dụng mã FR/BR cũ cho nghĩa mới.

## Quyết định đã chốt

| Mã | Quyết định | Hệ quả |
|---|---|---|
| D01 | Moment độc lập, bạn bè hai chiều, ảnh riêng, camera-first | Không dùng API Locket, không follower, feed công khai, quảng cáo hoặc khám phá người lạ |
| D02 | Flutter Stable, Dart, Material 3, Riverpod, GoRouter và Dio. Web Desktop, Web Mobile, Android trước | Tách adapter, thiết kế iOS ngay, kiểm chứng sau trên macOS |
| D03 | Modular Monolith với NestJS, TypeScript, Node 24 LTS, Prisma, PostgreSQL, REST, Swagger, JWT/refresh, Socket.IO và Sharp | Dùng module và transaction cục bộ. Không bổ sung Redis, Kafka, Kubernetes hoặc tách microservices lúc đầu |
| D04 | Kho local private sau abstraction, có đường chuyển S3-compatible | Không phục vụ ảnh qua thư mục public, cần kế hoạch dọn và backup |
| D05 | n8n self-hosted cho automation, NestJS nắm nghiệp vụ, quyền và DB | Tách credential, không gọi n8n từ UI, không dùng n8n truy cập DB nghiệp vụ |
| D06 | Ubuntu, Docker Engine, Docker Compose, Caddy, Git/GitHub. Nginx giữ nguyên cổng 80 | Dự kiến Caddy 8080, Web 5173, API 3000, PostgreSQL 5432, n8n 5678 |
| D07 | 1.0 gồm widget Android cơ bản, realtime và thông báo. 1.5 mở rộng social, widget iOS và memories. 2.0 là backlog nâng cao | Bản rút gọn chỉ là đề xuất demo trung gian. *(Lịch sử Phase 02 — được cập nhật bởi D09 ở Phase 06.1.3)* |
| D08 | Chỉ phân tích, tài liệu và Mermaid ở Phase 02 | Không sinh ứng dụng, schema, migration, ERD, cấu hình runtime hoặc workflow thực |
| D09 | **Phase 06.1.3 (31/12/2026) — Flutter Web-First:** Giữ Flutter, Riverpod, GoRouter, Dio, NestJS, PostgreSQL, Prisma, Socket.IO, n8n, Docker, Caddy. **Version 1.0** ưu tiên Desktop Web, Mobile Web, Tablet Web, Responsive, PWA (khi hỗ trợ), camera trình duyệt, gallery upload, realtime, Web notification (khi hỗ trợ). **Version 1.5** gồm Android app, Android Home Screen Widget, Android native. **Version 2.0** gồm iOS app, iOS Widget, native nâng cao | Giữ nguyên source Android/iOS trong repo nhưng không build APK/chạy Gradle/cài NDK trong Phase 06. Schema DB phải hỗ trợ đa nền tảng (hỗ trợ cả Web Push subscription lẫn device token metadata cho 1.5/2.0), không phụ thuộc riêng Android |

## Câu hỏi ưu tiên trước thiết kế dữ liệu

Chủ dự án có thể duyệt theo từng mã. Các lựa chọn khác nhau làm thay đổi cách lưu trạng thái và quan hệ. Không tự suy diễn im lặng là phê duyệt.

| Mã | Điều cần quyết định | Mặc định đề xuất | Phương án khác và ảnh hưởng |
|---|---|---|---|
| Q01 | Hủy bạn có thu hồi lịch sử và có trả lại khi kết bạn lại? | Thu hồi giữa cặp ngay, quan hệ mới không mở ảnh cũ. Chặn cũng thu hồi | Giữ ảnh sau khi hủy cần tách quyền lịch sử khỏi quan hệ hiện tại. Xem BR-FRIEND-004–006 |
| Q02 | Mời chéo và xác định người nhận “Tất cả” thế nào? | Mời chéo yêu cầu bấm chấp nhận. Đóng băng tập nhận đã xem lại. Sai một người thì từ chối toàn bộ | Tự kết bạn hoặc gửi một phần đổi trạng thái, cần giải thích và theo dõi kết quả theo người |
| Q03 | Ai được xem phản hồi và thời điểm tính đã xem? | Tác giả thấy lượt xem, reaction chỉ giữa hai người, một emoji hiện hành, chỉ mở chi tiết mới tính | Nhiều emoji hoặc hiển thị chéo làm tăng dữ liệu và rủi ro lộ quan hệ |
| Q04 | Phạm vi xóa và thời hạn giữ nội dung? | Giữ đến khi xóa, khóa quyền ngay, dọn file trong 24 giờ, backup 30 ngày. Xóa tài khoản thu hồi toàn bộ bài của chủ tài khoản | Thùng rác hay tự hết hạn cần thêm trạng thái và quy trình khôi phục |
| Q05 | Danh tính và vòng đời phiên? | Username chữ thường duy nhất, tìm chính xác, email xác minh, một phiên mỗi lần đăng nhập trên thiết bị, rotate theo họ. Reset khóa mọi phiên | Tên có Unicode hoặc giới hạn số thiết bị cần chính sách chuẩn hóa và thay phiên |
| Q06 | Có duyệt outbox, inbox và đồng bộ theo cursor? | Cùng commit nghiệp vụ và outbox, kết quả giao theo đích, inbox cho 1.0, lưu mốc thay đổi/thu hồi để bù | Làm mới toàn bộ giảm chi phí demo. Nếu dùng cho 1.0 cần chứng minh không bỏ sót thu hồi và chấp nhận tải cao |
| Q07 | Cần mô hình hóa đến đâu cho 1.5 và 2.0? | Thiết kế chi tiết 1.0 ở Phase 03. Ghi điểm mở rộng, chưa đưa chat, scheduled, streak, AI vào phạm vi triển khai | Mô hình hóa tất cả sớm tăng thời gian và giả định khi nghiệp vụ còn thay đổi |

## Quyết định có thể chốt sau nhưng cần trước triển khai liên quan

| Mã | Đề xuất chờ duyệt | Thời điểm và lý do |
|---|---|---|
| Q08 | Dùng demo C làm mốc học kỳ, giữ A là phần còn lại của 1.0 | Trước lập lịch. Xác nhận số tuần, giờ và khả năng mượn Android |
| Q09 | Ảnh tĩnh tối đa 10 MiB, 20 MP, cạnh 1600/320 px, caption 200 grapheme, không HEIC gốc trong 1.0 | Trước M4 để dự toán RAM, dung lượng và UX iPhone |
| Q10 | Android RemoteViews qua home_widget, bật riêng, cache 15 phút, cho phép ảnh hiện trên launcher sau cảnh báo | Trước thử M9. Nếu không chấp nhận rủi ro snapshot, cân nhắc chỉ hiện nút mở trong môi trường nhạy cảm |
| Q11 | n8n điều phối bằng tham chiếu. NestJS giao email và FCM, Web Push tùy hỗ trợ, iOS qua APNs | Trước M1/M8. Cần chọn dịch vụ email, chi phí, Firebase project và phạm vi thử nghiệm, chưa cần thông tin bí mật |
| Q12 | Chốt cặp Prisma cùng phiên bản và PostgreSQL được hỗ trợ, HTTPS nội bộ 8080 với domain thử | Trước M0. Xem [phát hiện tương thích](13_PLATFORM_COMPATIBILITY.md), không thay công nghệ |
| Q13 | Ngày streak theo múi giờ cố định của cặp, cả hai cùng gửi trong ngày | Trước 1.5. Chọn quy tắc di chuyển múi giờ và thay đổi lịch sử khi hủy bạn |

## Đánh giá chuyển pha

**Đủ để trình duyệt Phase 02.** Đã có phạm vi, câu chuyện người dùng, quy tắc, biên quyền, lỗi cạnh tranh, hợp đồng đồng bộ và tiêu chí kiểm thử. Khuyến nghị xác nhận Q01–Q07 trước khi cố định ERD và ràng buộc dữ liệu. Thiếu thiết bị, APNs hoặc build tích hợp chưa cản trở phân tích dữ liệu. Chỉ bắt đầu Phase 03 khi có yêu cầu riêng.

[↑ Mục lục](INDEX.md)
