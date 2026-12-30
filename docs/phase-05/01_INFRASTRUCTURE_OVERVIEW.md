# 01 · Tổng quan hạ tầng

**Image** là gói có phiên bản, chứa hệ thống tệp và chỉ dẫn chạy chương trình. **Container** là một lần chạy của image, với tiến trình, mạng và phần ghi riêng. Cùng image Node có thể tạo nhiều container. Moment chạy một container cho mỗi service.

## Kiến trúc hạ tầng

```mermaid
flowchart LR
    U[Trình duyệt trên Ubuntu] -->|HTTP 8080| C[Caddy]
    C -->|Đọc tĩnh| F[Flutter Web build]
    C -->|GET /api/health| B[NestJS Docker 3000]
    U -->|HTTP 5678| N[n8n]
    N --> S[(SQLite riêng)]
    D[Công cụ DB trên Ubuntu] -->|TCP 5432| P[(PostgreSQL 17)]
    B -. DNS và TCP thử nghiệm .-> P
    B -. Kiểm tra readiness .-> N
    U -->|5173| W[Flutter dev]
    U -->|3000| H[NestJS dev]
```

Đường nét đứt là kiểm tra mạng. NestJS hiện trả lời Health API mà không cần truy vấn PostgreSQL hoặc gọi workflow. DB có role và quyền, chưa có bảng nghiệp vụ. n8n tự khởi tạo dữ liệu hệ thống trong SQLite riêng.

## Chọn cách chạy

| Mục tiêu | Điểm truy cập | Đặc điểm |
|---|---|---|
| Sửa Dart và TypeScript | 5173 và 3000 | Flutter và Nest chạy ngoài Docker theo [Phase 04](../phase-04/05_DEVELOPMENT_COMMANDS.md) |
| Thử gói đã build | 8080 | Một origin cho Web tĩnh và Health API. Build lại để thấy thay đổi |
| Thiết lập n8n | 5678 | Trình duyệt trên máy chủ. Tạo Owner riêng |
| Làm việc với PostgreSQL | 5432 | Công cụ DB trên Ubuntu, dùng role phù hợp |

Development chỉ phục vụ máy cá nhân. Cổng Docker chỉ bind IPv4 loopback, HTTP không có mã hóa đường truyền. Chưa có tên miền, tunnel, TLS hoặc cam kết chịu tải. Trước production cần quản lý bí mật chuyên dụng, TLS, phân quyền truy cập, kế hoạch backup và restore đã thử, giám sát, giới hạn tài nguyên theo tải và phương án nâng cấp. Không dùng dữ liệu người dùng thật để thử hạ tầng này.
