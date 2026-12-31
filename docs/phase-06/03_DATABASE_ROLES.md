# 03 · Quyền PostgreSQL và database shadow

Role là danh tính mà PostgreSQL dùng để quyết định quyền sau khi đăng nhập. Một database có thể cho nhiều role kết nối với các quyền khác nhau. Moment đã tạo ba role ở Phase 05 bằng [SQL khởi tạo](../../infra/postgres/init/10-roles.sql). Phase 06.1 giữ nguyên các quyền này.

| Role | Nhiệm vụ | Quyền đã xác minh |
|---|---|---|
| `moment_admin` | Khởi tạo và quản trị cụm | Superuser. Không cấp thông tin đăng nhập cho API |
| `moment_app` | Truy vấn trong NestJS | CONNECT vào moment, USAGE trên public. Không có CREATE trên public, CREATE/TEMP trên database, CREATEDB, CREATEROLE, SUPERUSER, REPLICATION hoặc BYPASSRLS |
| `moment_migrator` | Triển khai thay đổi schema khi được duyệt | Có các quyền kết nối và sử dụng schema như app, thêm CREATE trên public. Không có CREATE/TEMP trên database hay các thuộc tính quản trị ở trên |

**Ví dụ** — USAGE cho phép tìm đối tượng trong schema. Quyền này chưa cho phép đọc mọi bảng. Khi migrator tạo bảng trong tương lai, cần cấp đúng quyền SELECT, INSERT, UPDATE hoặc DELETE theo chức năng đã duyệt. Cấp USAGE trên sequence nếu cần. Không cấp cả schema cho runtime và không cho runtime sửa lịch sử migration. Hiện `pg_default_acl` trống.

Tách role giới hạn thiệt hại nếu ứng dụng gặp lỗi. Với quyền của moment_app, ứng dụng không thể tự tạo bảng tùy ý trong public. Quyền CREATE trên schema cũng khác thuộc tính CREATEDB, vốn cho phép tạo database mới.

## Vì sao cần shadow database

Khi phát triển migration, Prisma Migrate có thể phát lại lịch sử trên một database phụ để so sánh cấu trúc dự kiến và phát hiện sai lệch. Prisma có thể reset database phụ này. Nếu đặt nhầm đích, có thể mất dữ liệu.

- Đích chính dự kiến là `moment`. DB shadow dự kiến là `moment_shadow`. Cả hai được kiểm tra tên trong cấu hình CLI. Role dùng cho CLI là `moment_migrator`. Chỉ các tham số schema và sslmode được cho phép trong phần query của URL.
- Chưa tạo shadow database, chưa cấp CREATEDB cho app hoặc migrator. Trước migration đầu tiên cần quản trị viên chuẩn bị DB shadow độc lập và quyền reset trong phạm vi đó. Xác minh lại đích và sao lưu trước khi dùng.
- Hai biến URL được cấp riêng cho CLI. Không dùng chung URL runtime, không trỏ DB shadow vào dữ liệu đang sử dụng. Việc kiểm tra tên trong file cấu hình không thay thế kiểm tra máy chủ và bản sao lưu thực tế.

Tham khảo [cấu hình Prisma 7](https://www.prisma.io/docs/orm/v7/reference/prisma-config-reference), [cơ chế shadow database](https://www.prisma.io/docs/orm/v7/prisma-migrate/understanding-prisma-migrate/shadow-database) và [review quyền từ Phase 05](../phase-05/12_INFRASTRUCTURE_REVIEW.md).

## Cách kiểm chứng

`npm run db:check` mở transaction, bật READ ONLY trước truy vấn và đối chiếu cả tài khoản đăng nhập lẫn role thực thi. Truy vấn kiểm tra SELECT 1, tên DB, trạng thái chỉ đọc và quyền qua catalog. Script đóng Nest context kể cả khi kiểm tra thất bại. Quyền migration được đối chiếu riêng bằng psql qua TCP bên trong container PostgreSQL.

Không cần thử tạo bảng để chứng minh quyền bị giới hạn. Có thể dùng các hàm PostgreSQL `has_database_privilege`, `has_schema_privilege` và đọc pg_roles. Kết quả chi tiết ở [báo cáo](05_PHASE_06_1_REPORT.md).
