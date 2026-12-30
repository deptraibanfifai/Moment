# 14 · Rủi ro kỹ thuật và kế hoạch giảm thiểu

**Đề xuất đánh giá ban đầu** cho một người thực hiện. Xác suất và ảnh hưởng định tính, chưa phải kết quả đo. Ưu tiên kiểm chứng vấn đề khó đảo ngược hoặc có thể làm lộ ảnh trước tính năng trang trí. Mốc trong bảng là thời điểm phải có bằng chứng, không phải lịch triển khai Phase 02.

| Mã | Rủi ro | Xác suất / ảnh hưởng | Dấu hiệu hoặc bài thử | Hành động và phương án dự phòng | Mốc |
|---|---|---|---|---|---|
| R01 | Quyền xem sai khi hủy bạn, chặn, xóa hoặc kết bạn lại | Vừa / rất cao | TC-10, 14, 21. Đọc được thumbnail dù detail lỗi | Policy duy nhất, đóng quan hệ cũ, kiểm tra mọi biến thể và tác vụ chờ. Dừng phát hành nếu còn đọc trái phép | Chốt trước Phase 03, thử M3–5 |
| R02 | Widget hiển thị ảnh đã thu hồi khi app ngủ | Cao / rất cao | TC-23–24, kiểm tra launcher sau force-stop, reboot và offline | Opt-in, thumbnail có hạn, ô trống, thử M9 sớm. Nếu không đạt, chỉ demo bằng ảnh giả và công bố phần còn chặn | Sau M0 và trước demo widget thật |
| R03 | Lỗi refresh đồng thời hoặc bị đánh cắp phiên | Vừa / rất cao | TC-04, nhiều 401, logout dây chuyền | Một lần refresh đồng thời, phối hợp tab, revoke từng họ, thử token bị dùng lại. Khi mơ hồ buộc đăng nhập lại | M1 |
| R04 | Sharp quá tải hoặc ổ đĩa đầy | Cao / cao | RSS API vượt ngân sách 1,5 GiB, swap tăng, còn dưới 10 GiB hoặc p95 vượt NFR-04 | Giới hạn byte/pixel trước xử lý, một job, dọn file, hạn mức. Dưới 5 GiB dừng upload mới, giữ quyền đọc | M4 |
| R05 | File tồn tại nhưng DB rollback hoặc mất file sau restore | Vừa / cao | Ngắt tiến trình giữa các bước, đối chiếu tham chiếu và checksum | Vùng tạm, marker ready, cleanup có lease, backup nhất quán. Không xóa mồ côi nếu chưa xác minh được DB | M4–5 |
| R06 | Retry tạo bài hoặc gửi thông báo trùng | Cao / cao | TC-13, 20, 22. Timeout sau commit hoặc provider nhận nhưng chưa ACK | Khóa riêng từng thao tác, dedup theo đích, đối soát trạng thái chưa rõ. Không retry mù | M1, M5, M8 |
| R07 | n8n ngừng, OTP chậm hoặc rò dữ liệu qua execution | Vừa / cao | Tác vụ OTP quá 60 giây, log có dữ liệu giả, webhook liên tiếp lỗi | Mã tham chiếu mờ, timeout, tắt lưu, outbox có giới hạn và cảnh báo độc lập. Khôi phục việc hợp lệ, không bỏ xác minh | M1 và M8 |
| R08 | Realtime mất sự kiện khi đổi mạng | Cao / cao | TC-17–18, lệch lịch sử hai máy sau reconnect | REST bù và full sync, thử proxy WebSocket. Nếu chưa ổn định cho làm mới thủ công và đánh dấu M6 chưa đạt | M6 |
| R09 | HTTP qua LAN không dùng được camera, push hoặc cookie | Cao / cao | Origin không secure, chứng chỉ lỗi trên điện thoại | TLS 8080 có trust, thử máy thật sớm, fallback picker. Không sửa Nginx hoặc bỏ xác minh TLS | M0, M4 |
| R10 | Không có thiết bị, macOS hoặc khóa APNs | Cao / cao | Chưa kiểm thử phần cứng, signing, force-stop | Mượn Android, chọn AVD nhẹ sau khi đánh giá tài nguyên. Trì hoãn nghiệm thu iOS, dùng adapter giả cho logic chung | M0, M8–9 |
| R11 | Prisma CLI và client lệch major, plugin không tương thích JDK/Gradle | Vừa / cao | Metadata lệch, build native hoặc generate lỗi | Chốt cặp tương thích, lockfile, thử build tối thiểu. Đổi phiên bản package có ghi nhận, không thay stack | M0 |
| R12 | Push đến sau khi nội dung bị xóa hoặc sai người dùng thiết bị | Vừa / cao | TC-19, 21. Token cũ vẫn nhận khi đăng xuất | Token theo phiên, kiểm tra trước gửi và khi mở link, nội dung chung. Dùng inbox nếu không hỗ trợ | M8 |
| R13 | Phạm vi vượt thời gian học kỳ | Cao / cao | Giờ thực vượt dự kiến 20% hai module liên tiếp | Giữ luồng C và thử nghiệm widget, điều chỉnh mốc A với chủ dự án. Không cắt kiểm tra quyền | Cuối mỗi module |
| R14 | Tác vụ theo ngày chạy hai lần hoặc sai múi giờ | Vừa / vừa | Đổi ngày, DST, 29/2 và chạy bù | Đồng hồ giả, UTC cho lịch, ngày địa phương làm khóa, xử lý lặp an toàn | Trước M10 và M11 |

## Ba thử nghiệm có giá trị sớm

1. **Thu hồi quyền** — Viết trước kịch bản An, Bình, Chi theo [TC-10 và TC-14](11_TESTING_STRATEGY.md). Đối chiếu cùng một quyết định trên sáu đường gồm danh sách, detail, thumbnail, download, reaction và deep link. Mọi sai khác là lỗi chặn.
2. **Widget** — [Thử sau M0](06_FRONTEND_ARCHITECTURE.md) bằng ảnh giả. Ghi độ trễ khi được phép chạy và lúc không chạy. Quyết định chọn RemoteViews hoặc Glance dựa vào bằng chứng trên launcher.
3. **Giao việc** — Sau M1 mô phỏng n8n treo, API tạo thử thách nhưng không gửi, worker crash giữa claim và ACK. Khôi phục phải không tạo mã song song hợp lệ hoặc làm sống lại yêu cầu đã thay thế.

## Điều kiện xem xét lại kiến trúc

Chỉ cân nhắc worker riêng nếu số liệu cho thấy xử lý ảnh làm nghẽn API dù đã giới hạn. Chuyển sang S3-compatible khi storage local và backup không còn phù hợp. Chỉ nghiên cứu hạ tầng chia sẻ trạng thái socket khi thực sự cần nhiều tiến trình API. Mỗi thay đổi phải có quyết định mới trong [nhật ký](15_DECISION_LOG.md).

[↑ Mục lục](INDEX.md)
