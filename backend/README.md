# Moment API · NestJS

Ứng dụng TypeScript chạy với Node.js 24. Sau khi kích hoạt Node cho Moment, chạy trong thư mục này.

```bash
npm ci
npm run start:dev
```

Mở `http://127.0.0.1:3000/api/health`. Endpoint chỉ trả thông tin của tiến trình NestJS. Không cần PostgreSQL, Docker hay n8n cho bước này.

`npm run build` và các lệnh start từ mã nguồn tự sinh Prisma Client. Sau `npm ci`, chạy `npm run prisma:generate` trước khi chạy riêng typecheck, lint hoặc Jest trên checkout mới.

Khi có hạ tầng Moment trên Ubuntu, dùng `npm run db:check` để kiểm tra PostgreSQL hoặc `npm run start:dev:db` để chạy API với cấu hình của `moment_app`. Không chép tệp môi trường của Compose vào backend. Xem [kết nối và phân quyền](../docs/phase-06/02_DATABASE_CONNECTION.md), [lệnh và xử lý lỗi](../docs/phase-06/04_PRISMA_DEVELOPER_COMMANDS.md) và [hướng dẫn NestJS](../docs/phase-04/03_BACKEND_SETUP.md).
