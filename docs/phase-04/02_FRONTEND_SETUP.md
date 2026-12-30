# 02 · Flutter Bootstrap

Ứng dụng được tạo bằng Flutter Stable với template app rỗng sau khi kiểm tra `flutter create --help`. Lệnh dưới là lịch sử khởi tạo. Khi mở lại dự án chỉ cần các [lệnh phát triển](05_DEVELOPMENT_COMMANDS.md).

```bash
flutter create --empty --org com.nguyenminhhieu --project-name moment_app \
  --platforms android,ios,web --description "Moment" --no-pub frontend
```

### Từ điểm vào tới màn hình

1. [main.dart](../../frontend/lib/main.dart) chạy đầu tiên. Hàm main chuyển widget gốc MomentApp cho runApp.
2. [app.dart](../../frontend/lib/app/app.dart) dùng MaterialApp quản lý tiêu đề, màu sáng/tối Material 3 và màn hình đầu. themeMode.system chọn theo hệ thống.
3. [bootstrap_screen.dart](../../frontend/lib/features/bootstrap/bootstrap_screen.dart) hiển thị biểu tượng camera, tên Moment và dòng xác nhận. SafeArea tránh vùng che, giới hạn rộng nội dung 400 px logic, cho phép cuộn khi thấp. Không xin quyền camera hoặc tải dữ liệu.
4. [pubspec.yaml](../../frontend/pubspec.yaml) mô tả package, SDK, phiên bản và dependency. pubspec.lock ghi kết quả giải phiên bản cụ thể. Dùng material_ui do template Flutter này cung cấp, không thêm Riverpod, GoRouter hay Dio trước Phase 07.

### Tên và định danh

| Bề mặt | Giá trị | Nơi kiểm tra |
|---|---|---|
| Dart | moment_app, 0.1.0+1 | pubspec.yaml và import package |
| Android | com.nguyenminhhieu.moment | namespace và applicationId trong app/build.gradle.kts, đường dẫn cùng dòng package của MainActivity.kt |
| Android label | Moment | AndroidManifest.xml |
| iOS Runner | com.nguyenminhhieu.moment | PRODUCT_BUNDLE_IDENTIFIER trong ba cấu hình của Runner. Target test thêm .RunnerTests |
| iOS hiển thị | Moment | CFBundleDisplayName và CFBundleName trong Info.plist |
| Web | Moment | index.html, manifest.json và tiêu đề từ MaterialApp |

Tên mặc định theo package Dart trên Android và dạng camelCase trên iOS đã được đồng bộ lại. Identifier không thay đổi tên package Dart. Các icon launcher của template chỉ là tài sản tạm cho giai đoạn khởi động.

### Chạy và build

`flutter run` biên dịch, khởi chạy trên thiết bị hoặc Chrome và kết nối công cụ debug. Có thể hot reload khi sửa giao diện. `flutter build` tạo output trên đĩa, không tự mở ứng dụng. Web cần được phục vụ qua HTTP khi xem bản build, không mở file index.html trực tiếp. APK debug dùng để kiểm tra, không phải bản ký phát hành.

[Widget test](../../frontend/test/widget_test.dart) dùng năm kích thước với cả hai chế độ màu. Test kiểm tra tên, icon, thông báo, theme, vị trí giữa và ngoại lệ layout. Đây là kiểm tra widget Flutter, không có Home Screen Widget native trong Phase 04.
