# 06 · Kiến trúc Flutter và widget

**Xác nhận** — Flutter Stable, Dart, Material 3, Riverpod, GoRouter, Dio. Feature-first cho bốn bề mặt. **Đề xuất** — Chia nhỏ bên trong feature khi có nghiệp vụ, tránh tạo nhiều lớp cho màn hình tĩnh. Các đường dẫn dưới đây chỉ là kế hoạch.

## Cấu trúc và luồng dữ liệu

```text
frontend/
  lib/
    app/                 bootstrap, router, theme, cấu hình
    core/                network, session, platform, errors, design_system
    features/
      auth/ profile/ friends/ camera/ realtime/
      notifications/ widget_settings/
      moments/
        presentation/    screen, component, trạng thái hiển thị
        application/     controller gửi, phân trang, đồng bộ
        domain/          bản nháp và quy tắc chọn người nhận phía UI
        data/            repository, DTO và ánh xạ lỗi
  android/               Kotlin AppWidget, receiver và cấu hình liên kết
  ios/                   Runner và Widget Extension bằng Swift
  web/                   manifest, service worker push nếu hỗ trợ
  test/ integration_test/
```

1. Widget chỉ gửi ý định và quan sát state. Controller Riverpod điều phối bất đồng bộ qua repository được inject. Repository ánh xạ DTO sang model và lỗi có thể xử lý. Không gọi Dio trong build.
2. Phiên, cấu hình, theme và kết nối thuộc phạm vi ứng dụng. Lịch sử, danh sách bạn và connector widget gắn với tài khoản. Đóng socket, hủy tác vụ, tăng số thế hệ phiên rồi hủy provider khi đổi tài khoản. Bỏ kết quả cũ trả về muộn.
3. Tách State của lịch sử theo bộ lọc và cursor. Đánh dấu stale khi nhận event. Một request hợp nhất cho nhiều tín hiệu, upsert theo ID và phiên bản. Không đánh dấu đã xem ở lưới ảnh.
4. Dùng Provider override cho Clock, CameraPort, PickerPort, TokenStore, PushPort, WidgetBridge và API. Web không import dart:io trực tiếp. Adapter không hỗ trợ phải có kết quả rõ ràng để UI ẩn tính năng.

## Điều hướng và tương tác

| Tình trạng | Điều hướng GoRouter đề xuất |
|---|---|
| Đang khôi phục | Splash có timeout, không nháy ảnh cũ. Nếu mất mạng cho thử lại |
| Khách hoặc phiên bị thu hồi | Onboarding/Login. Chỉ lưu đích nội bộ đã kiểm tra, không giữ URL tùy ý |
| Chờ email hoặc thiếu username | Verify Email rồi Login hoặc Edit Profile bắt buộc sau login |
| Có phiên | Nhánh camera, lịch sử, bạn bè, thông báo và hồ sơ. Web back/forward khôi phục bộ lọc, không gửi lại form |
| Mở /moments/{id} từ bên ngoài | Xác thực → đọc lại bằng REST → chi tiết hoặc giải thích nội dung không còn khả dụng. Chỉ tiêu thụ đích chờ một lần |
| Rời Preview khi đang sửa | Xác nhận bỏ, giữ trong RAM nếu chỉ quay về từ chọn người nhận. Reload Web có thể mất nháp |

Dio gắn access token vào đúng origin API. Chỉ một luồng refresh cho các request 401 cùng phiên, phối hợp tab Web, không tự retry endpoint refresh. Retry đọc một lần sau làm mới, chỉ lặp thao tác ghi khi giữ được khóa và dữ liệu gốc. Lỗi mạng khác với 401. Chỉ báo tiến độ truyền file và trạng thái đã đăng được hiển thị riêng. Xem [hợp đồng backend](07_BACKEND_ARCHITECTURE.md).

## Camera, gallery và upload

- Ưu tiên camera khi đã cấp quyền. Lần đầu giải thích rồi xin khi bấm. Tắt audio khi chụp ảnh. Giải phóng camera khi app inactive hoặc đổi route, khởi tạo lại sau resume nếu còn quyền. Tránh hai camera controller chạy cùng lúc.
- Với picker Android, xử lý khôi phục kết quả khi hệ điều hành hủy Activity. Web dùng byte/Blob, giải phóng object URL. Ảnh HEIC không giải mã được cần hướng dẫn đổi JPEG, không chỉ đổi đuôi file.
- Preview đúng orientation, phân biệt ảnh selfie phản chiếu và file gửi thực. Vùng cắt lưu theo tọa độ chuẩn hóa trên ảnh đã xoay, giới hạn trong khung, backend kiểm tra lại. Không gửi EXIF vào sự kiện. [Pipeline server](07_BACKEND_ARCHITECTURE.md).
- Nháp đi qua chọn → xem lại → đang tải → sẵn sàng → đang đăng → hoàn tất. Khóa nút gửi lúc chờ, hiển thị lại sau lỗi có thể sửa. CancelToken dừng request, không chứng minh server đã hủy. Tra trạng thái nếu mất phản hồi sau commit.

## Widget native

[home_widget](https://pub.dev/packages/home_widget) là cầu nối dữ liệu và yêu cầu cập nhật, giao diện vẫn do native vẽ. [Android App Widget](https://developer.android.com/develop/ui/views/appwidgets/advanced) với RemoteViews là phương án đơn giản. [Jetpack Glance](https://developer.android.com/develop/ui/compose/glance) dùng Kotlin và mô hình Compose dành riêng cho widget, phù hợp nếu cần nhiều bố cục. Đề xuất thử RemoteViews trước, so sánh Glance khi đã đo chi phí tích hợp. iOS cần [WidgetKit](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date), SwiftUI, timeline và App Group giữa Runner và extension.

### Widget Update Sequence Diagram

```mermaid
sequenceDiagram
    participant B as Backend
    participant F as Flutter hoặc tác vụ nền
    participant C as Cache riêng
    participant W as Widget native
    B-->>F: Tín hiệu thay đổi nếu đến được
    F->>B: Hỏi ảnh mới nhất còn quyền
    alt Có ảnh và widget bật
        B-->>F: Thumbnail qua kênh đã xác thực
        F->>C: Ghi nguyên tử bản thu nhỏ và hạn
    else Bị thu hồi hoặc tắt
        F->>C: Xóa ảnh và trạng thái ghim
    end
    F->>W: Đề nghị cập nhật
    W->>C: Đọc khi hệ điều hành cho phép
    C-->>W: Ảnh còn hạn hoặc ô trống
    W->>F: Chạm mở liên kết nội bộ
    F->>B: Đọc lại chi tiết có kiểm tra quyền
```

- Chỉ đồng bộ thumbnail đã giảm kích thước khi bật. Android dùng file riêng của ứng dụng và SharedPreferences cho tham chiếu. iOS dùng file App Group, UserDefaults theo group. Không chép token vào vùng widget. Bản ghi gắn thế hệ phiên, widgetId, trạng thái ghim, phiên bản ảnh và hạn 15 phút đề xuất. Xem [chia sẻ dữ liệu](https://docs.page/abausg/home_widget/usage/sync-data).
- Khi render kiểm tra hạn và thế hệ. Cache hỏng, không có ảnh, offline quá hạn hoặc ghim không còn hợp lệ thì hiện ô trống. Không thay ảnh ghim bằng ảnh của người khác. Nhỏ chỉ ảnh, vừa có thời gian, lớn có lối mở camera. Bản 1.0 chỉ một kích thước cơ bản.
- Android có thể yêu cầu cập nhật từ app hoặc tác vụ nền có giới hạn. updatePeriodMillis không hỗ trợ khoảng dưới 30 phút. Không đánh thức liên tục. iOS yêu cầu reload timeline, hệ thống cân đối ngân sách. Hạn cache không bảo đảm launcher thay snapshot đúng lúc. [Trạng thái đóng app và push](13_PLATFORM_COMPATIBILITY.md).

### Thử nghiệm Android sớm sau M0 · 6–9 giờ, tính trong M9

1. Khi có điện thoại hoặc AVD, dùng hai thumbnail thử A/B không chứa dữ liệu cá nhân, một màn hình thử và widget 2×2. Không cần API thật hoặc Firebase.
2. Đặt widget, bật hiển thị, thay A bằng B, chạm mở đích giả. Ghi thời điểm yêu cầu và khi launcher vẽ. Thử xoay, đổi kích thước, khóa màn hình và khởi động lại.
3. Mô phỏng thu hồi, đổi tài khoản, cache hết hạn và file thiếu. Thử app foreground, vuốt khỏi recent, force-stop và mở lại. Ghi rõ phiên bản Android, launcher, độ trễ và tình huống không cập nhật.
4. Đạt nếu foreground thay ảnh đúng ở 5/5 lần, chạm về đúng đích, lần render sau thu hồi không còn A/B và widget không chứa secret. Nếu cầu nối chưa tương thích, kiểm chứng RemoteViews bằng platform channel tối thiểu trước khi quyết định. Khi chưa có thiết bị chỉ ghi “chưa kiểm chứng”.

[↑ Mục lục](INDEX.md)
