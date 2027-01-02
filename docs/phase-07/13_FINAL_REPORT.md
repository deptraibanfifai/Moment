# 13 · Bàn giao Phase 07

## Sản phẩm

Đã triển khai [21/21 màn hình](07_SCREEN_SPECIFICATIONS.md) của Moment trên Flutter Web. Mặc định tiếng Việt và Midnight Violet tối. Có tiếng Anh, giao diện sáng và chế độ theo hệ thống. Đã thay biểu tượng, favicon, manifest và tiêu đề trên Web. Xem [ảnh giao diện](00_INDEX.md).

- [Bản demo cục bộ](http://localhost:5173) cho phép dùng ảnh mẫu, thư viện, kéo thả hoặc camera của trình duyệt. Cắt, lật, xoay và zoom tạo ảnh mới. Chọn bạn và gửi để xem thay đổi trong History, Feed và Profile. Có thể thử đăng ký bằng dữ liệu giả, mời bạn, phản ứng và đổi tùy chọn.
- [Bản mặc định qua Caddy](http://localhost:8080) tắt demo, không thực hiện xác thực giả và không gọi API nghiệp vụ. Đã giữ nguyên cấu hình Caddy, bốn container của Moment và các tệp cấu hình cục bộ.
- Cơ sở Git là `70d7c17` của `feature/phase-06-database`. Khi kiểm tra, `origin/main` ở `240c325` mới có một phần Phase 06. Chỉ bàn giao nhánh [feature/phase-07-flutter-web-ui](https://github.com/deptraibanfifai/Moment/tree/feature/phase-07-flutter-web-ui). Chưa tạo PR hay merge vào main.

## Số liệu

| Hạng mục | Kết quả |
|---|---|
| Kiểm thử | [33 Flutter và 22 hạ tầng đạt](11_TESTING_REPORT.md), analyze sạch, 10 viewport gồm 1 màn hình ngang bổ sung |
| Bản Web release mặc định | 49.254.270 byte, khoảng 46,97 MiB. Riêng main.dart.js là 3.727.440 byte. |
| Bản Web release demo | 49.255.657 byte, khoảng 46,97 MiB |
| 30 ảnh và 14 avatar WebP | 5.021.224 byte, khoảng 4,79 MiB |
| 26 ảnh chụp màn hình | 1.077.366 byte, khoảng 1,03 MiB |

Kích thước build là tổng tệp chưa nén trên đĩa, gồm các biến thể CanvasKit đóng gói cục bộ. Trình duyệt chỉ tải các tệp cần dùng. Hai bản dùng cùng danh mục tài nguyên, bản mặc định vẫn chứa ảnh mẫu tĩnh. Không đưa nội dung riêng tư vào assets.

## Giới hạn và bước tiếp theo

Ảnh và dữ liệu nghiệp vụ demo mất khi tải lại. OTP, gửi ảnh cho bạn, lời mời, thông báo và phiên thiết bị đều mô phỏng. Camera đã chạy qua API trình duyệt với video giả lập. Cần kiểm tra lại thiết bị thật, đặc biệt camera trước/sau, đèn và áp lực bộ nhớ khi giải mã. Chưa thử đa trình duyệt hay đánh giá toàn diện với công nghệ hỗ trợ.

Có thể dùng bản này làm đầu vào thiết kế hợp đồng API cho Phase 08. Cần thống nhất cách đồng bộ Phase 06 trước khi tích hợp, sau đó kiểm tra lại xác thực máy chủ, quyền xem ảnh và vòng đời tệp. Chưa triển khai Phase 08, PWA hoặc native. Xem [hướng dẫn chuyển nguồn dữ liệu](12_DEVELOPER_GUIDE.md).

## Phase 07.1

Đã sửa deep link có bộ lọc, định dạng giờ và xử lý lỗi liệt kê camera. Build release đạt. 41 kiểm thử Flutter, 22 kiểm thử script và 2 kiểm thử adapter đạt. Đã kiểm tra Chrome và bổ sung hai ảnh Register. Hạ tầng local đang chờ quyền khởi động Docker. Merge đang chờ toàn bộ dependency Phase 06 trên main. Xem [kết quả, số đo và lệnh phục hồi](14_FINAL_UI_REVIEW.md) và [mapping DTO](15_API_INTEGRATION_READINESS.md).
