# 03 · NestJS Health API

Backend là ứng dụng NestJS standard mode, package moment-api phiên bản 0.1.0. CLI 12.1.0 chạy qua npx. Cờ --skip-git giữ duy nhất repository root. Chọn CJS theo chế độ Jest của CLI. Không dùng Nx, telemetry bổ sung hoặc CLI cài global. Template tạo Oxlint, sau đó thay bằng ESLint và typescript-eslint theo yêu cầu.

### Thành phần

| Tệp | Vai trò |
|---|---|
| [package.json](../../backend/package.json) | Tên, phiên bản, Node 24, scripts và khoảng phiên bản dependency trực tiếp |
| [package-lock.json](../../backend/package-lock.json) | Cây dependency đã giải và thông tin integrity. npm ci dựa vào đây để tái lập môi trường |
| [main.ts](../../backend/src/main.ts) | Nạp .env nếu có, tạo Nest application, cấu hình prefix, bật hook tắt an toàn, lắng nghe cổng và ghi log khởi động |
| [app.module.ts](../../backend/src/app.module.ts) | Module gốc, khai báo HealthModule là phần của ứng dụng |
| [configure-app.ts](../../backend/src/common/configure-app.ts) | Áp dụng global prefix api cho ứng dụng và test e2e |
| [app.config.ts](../../backend/src/config/app.config.ts) | Đọc tên, môi trường và kiểm tra PORT trước khi nghe |
| [health.module.ts](../../backend/src/modules/health/health.module.ts) | Nhóm controller và đăng ký AppConfig làm provider |
| [health.controller.ts](../../backend/src/modules/health/health.controller.ts) | Xử lý GET và tạo kết quả với timestamp UTC tại thời điểm gọi |
| tsconfig.json, tsconfig.build.json | Strict cho TypeScript. Khi build chỉ đưa mã chạy vào dist, không đóng gói spec |

Module là đơn vị tổ chức chức năng và phạm vi phụ thuộc. Controller nhận HTTP request khớp route. Dependency Injection nghĩa là Nest khởi tạo AppConfig rồi cấp nó qua constructor của HealthController. Test có thể thay provider mà không phải sửa controller.

### Đường đi của một request

Trình duyệt hoặc curl gửi GET /api/health → HTTP adapter Express của Nest → prefix api và controller health → phương thức check tạo object → Nest trả JSON HTTP 200. Header Cache-Control là no-store. /health thiếu prefix sẽ trả 404. Đây là route kiểm tra Phase 04, chưa mở API nghiệp vụ /api/v1.

```json
{
  "status": "ok",
  "service": "moment-api",
  "version": "0.1.0",
  "timestamp": "2026-12-30T07:56:03.368Z"
}
```

Đây là một response quan sát khi chạy. Timestamp thay đổi theo request. HTTP 200 chỉ cho biết tiến trình phản hồi, không khẳng định PostgreSQL, file storage hay n8n hoạt động.

### Kiểm thử

Unit test dùng Nest TestingModule và đồng hồ giả cho hai thời điểm. Test cấu hình kiểm tra cổng mặc định, cổng hợp lệ và các giá trị lỗi. E2E dùng Supertest với Nest app thật trong tiến trình test, kiểm status, header, JSON và route thiếu prefix. App test luôn đóng sau khi chạy. Việc gọi HTTP trên cổng thật được ghi riêng ở [báo cáo](07_VALIDATION_REPORT.md).
