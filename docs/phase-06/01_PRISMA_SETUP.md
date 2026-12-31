# 01 · Thiết lập Prisma

## Từ TypeScript đến PostgreSQL

ORM là công cụ ánh xạ đối tượng trong chương trình với dữ liệu quan hệ. Khi có model, Prisma có thể sinh kiểu TypeScript và các phương thức truy vấn tương ứng. PostgreSQL vẫn kiểm tra quyền, ràng buộc và tính nhất quán của dữ liệu.

Trong Moment, [schema.prisma](../../backend/prisma/schema.prisma) có hai khối.

- `datasource db` chọn trình kết nối PostgreSQL. Tên `db` chỉ là tên khối. Database thực tế do cấu hình kết nối quyết định.
- `generator client` dùng `prisma-client` và ghi TypeScript vào `backend/src/generated/prisma`. Đường dẫn output tính từ thư mục chứa schema. Đã chọn `moduleFormat = "cjs"` và import nội bộ không có đuôi để NestJS và ts-jest cùng phân giải được mã sinh.

`prisma format` định dạng schema. `prisma validate` kiểm tra cú pháp và quy tắc schema. `prisma generate` đọc schema để tạo **Prisma Client**. Ba thao tác này chạy được khi chưa cấp URL database. Git, ESLint, Prettier và đầu vào build Docker đều bỏ qua thư mục Client sinh tự động. Khi thay schema, sinh lại mã thay vì sửa trực tiếp.

**Prisma Migrate** quản lý lịch sử thay đổi cấu trúc database bằng các migration. Một thay đổi schema có thể dẫn đến SQL tạo bảng, cột hay ràng buộc. Việc ghi mã Client ra đĩa không tự áp SQL. Phase 06.1 không có model, migration hay dữ liệu mẫu. Client vẫn có thể chạy truy vấn SQL cố định bằng `$queryRaw` trong [bài kiểm tra kết nối](../../backend/src/infrastructure/database/check.ts).

## Vì sao dùng 7.10.1

Đối chiếu npm registry ngày 31/12/2026 cho thấy nhãn mặc định của CLI là 8.0.1, của Client và adapter là 7.10.1. [Đề xuất Phase 03](../database/15_PRISMA_MAPPING.md) chọn cùng nhánh 7. Ghim chính xác bộ ba để quá trình sinh mã và runtime sử dụng cùng phiên bản ổn định.

| Gói | Vai trò | Cài đặt |
|---|---|---|
| [prisma](https://registry.npmjs.org/prisma/7.10.1) 7.10.1 | CLI cho format, validate, generate | devDependency |
| [@prisma/client](https://registry.npmjs.org/@prisma/client/7.10.1) 7.10.1 | Thư viện runtime mà mã sinh sử dụng | dependency |
| [@prisma/adapter-pg](https://registry.npmjs.org/@prisma/adapter-pg/7.10.1) 7.10.1 | Cầu nối với driver PostgreSQL | dependency |
| [pg](https://registry.npmjs.org/pg/8.23.1) và [@types/pg](https://registry.npmjs.org/@types/pg/8.23.1) 8.23.1 | Driver TCP và khai báo kiểu | Adapter đã phụ thuộc trực tiếp vào hai gói này. Lockfile chốt phiên bản, ứng dụng chưa import trực tiếp |

[Điều kiện của Prisma 7](https://www.prisma.io/docs/orm/v7/reference/system-requirements) bao gồm Node 24 và TypeScript từ 5.4. [PostgreSQL 17](https://www.prisma.io/docs/orm/v7/reference/supported-databases) được hỗ trợ. Backend dùng Node 24.24.0, TypeScript 6.0.3 và NestJS 12.8.0 với NodeNext, package mặc định CommonJS. [Generator mới](https://www.prisma.io/docs/orm/v7/prisma-schema/overview/generators) hỗ trợ CommonJS. Đã kiểm tra bằng build, Jest, truy vấn thật và chạy image Linux.

## Cách build

`npm run build` kích hoạt npm lifecycle `prebuild` để sinh Client trước `nest build`. Nest biên dịch cả Client vào `dist/generated/prisma`. [Dockerfile](../../backend/Dockerfile) cài libssl3 trong builder, sao chép schema và cấu hình CLI, build rồi kiểm tra file đầu ra. Stage production cài theo lockfile với `--omit=dev --omit=optional` để bỏ CLI và TypeScript ở nhánh peer tùy chọn. Runtime chỉ nhận dist, dependency production và package.json. Cờ bỏ dependency tùy chọn cũng bỏ pg-cloudflare, không dùng ở môi trường Node này.

Dấu SHA-256 cho backend tính cả schema và prisma.config.ts. Thay hai file này sẽ kích hoạt build mới qua [infra-up.sh](../../scripts/infra-up.sh). Đổi mã sinh, cấu hình bí mật hoặc nội dung node_modules không thay dấu build.
