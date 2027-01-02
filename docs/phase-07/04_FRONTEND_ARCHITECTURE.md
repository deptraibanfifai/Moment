# 04 · Kiến trúc Flutter Web

Điểm vào [main.dart](../../frontend/lib/main.dart) bật URL dạng đường dẫn và gắn ProviderScope. [MomentApp](../../frontend/lib/app/app.dart) dựng Splash khi đọc sở thích, sau đó chuyển sang MaterialApp.router. Mỗi màn hình sử dụng cùng ColorScheme và bản dịch do Flutter tạo.

| Đường dẫn trong frontend/lib | Trách nhiệm |
|---|---|
| app/app.dart, shell.dart, theme.dart | Guard, chuyển cảnh, khung điều hướng responsive và theme |
| core/preferences.dart | Sở thích, quy tắc nhập và thử thách xác minh cục bộ |
| core/platform*.dart, ../web/media.js | Conditional import cho trình duyệt, DOM, đường dẫn, phiên tab, camera, trạng thái mạng |
| shared/ui.dart, widgets.dart, photo.dart | Nhập các thành phần chung, trường nhập, trạng thái, ảnh và nút |
| demo/models.dart, fixtures.dart, repository.dart | Mô hình trong bộ nhớ, dữ liệu hai ngôn ngữ và các lệnh thay đổi trạng thái |
| features/ | auth, camera, editor, moments, friends, notifications, profile, settings |
| l10n/ | ARB nguồn và thư mục mã sinh tự động |

## Luồng trạng thái

- Hai ChangeNotifierProvider của Riverpod được nhập từ `flutter_riverpod/legacy.dart`. `preferences` phát thay đổi theme, ngôn ngữ và cờ demo. GoRouter lắng nghe để đánh giá lại quyền truy cập. `vault` cấp một DemoRepository dùng chung trong ProviderScope. Kiểm thử ghi đè cả hai để không phụ thuộc bộ nhớ trình duyệt.
- Widget dùng `ref.watch` cho dữ liệu cần vẽ, `select` để chỉ cập nhật số huy hiệu hoặc chế độ chạy và `ref.read` trong callback. Ví dụ, `send` kiểm tra người nhận, tạo Shot rồi thông báo một lần cho History, Feed và Profile. Widget lưu tạm lựa chọn, chuỗi tìm kiếm, trạng thái bận và controller.
- Không có yêu cầu nghiệp vụ qua mạng. Web dùng package:web và dart:js_interop. Bản fallback phục vụ kiểm thử Dart và hiển thị trạng thái thiếu camera. Cần adapter nền tảng và kiểm thử riêng trước khi bật trên di động native.

## Phụ thuộc

Dùng Flutter 3.50.4 và Dart 3.14.4. Gói material_ui hiện có được giữ lại. Thêm flutter_localizations, flutter_web_plugins từ SDK và intl, flutter_riverpod, go_router, shared_preferences, lucide_icons_flutter, flutter_svg, web. Các phiên bản được khóa trong [pubspec.lock](../../frontend/pubspec.lock). Không dùng dependency override. Chưa thêm HTTP client hoặc plugin camera native. Trình duyệt cung cấp trực tiếp MediaStream, chọn tệp và kéo thả.

Xem [hướng dẫn phát triển](12_DEVELOPER_GUIDE.md) để thay thế nguồn dữ liệu khi dịch vụ thật sẵn sàng.

Đã kiểm tra tệp LICENSE của các phiên bản cài đặt. flutter_riverpod, flutter_svg và lucide_icons_flutter dùng MIT. go_router, intl, shared_preferences, web và material_ui dùng BSD. Khi phân phối, giữ thông báo bản quyền trong gói NOTICES do Flutter tạo và giấy phép riêng của font. Xem [nguồn tài nguyên](ASSET_CREDITS.md).
