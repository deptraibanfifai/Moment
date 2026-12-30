# 04 · Đóng gói NestJS

[Dockerfile](../../backend/Dockerfile) mô tả cách tạo image. Compose đặt build context là backend. Docker chỉ lấy các tệp được [.dockerignore](../../backend/.dockerignore) cho phép, gồm manifest npm, lockfile, cấu hình build và TypeScript trong src. Không copy node_modules, .env, dist có sẵn, test hay tài liệu máy cá nhân.

## Multi-stage build

Mỗi lệnh FROM bắt đầu một giai đoạn. Image chạy chỉ nhận đúng kết quả cần thiết từ các giai đoạn trước.

1. **base** dùng `node:24.24.0-bookworm-slim`, tạo thư mục làm việc /app, copy package.json và package-lock.json trước. Sửa mã TypeScript vẫn có thể dùng lại lớp dependency.
2. **builder** chạy npm ci theo lockfile, thêm cấu hình và src, chạy npm run build rồi kiểm tra dist/main.js. Cache npm của BuildKit giảm tải lại gói.
3. **dependencies** chạy npm ci --omit=dev để lấy dependency phục vụ lúc chạy.
4. **runtime** bắt đầu từ image Node sạch, lấy node_modules production, dist và package.json. Dùng USER node, UID 1000 trên image đã thử. Không mang bộ biên dịch hay Jest sang runtime.

Dockerfile dùng `CMD ["node", "dist/main.js"]`. Dạng mảng chạy trực tiếp Node để nhận tín hiệu dừng. [main.ts](../../backend/src/main.ts) đã bật enableShutdownHooks. EXPOSE 3000 mô tả cổng nội bộ. Compose không publish cổng này ra Ubuntu.

Script tính SHA-256 theo tệp đầu vào và gắn nhãn `io.moment.build-inputs` để tránh build lại cùng nội dung. Đây là chỉ dấu phát hiện thay đổi cục bộ. Khi nâng base image, cập nhật tag cụ thể trong cả hai FROM dùng Node rồi chạy lại infra-up.sh.

## Kiểm tra nhanh

```bash
./scripts/infra-up.sh
curl -fsS http://localhost:8080/api/health
./scripts/infra-logs.sh backend
```

Health trả status ok, service moment-api, version 0.1.0 và timestamp UTC mới. Chưa có DATABASE_URL hoặc thông tin đăng nhập n8n trong container backend. Không có phụ thuộc khởi động vào hai service này.
