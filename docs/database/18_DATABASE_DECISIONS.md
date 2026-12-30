# 18 · Nhật ký quyết định dữ liệu

**Phase 03 · 29/12/2026 · Proposed / Pending Approval.** Đã đọc 18 tệp trong docs, gồm hai báo cáo thiết lập và [nhật ký Phase 02](../15_DECISION_LOG.md). Các nguyên tắc D01–D08 vẫn áp dụng trong phạm vi tương ứng. Yêu cầu mới cho phép thiết kế ERD trên giấy, chưa cho phép dựng database. Các lựa chọn dưới đây là giả định để xây dựng một mô hình nhất quán.

## Đối chiếu trước thiết kế

| Chỗ dễ hiểu khác nhau | Hệ quả nếu làm theo nghĩa hẹp | Cách xử lý trong thiết kế |
|---|---|---|
| [BR-MOMENT-003](../04_BUSINESS_RULES.md) đòi quan hệ gốc, trong khi chỉ truy vấn danh sách bạn hiện tại có vẻ đủ cho [UC-06](../03_USE_CASES.md) | Kết bạn lại làm hiện ảnh cũ | Mỗi lần chấp nhận sinh ID riêng. Recipient giữ ID gốc bất biến, không cập nhật sang ID mới |
| [Backend](../07_BACKEND_ARCHITECTURE.md) yêu cầu khóa cặp ngay khi chưa có request | Khóa truy vấn không trả dòng không loại trừ insert đồng thời | Khóa hai hàng users có sẵn theo thứ tự UUID, sau đó kiểm tra lại và dùng unique từng phần |
| [WF-01/02](../08_AUTOMATION_ARCHITECTURE.md) qua n8n, [bảo mật](../10_SECURITY_AND_PRIVACY.md) cấm lộ OTP | Lưu payload thư trong outbox sẽ lộ mã | Chỉ lưu tham chiếu thử thách. Worker NestJS tạo mã trước lúc gửi. ACK có nhiều cấp |
| [WF-03](../08_AUTOMATION_ARCHITECTURE.md) có ví dụ HTTP 200 dispatched, webhook cũng có thể trả 202 | Không thể suy ra người dùng nhận push chỉ từ HTTP | Ghi nhận riêng workflow, provider, thiết bị. 202 nghĩa là đã nhận việc |
| [Realtime](../07_BACKEND_ARCHITECTURE.md) cần thứ tự commit, ID có thể phát sớm | Cursor dựa trên ID hoặc timestamp có thể nhảy qua giao dịch chậm | Cấp số dưới khóa theo tài khoản, log thay đổi riêng, quản lý mốc đã dọn |
| [BR-AUTH-005](../04_BUSINESS_RULES.md) yêu cầu xóa, [retention](../10_SECURITY_AND_PRIVACY.md) cần bảo toàn ảnh của người khác và bản sao lưu | Cascade từ users có thể xóa nhầm hoặc để ảnh mồ côi | Khóa quyền trước, xóa theo thứ tự, giữ dấu xóa tối thiểu cho restore |
| [FR-NOTIFY-008](../02_SOFTWARE_REQUIREMENTS.md) là A+, còn UC-08 và test mô tả inbox | Không biết có cần hai bảng inbox không | Đề xuất notifications cho inbox UI, idempotency_keys cho callback máy, không tạo inbox_events riêng |
| [FR-BASE](../02_SOFTWARE_REQUIREMENTS.md) và [UI](../09_UI_UX_SPECIFICATION.md) có hành vi không cần DB | Dễ tạo bảng cho state tạm hoặc màn hình | Ghi đúng lớp thực hiện trong [traceability](16_REQUIREMENT_TRACEABILITY.md) |
| [Đối chiếu stack](../13_PLATFORM_COMPATIBILITY.md) thấy nhãn latest lệch major | Ghép nhầm CLI 8 và Client 7 | Chỉ xét bộ 7.10.1, phiên bản cụ thể xem [mapping](15_PRISMA_MAPPING.md) |

## Trạng thái quyết định

| Mã | Trạng thái | Phương án và phần cần chốt |
|---|---|---|
| Q01 | Proposed | Đóng giai đoạn cũ vĩnh viễn khi hủy/chặn. Giữ chứng cứ liên kết tới khi dọn các lượt nhận |
| Q02 | Proposed | Một pending mỗi cặp, không tự chấp nhận khi gửi chéo. Đóng băng danh sách và giai đoạn được chọn, lỗi một người thì không gửi |
| Q03 | Proposed | Một hàng reaction hiện hành kể cả dấu gỡ, first/last cho view. Không tính widget |
| Q04 | Proposed | Giữ bài đến khi xóa. Ngừng cấp quyền ngay sau commit, mục tiêu dọn file trong 24 giờ, backup 30 ngày |
| Q05 | Proposed | Username ASCII chữ thường, email chuẩn hóa, một họ refresh mỗi phiên, chỉ một phiên mở mỗi liên kết thiết bị |
| Q06 | Proposed | Outbox và sổ chống lặp dùng chung cho request/callback, inbox UI và log sync riêng |
| Q07 | Proposed | Chi tiết 1.0, chưa tạo bảng cho 1.5/2.0 |
| Q08 | Pending Approval | Demo C có thể tải lại snapshot. Phần Extended bổ sung push, sync gia tăng và audit trước nghiệm thu 1.0 |
| Q09 | Pending Approval | Ảnh tĩnh 10 MiB, 20 MP, cạnh 1600/320. Giới hạn theo ảnh đầu vào khác giới hạn biến thể. Caption 200 grapheme |
| Q10 | Pending Approval | Widget bật cục bộ, thumbnail 15 phút. Không đồng bộ ghim nhiều widget trong MVP |
| Q11 | Pending Approval | Chọn nhà cung cấp email, FCM và bằng chứng giao. Mã thiết bị lưu mã hóa, không ghi địa chỉ vào event |
| Q12 | Pending Approval | PostgreSQL 17, Prisma 7.10.1, driver pg. Chốt Preview hay migration tùy chỉnh và kiểm tra TLS trước triển khai |
| Q13 | Pending Approval | Chốt múi giờ cặp khi thêm streak. Giữ thời gian UTC và ID giai đoạn từ bây giờ, chưa thêm bảng ngày |

## Khoảng trống cần quyết định thêm

- **DB-A · Proposed** — Sau khi xóa tài khoản, đề xuất giải phóng username/email sau bước ẩn danh. Không gắn dữ liệu cũ vào ID mới. Cần chốt thời gian chống mạo danh trước khi mở đăng ký lại.
- **DB-B · Proposed** — Giữ đồng bộ gia tăng 7 ngày và khóa thao tác client 24 giờ. Quá hạn buộc tải lại hoặc xác nhận ý định mới. Cần đo tải khi người dùng có nhiều bạn.
- **DB-C · Pending Approval** — Không chọn RLS ở MVP. Tất cả truy cập qua service và vai trò DB tối thiểu. Đánh giá lại nếu có thêm bên đọc trực tiếp.
- **DB-D · Pending Approval** — Cần xác nhận nơi lưu nhật ký xóa tối thiểu độc lập với bản backup và khả năng đối soát trạng thái gửi thư của nhà cung cấp.

[Những điều kiện trước Phase 04](00_DATABASE_INDEX.md).

[↑ Mục lục database](00_DATABASE_INDEX.md)
