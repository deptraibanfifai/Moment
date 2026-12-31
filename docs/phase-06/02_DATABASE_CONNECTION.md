# 02 · Kết nối PostgreSQL từ NestJS

[DatabaseModule](../../backend/src/infrastructure/database/database.module.ts) đăng ký và export [PrismaService](../../backend/src/infrastructure/database/prisma.service.ts). AppModule import DatabaseModule. Module nghiệp vụ sau này có thể import cùng module, rồi inject PrismaService vào repository.

```mermaid
flowchart LR
    H[GET /api/health] --> S[Trạng thái tiến trình NestJS]
    C[db:check] --> N[Nest application context]
    N --> P[PrismaService]
    P --> G[Prisma Client]
    G --> A[PrismaPg]
    A --> D[Pool pg]
    D --> B[(PostgreSQL · moment)]
```

**Driver adapter** chuyển lời gọi của Prisma sang driver JavaScript. Moment dùng [PrismaPg và pg](https://www.prisma.io/docs/orm/v7/core-concepts/supported-databases/database-drivers). **Connection pool** là tập kết nối để nhiều truy vấn mượn và trả lại. Thiết lập ban đầu cho mỗi tiến trình là tối đa 5 kết nối, chờ lấy hoặc mở kết nối tối đa 5 giây, giải phóng kết nối nhàn rỗi sau 10 giây. Timeout này không đặt thời gian tối đa cho mọi câu SQL. Xem [pool của Prisma 7](https://www.prisma.io/docs/orm/v7/prisma-client/setup-and-configuration/databases-connections/connection-pool).

Lần truy cập `prismaService.client` đầu tiên khởi tạo Client. Các lần tiếp theo trong cùng Nest context dùng lại nó. Khi đóng ứng dụng, hook `onModuleDestroy` gọi `$disconnect()`. Health controller không truy cập Client. Nếu PostgreSQL tạm dừng, Health API có thể vẫn trả 200. Dùng db:check để kiểm tra DB riêng.

## Phân biệt các môi trường

| Nơi chạy | Đích và quyền | Nguồn cấu hình |
|---|---|---|
| NestJS trên Ubuntu với `start:dev:db` hoặc `db:check` | `127.0.0.1`, cổng POSTGRES_HOST_PORT, mặc định 5432. DB moment, role moment_app | [Launcher](../../scripts/with-runtime-db.sh) lọc cấu hình từ hạ tầng hoặc nhận mật khẩu runtime được cấp riêng |
| NestJS bên trong Compose | `postgres:5432` trên mạng data. DB moment, role moment_app | [Compose](../../infra/docker/compose.dev.yaml) chỉ gắn app_password tại `/run/secrets/app_password` |
| Prisma CLI trên Ubuntu, format/validate/generate | Không cần đăng nhập PostgreSQL | [prisma.config.ts](../../backend/prisma.config.ts) và schema đã đủ |
| Migration tương lai từ Ubuntu | Cổng host, role moment_migrator, DB moment. Shadow dùng DB moment_shadow độc lập | Chỉ cấp MIGRATION_DATABASE_URL và SHADOW_DATABASE_URL cho tiến trình CLI khi được duyệt |

Trong container, localhost trỏ đến chính container. Vì vậy NestJS phải gọi tên service `postgres`. Trên Ubuntu, Docker chuyển tiếp cổng loopback đến PostgreSQL. Backend trong Compose không cần publish thêm cổng 3000.

## Mật khẩu đi theo đường nào

1. Trên Ubuntu, nếu chưa cấp riêng mật khẩu ứng dụng, launcher dùng kiểm tra quyền tệp, nhãn Compose và dấu volume có sẵn. Chế độ runtime chỉ xác minh dấu, không đăng nhập bằng admin hoặc migrator.
2. Launcher chỉ đưa mật khẩu ứng dụng và thông số kết nối runtime vào tiến trình con, giải phóng khóa trước khi khởi chạy NestJS. Không cần chép tệp Compose, tạo thêm tệp mật khẩu hay in URL. Không bật shell tracing hoặc ghi toàn bộ môi trường vào log.
3. [Cấu hình runtime](../../backend/src/infrastructure/database/database.config.ts) đọc `MOMENT_DB_PASSWORD` hoặc `MOMENT_DB_PASSWORD_FILE`. Chỉ chọn một nguồn. Các biến host, port, tên DB và role được mô tả trong [file mẫu](../../backend/.env.example). Runtime từ chối role khác moment_app, DB khác moment và host ngoài danh sách phát triển cục bộ.
4. NestJS khi chạy main.ts vẫn nạp `backend/.env` nếu có. Biến đã đặt trong shell được ưu tiên. Lệnh db:check dùng launcher và môi trường của tiến trình, không đọc tệp .env của backend. Cấu hình CLI dùng trực tiếp process.env. Giữ thông tin quản trị và migration ngoài môi trường NestJS.

Không cấp quyền Docker cho container API. Trên host, người có quyền Docker hoặc đọc tệp môi trường có đặc quyền cao. Cơ chế này phục vụ development. Khi triển khai ở nơi khác cần thiết kế TLS, quản lý bí mật và giới hạn pool theo số tiến trình.
