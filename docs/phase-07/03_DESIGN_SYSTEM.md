# 03 · Midnight Violet

[theme.dart](../../frontend/lib/app/theme.dart) định nghĩa InkTone, Space, CurvesUI, theme chữ và ColorScheme. Mặc định nền #0D0D12, mặt phẳng #181820, vùng nổi #22222E. Chữ chính #FAFAFA, chữ phụ #A1A1AA. Nền sáng #F8F7FC, bề mặt trắng, chữ #18181B và #62626B. Tím và hồng dành cho CTA chính hoặc tín hiệu được chọn. Nút chuyển sắc dùng chữ tối. Trên nền sáng chuyển sang tím #7C3AED. Thông báo lỗi có câu hướng dẫn kèm biểu tượng.

Be Vietnam Pro hỗ trợ dấu tiếng Việt. Tiêu đề lớn 54 px, màn hẹp giảm về 27–33 px. Nội dung 15–17 px, chú thích 12–13 px. Khoảng cách theo bội số 4. Bo tròn 8, 12, 16, 24, ảnh camera 32 px. Nút biểu tượng có vùng tương tác tối thiểu 44 px.

[widgets.dart](../../frontend/lib/shared/widgets.dart) chứa nút, biểu mẫu, trạng thái trống, lỗi, tải, hộp thoại và bottom sheet. [photo.dart](../../frontend/lib/shared/photo.dart) hiển thị avatar, ảnh và hiệu ứng hover. Chuyển trang 205 ms, nút nhấn 130 ms, khung ảnh 240 ms. Thời lượng tùy chỉnh về 0 khi người dùng yêu cầu giảm chuyển động. InkWell và TextButton cung cấp focus bàn phím. Việc thử với trình đọc màn hình trên thiết bị thật vẫn cần thiết.

Tỷ lệ tương phản tính theo độ chói tương đối của các cặp màu đặc. Chữ chính trên nền tối 18,6:1, chữ phụ trên panel tối 6,9:1, chữ chính trên nền sáng 16,6:1 và chữ phụ trên nền trắng 6,0:1. Chữ #181124 trên hai đầu dải màu đạt 6,7:1 và 6,9:1. Các giá trị này không bao quát mọi nền ảnh hoặc trạng thái tương tác.
