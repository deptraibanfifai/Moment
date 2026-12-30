# 01 · Moment — Ảnh riêng giữa những người bạn

**Phase 02 · Phân tích và thiết kế.** Moment giúp một người chụp hoặc chọn ảnh, quyết định chính xác ai được xem rồi chia sẻ trong vài thao tác. Bạn bè có thể mở ảnh từ lịch sử riêng, phản hồi bằng emoji và chọn hiển thị ảnh trên màn hình chính. Mục tiêu học tập là tự hoàn thiện một luồng từ Flutter đến lưu trữ, phân quyền, phân phối và vận hành.

## Phạm vi đã xác nhận

- Một sản phẩm độc lập có nhận diện, tài khoản, REST API, cơ sở dữ liệu và kho ảnh riêng. Không tích hợp API nội bộ, dùng lại tài khoản, mã nguồn, biểu trưng hay tài sản của Locket hoặc Locket Dio.
- Ưu tiên Web Desktop để phát triển, Web Mobile để thử bố cục và Android để thử phần cứng. Thiết kế mobile-first dù viết và chạy thử trên desktop trước. iOS có hợp đồng tương thích ngay từ đầu, nghiệm thu sau khi có macOS.
- Không có bảng tin công khai, follower, gợi ý người lạ hoặc quảng cáo. n8n tự lưu trữ hỗ trợ tự động hóa. Chủ dự án là một sinh viên làm 2–3 giờ/ngày.
- Đơn vị có giá trị nhỏ nhất là **một ảnh đến đúng người**. Khi thử với An, Bình, Chi đều là bạn, An chọn riêng Bình. Bình mở ảnh và phản hồi được, Chi không tìm thấy và không thể tải ảnh kể cả khi biết mã.

## Nghiên cứu tham khảo · 29/12/2026

[Xác minh] [Locket](https://locket.camera/) và [Locket Dio](https://locket-dio.com/) truy cập được nhưng phần trích xuất trang chủ không cung cấp đủ nội dung. Đối chiếu mô tả nhà phát hành trên [App Store](https://apps.apple.com/us/app/locket-widget/id1600525061), [Google Play](https://play.google.com/store/apps/details?id=com.locket.Locket) và [README công khai của Client-Locket-Dio](https://github.com/doi2523/Client-Locket-Dio). “Công bố” dưới đây chỉ xác nhận nội dung được mô tả, chưa đăng nhập, đo độ trễ hay kiểm thử sản phẩm thật.

| Khía cạnh | Locket công bố trên App Store | Locket Dio công bố trong README | Đề xuất cho Moment |
|---|---|---|---|
| Điểm vào và camera | Chạm widget, mở camera, chụp và gửi | Camera trên trình duyệt, đổi trước/sau, xem trực tiếp, quay video | Mở camera sau xác thực, luôn có nút chọn ảnh thay thế |
| Chia sẻ | Đưa ảnh đến màn hình chính bạn bè, có thể gửi riêng | Chọn file, xem trước, cắt vuông và thêm caption | Cho xem lại tên và số người nhận trước khi gửi |
| Quan hệ | Nhấn mạnh bạn thân, mô tả giới hạn 20 bạn | Tính năng xã hội cũng nằm trong roadmap, chưa đủ chứng cứ về quy trình duyệt | Hai bên đồng ý, không mặc định áp giới hạn 20 |
| Lịch sử | Lưu lịch sử, tổng hợp video theo tháng | Nêu khả năng xem lại Moment | Lịch sử theo quyền hiện tại, lịch tháng ở 1.5 |
| Tương tác | Emoji và thông báo, tránh đua số lượt | Nêu reaction, chưa xác minh thu hồi hoặc trạng thái đã xem | Một phản hồi hiện hành mỗi người, không bảng xếp hạng |
| Widget và nền | Widget theo người cụ thể, mô tả cập nhật nhanh | Nêu Firebase, IndexedDB và PWA, một số phần vẫn có trong roadmap | Widget native riêng cho Android/iOS, Web có lối tắt và push tùy khả năng |

[Giả định] Với Locket Dio, chuỗi chọn nguồn → cắt → caption → gửi được suy ra từ danh sách tính năng. Không đủ bằng chứng để kết luận thứ tự thực tế, cơ chế truy cập ảnh, độ bền offline, widget native hay API phía sau. Với Locket, mô tả tiếp thị không bảo đảm hệ điều hành luôn cho cập nhật tức thì. Xem [giới hạn nền tảng](13_PLATFORM_COMPATIBILITY.md).

## Hành trình và thước đo đề xuất

1. Người mới xác minh email, chọn username, tìm đúng người quen. Nếu chưa có bạn, vẫn thử camera, không gửi vào nhóm rỗng.
2. Người gửi xem trước ảnh và danh sách nhận. Gửi thành công khi backend xác nhận đã lưu, không đợi push. Thử nghiệm UX với mục tiêu tối đa ba lần chạm sau khi chụp nếu gửi tất cả và bỏ qua chỉnh sửa.
3. Người nhận mở từ lịch sử hoặc thông báo. Lịch sử vẫn chính xác khi socket mất kết nối. Widget chỉ hiển thị sau khi chủ thiết bị chủ động bật.
4. Chủ ảnh xóa hoặc người nhận chặn. Kiểm thử phải chứng minh mọi lần tải mới bị từ chối và cache được dọn khi thiết bị có thể đồng bộ.

**Tiêu chí demo đề xuất** — Hoàn tất câu chuyện ba người ở trên, lặp lại khi n8n ngừng hoạt động, khi kết nối quay lại và khi thu hồi quyền. Đo bằng dữ liệu thử, không thu ảnh hoặc caption để phân tích hành vi.

## Ranh giới giai đoạn

[Danh mục yêu cầu](02_SOFTWARE_REQUIREMENTS.md) bao gồm cả backlog. [Lộ trình](12_DEVELOPMENT_ROADMAP.md) tách bản demo nhỏ khỏi đích 1.0. [Nhật ký quyết định](15_DECISION_LOG.md) ghi rõ phần chưa được chủ dự án duyệt. Phase 02 chỉ có tài liệu. ERD, thiết kế dữ liệu chi tiết và triển khai nằm ngoài giai đoạn này.

[↑ Mục lục](INDEX.md)
