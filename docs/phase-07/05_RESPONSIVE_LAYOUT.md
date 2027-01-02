# 05 · Bố cục thích ứng

| Chiều rộng CSS | Giao diện |
|---|---|
| 320–479 px | Một cột, SafeArea, lề 12–20 px. Thanh dưới có 5 đích, camera ở giữa. |
| 480–767 px | Vẫn dùng thanh dưới. Camera giới hạn cạnh 540 px để giữ nút chụp gần ảnh. |
| 768–1023 px | Rail rộng 86 px. Tách cột gửi khi nội dung còn ít nhất 670 px. |
| 1024–1439 px | Sidebar rộng 226 px. Bảng bên phải hiện khi vùng camera còn ít nhất 845 px. |
| Từ 1440 px | Sidebar 254 px. Tổng chiều rộng giới hạn 1600 px, camera tối đa 635 px. |

MediaQuery cung cấp viewport, tỷ lệ chữ và bàn phím. LayoutBuilder đo phần thực còn lại sau sidebar. Khi chữ lớn, sidebar có thể thu thành rail. Welcome chuyển từ ảnh phía trên sang ảnh cạnh tiêu đề. Camera lấy cả chiều cao làm giới hạn, khung ảnh luôn vuông và cuộn được nếu cửa sổ thấp. Lịch sử dùng SliverGrid.builder với 2–5 cột.

Trong Editor và Send, thanh dưới nhường chỗ cho thao tác với ảnh. Trên màn hình hẹp có hơn 360 px chiều cao khả dụng, nút Gửi được giữ dưới vùng nội dung cuộn. Khi thiếu chiều cao, nút trở lại luồng cuộn. Có thể kéo dải bạn bè bằng chuột, vuốt ngang Feed hoặc dùng phím mũi tên.

[Ma trận kiểm thử](11_TESTING_REPORT.md) bao gồm dọc, ngang, ngưỡng breakpoint và tăng cỡ chữ. Để thử thủ công hãy đổi kích thước trong DevTools, kiểm tra vùng focus bằng Tab và làm lại sau khi chuyển ngôn ngữ.
