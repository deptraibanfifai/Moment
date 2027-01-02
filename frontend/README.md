# Moment · Flutter Web

Bản Web Midnight Violet có 21 màn hình, tiếng Việt và tiếng Anh, hỗ trợ giao diện tối, sáng hoặc theo hệ thống. Để chạy bản dùng thử từ thư mục này, dùng Flutter 3.50.4.

```bash
flutter pub get --enforce-lockfile
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5173 --dart-define=DEMO_MODE=true --no-web-resources-cdn
```

Vào [localhost:5173](http://localhost:5173), bấm **Trải nghiệm Demo**. Camera chỉ xin quyền sau khi chọn bật. Ảnh được xử lý cục bộ. Dữ liệu demo trở về bộ mẫu khi tải lại. Không dùng tài khoản thật.

Bản mặc định qua Caddy tắt demo. Chưa kết nối API nghiệp vụ. Xem [hướng dẫn build](../docs/phase-07/12_DEVELOPER_GUIDE.md), [kiến trúc](../docs/phase-07/04_FRONTEND_ARCHITECTURE.md) và [ảnh giao diện](../docs/phase-07/screenshots/).
