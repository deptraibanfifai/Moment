# 12 · Hướng dẫn phát triển

Dùng Flutter 3.50.4 với Dart 3.14.4 và Chrome. Không cần bộ công cụ Android để chạy Web. Từ thư mục dự án chạy các lệnh sau khi cổng 5173 còn trống.

```bash
cd frontend
flutter pub get --enforce-lockfile
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5173 --dart-define=DEMO_MODE=true --no-web-resources-cdn
```

Mở [Moment demo](http://localhost:5173), chọn **Trải nghiệm Demo**. Chụp ảnh mẫu hoặc bấm biểu tượng thư viện, xoay, tiếp tục, chọn ít nhất một bạn và gửi. Xem History. Dùng dữ liệu thử. Nhấn `q` trong terminal Flutter để dừng phiên vừa mở.

## Kiểm tra và build

```bash
# Từ thư mục frontend
flutter gen-l10n
dart format lib test
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter build web --release --no-pub --no-web-resources-cdn --dart-define=DEMO_MODE=true --output=build/demo-web
```

Chỉ dùng thư mục build/demo-web cho bản demo tách biệt. Nếu phục vụ độc lập, cấu hình fallback về index.html cho đường dẫn SPA. Không xuất demo vào build/web vì Caddy gắn trực tiếp thư mục này.

```bash
# Từ thư mục gốc
python3 scripts/tests/test_infra.py
./scripts/verify-frontend.sh
```

Lệnh thứ hai khóa thao tác hạ tầng, kiểm tra lockfile, định dạng, phân tích, chạy test và gọi [infra-web.py](../../scripts/infra-web.py) để build release mặc định. Script tính fingerprint từ SDK, cờ build, nguồn Dart, ARB, cấu hình, lockfile và tài nguyên. Mã dịch sinh lại từ ARB được bỏ qua. Sau khi build thành công, rsync cập nhật nội dung thư mục hiện hữu. Với stack đang chạy, mở [Caddy](http://localhost:8080) để kiểm tra bản tắt demo.

## Mở rộng

1. Thêm widget trong `lib/features/<nhóm>`. Tạo khóa ở cả hai ARB và sinh bản dịch. Đăng ký route trong app/app.dart, thêm vào danh sách bảo vệ nếu cần, kiểm tra xung đột với Caddy. Cập nhật shell và kiểm thử mở link trực tiếp, quay lại, tải lại.
2. Với thành phần dùng chung, trích vào shared/widgets.dart hoặc shared/photo.dart. Dùng theme từ context.c, context.type và context.motion(), hỗ trợ focus, semantics, tooltip và trạng thái disabled. Thử 320 px, bàn phím, chữ lớn và cả hai ngôn ngữ.
3. Chạy bộ test ở trên và đối chiếu [ma trận trình duyệt](11_TESTING_REPORT.md). Dùng DevTools đổi viewport và chế độ sáng tối hệ điều hành khi thử System.

## Khi có hợp đồng API

Trước tiên tách interface bất đồng bộ cho các truy vấn và lệnh hiện dùng trong DemoRepository. Đưa trạng thái loading, error và retry vào controller của từng tính năng, ánh xạ DTO sang model, thay provider trong ProviderScope bằng adapter API. Giữ fixture cho test và bản demo. Tách phiên do máy chủ xác minh khỏi cờ demo. Server cần kiểm tra quyền đọc ảnh, quan hệ bạn bè, người nhận và tính hợp lệ của file mỗi lần. Không đưa mật khẩu, OTP hoặc khóa dịch vụ vào SharedPreferences. Chỉ tải ảnh lên sau thao tác gửi rõ ràng. Đây là hướng tích hợp sau Phase 07.

## Tái lập luồng gửi ảnh bằng Chrome

Sau khi demo đã phục vụ ở cổng 5173, chạy [bài test Web](../../scripts/tests/frontend_web.cjs) từ thư mục gốc bằng Chrome và Node 24. Bài test dùng profile trình duyệt tạm và ảnh trong frontend/assets. Có thể dùng playwright-core đã cài hoặc tách dependency QA vào thư mục tạm như sau.

```bash
source ~/.config/moment/node.bash
qa_dir="$(mktemp -d)"
npm install --prefix "$qa_dir" --no-audit --no-fund playwright-core@1.66.1
NODE_PATH="$qa_dir/node_modules" node scripts/tests/frontend_web.cjs
```

Bài test bật semantics để tìm nút theo tên, chọn WebP qua trình chọn tệp, xoay, gửi cho tám bạn và xác nhận bộ lọc đã gửi. Chờ Flutter tải xong ở lần mở đầu. Chạy lần lượt trên máy ít RAM.
