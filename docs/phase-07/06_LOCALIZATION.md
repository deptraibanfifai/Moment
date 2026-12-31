# 06 · Tiếng Việt và English

Tiếng Việt và giao diện tối là mặc định. Đổi ngôn ngữ ở Welcome, biểu mẫu hoặc Cài đặt. Chọn Sáng, Tối hoặc Hệ thống tại Cài đặt. Ứng dụng áp dụng ngay và dùng SharedPreferencesAsync để lưu `moment.locale` và `moment.appearance` theo origin. Khi bộ nhớ bị chặn, phiên đang mở vẫn dùng được. Hai cổng 5173 và 8080 có vùng lưu riêng.

- [app_vi.arb](../../frontend/lib/l10n/app_vi.arb) là mẫu, [app_en.arb](../../frontend/lib/l10n/app_en.arb) là bản dịch. Hai tệp cùng 203 khóa nội dung, loại trừ siêu dữ liệu. Tên Moment, tên riêng và nội dung người dùng nhập được giữ nguyên.
- Thêm khóa và khai báo placeholder vào ARB, giữ tên và kiểu giống nhau. Với số lượng dùng mẫu ICU như `friendCount`, `minutes` hoặc `sendCount`. Chạy `flutter gen-l10n` trong frontend, dùng `context.t` trong widget, thêm kiểm thử cả hai ngôn ngữ. Không sửa tệp sinh trong lib/l10n/generated.
- `stamp` và `groupDay` dùng thời gian thiết bị, bản dịch tương đối và DateFormat của intl. Caption mẫu có hai bản trong fixtures. Đổi locale cũng đổi thuộc tính lang của tài liệu HTML.
- Lỗi xác thực, lời nhắc camera, nút, tooltip và hộp thoại dùng cùng nguồn chuỗi. Để kiểm tra nội dung dài, bật English, thu cửa sổ về 320 px, tăng tỷ lệ chữ và dùng bàn phím đi qua từng trường.
