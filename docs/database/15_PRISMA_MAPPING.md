# 15 · Mapping PostgreSQL sang Prisma ORM 7

**Proposed · kiểm tra nguồn công khai ngày 29/12/2026.** Không có dependency nào được cài, chưa chạy generate, validate, migration hoặc kết nối PostgreSQL. Dưới đây là đánh giá theo phiên bản và metadata, không phải kết quả build.

## Bộ phiên bản cùng nhánh

| Thành phần | Nguồn và ràng buộc | Kết luận |
|---|---|---|
| prisma và @prisma/client | [Bản phát hành 7.10.1](https://github.com/prisma/orm/releases/tag/7.10.1), [CLI](https://registry.npmjs.org/prisma/7.10.1), [Client](https://registry.npmjs.org/@prisma/client/7.10.1) đều có bản 7.10.1. engines Node của CLI và client là ^20.19 hoặc ^22.12 hoặc >=24.0, peer TypeScript ≥5.4 | Ghim chính xác cả hai ở 7.10.1. Không dùng CLI 8 hay latest để sinh client |
| Node.js và TypeScript | [System requirements v7](https://www.prisma.io/docs/orm/v7/reference/system-requirements) nêu Node ^24.0.0 thuộc dải hỗ trợ. [Hướng dẫn Prisma 7](https://www.prisma.io/docs/orm/more/upgrade-guides/upgrading-versions/upgrading-to-prisma-7) yêu cầu TS từ 5.4, khuyến nghị 5.9.x | Node 24.24.0 của Moment phù hợp. Đề xuất TypeScript 5.9.x, thử cấu hình ESM cùng NestJS và Swagger trước chốt |
| @prisma/adapter-pg | [Metadata 7.10.1](https://registry.npmjs.org/@prisma/adapter-pg/7.10.1) khai báo pg ^8.16.3. [Connector v7](https://www.prisma.io/docs/orm/v7/core-concepts/supported-databases/postgresql) mô tả PrismaPg cho PostgreSQL | Chọn adapter 7.10.1 và pg 8 tương thích range, không thay bằng package cho Prisma 8. Kiểm tra TLS, timeout, pool của driver pg và lockfile thực tế sau này |
| PostgreSQL | [Supported databases v7](https://www.prisma.io/docs/orm/v7/reference/supported-databases) liệt kê PostgreSQL 17 | Đề xuất PostgreSQL 17 với bản vá được hỗ trợ. Prisma chỉ cần quyền cần thiết. Tách credential migration và runtime |

Với Prisma 7 dự kiến generator prisma-client có output rõ, cấu hình kết nối CLI nằm ở Prisma Config, runtime khởi tạo adapter pg trong provider NestJS dùng chung. Không truyền URL hoặc thông tin kết nối vào tài liệu. Nên bắt đầu pool nhỏ, đo thời gian chờ cùng worker và tránh mở client theo request.

## Kiểu dữ liệu

| PostgreSQL | Prisma | Điều cần nhớ |
|---|---|---|
| UUID | String @db.Uuid | Server cấp v4 trước transaction để dùng cùng ID cho lệnh và sự kiện. Nếu khai báo uuid() do Prisma sinh, các writer khác vẫn phải cấp ID |
| TIMESTAMPTZ(3) | DateTime @db.Timestamptz(3) | Giữ instant với độ chính xác mili giây. Tránh nhầm với timestamp mặc định không múi giờ. Xuất ISO 8601 UTC |
| TEXT, VARCHAR(n) | String @db.Text, String @db.VarChar(n) | Không dùng số ký tự DB để đếm grapheme emoji |
| SMALLINT, INTEGER, BIGINT | Int @db.SmallInt, Int, BigInt | Chuyển BigInt sang chuỗi ở biên JSON. Không ép cursor thành Number |
| BOOLEAN, BYTEA | Boolean, Bytes @db.ByteA | Dùng byte cho digest và ciphertext, không chứa ảnh |
| JSONB | Json @db.JsonB | Chỉ payload outbox có cấu trúc thay đổi theo phiên bản. Validate allowlist trước ghi và trước giao |
| Enum PostgreSQL | Prisma enum có @@map cho tên loại và @map khi đổi tên giá trị | [13 miền giá trị](07_CONSTRAINTS.md). Khi nâng cấp cần kế hoạch đọc được giá trị mới trước khi ghi |
| NULL | Dấu ? ở kiểu trường | Phân biệt không cung cấp, gán NULL và JSON null. FK tùy chọn phải đồng bộ nullability field và relation |

## Khả năng biểu diễn theo Prisma 7.10.1

| Thiết kế | Cách mô tả | Mức hỗ trợ và phương án |
|---|---|---|
| Tên | Model UserProfile dùng @@map("user_profiles"), trường userId dùng @map("user_id") | Trực tiếp. map trên thuộc tính khóa hoặc index dùng để giữ đúng tên vật lý. name trên khóa ghép dùng cho API client |
| PK đơn và ghép | @id, @@id([momentId, userId]) | Trực tiếp. Áp dụng cả mã chống lặp ba cột. Tất cả thành phần PK bắt buộc |
| UNIQUE, composite unique | @unique hoặc @@unique([userId, installationId]) | Trực tiếp với khóa đầy đủ. UNIQUE cột nullable dùng mặc định PostgreSQL, nhiều NULL. Không dùng NULL như định danh truy vấn |
| FK và quan hệ | @relation với fields, references cùng thứ tự và kiểu. Với hai cạnh tới User cần đặt tên hai phía riêng | Dùng relationMode foreignKeys. View/Reaction trỏ hai trường tới cùng PK recipient. Không khai báo thêm FK user hoặc moment giả. Bảng nối explicit vì có dữ liệu giai đoạn |
| ON DELETE, ON UPDATE | onDelete: Cascade hoặc Restrict, onUpdate: Restrict | Trực tiếp. Khai báo tường minh vì mặc định Prisma có thể khác, chỉ cascade khi dọn hàng cha thật |
| B-tree bình thường | @@index, sort: Desc, map | Trực tiếp. Không khai báo thêm index trùng PK hoặc UNIQUE |
| Partial index và partial unique trên cột thật | Đối số where ở @unique, @@unique hoặc @@index. Biểu thức raw trong **predicate** nếu cần | **Preview partialIndexes** có từ 7.4.0, khả dụng trong nhánh 7.10.1 khi bật cờ. Đề xuất không bật ban đầu, dùng migration SQL được review cho 17 trường hợp chỉ cần predicate nếu muốn tránh Preview |
| Unique functional + partial pu_requests_pair | Khóa theo LEAST và GREATEST của sender_id, receiver_id, lọc pending | **SQL tùy chỉnh bắt buộc** theo thiết kế hiện tại, kể cả khi bật partialIndexes. raw của where không biến index key thành biểu thức |
| 49 CHECK | Điều kiện một hàng trong [07](07_CONSTRAINTS.md) | **SQL tùy chỉnh**. Prisma sử dụng được DB đã có CHECK nhưng không mô tả trực tiếp trong schema v7. Kiểm tra lại sau introspection và migration diff |
| Không phân biệt hoa thường | Lưu dạng chuẩn vào email_norm, username và dùng unique. Backend chuẩn hóa, CHECK ngăn sai dạng | Unique trực tiếp, CHECK bằng SQL. mode insensitive chỉ giúp lọc. UNIQUE trên lower(cột) là functional index cần SQL nếu muốn giữ cách viết gốc |
| Extension và collation | Không cần extension cho mô hình hiện tại. Nếu sau này dùng citext cần kích hoạt extension và kiểm semantics theo locale | Chọn collation ổn định cho định danh ASCII, biểu thức COLLATE trong CHECK do SQL quản lý. Không yêu cầu pgcrypto vì ID sinh ở backend |
| Khóa và worker | Interactive transaction và isolationLevel. SELECT FOR UPDATE, SKIP LOCKED cần truy vấn tham số hóa khi thực hiện | Đây là logic runtime, không phải migration. Không dùng nối chuỗi input người dùng |

**Danh sách index tùy chỉnh theo phương án không bật Preview** — `ix_users_pending`, `pu_sessions_open`, `ix_sessions_due`, `pu_refresh_live`, `pu_codes_open`, `pu_requests_pair`, `pu_friendships_active`, `ix_friendships_reverse`, `ix_media_cleanup`, `ix_moments_recent`, `ix_moments_deleted`, `ix_notices_feed`, `ix_notices_unread`, `ix_notices_moment`, `ix_outbox_due`, `ix_outbox_lease`, `ix_outbox_done`, `ix_idem_expiry`. Với Preview vẫn giữ pu_requests_pair ngoài schema. Không tạo cùng object ở hai nơi. Không dùng unique predicate làm FK hoặc giả định Prisma luôn hỗ trợ findUnique theo tập con.

## Kiểm tra khi được phép triển khai

Đối chiếu catalog DB thực với manifest PK, FK, tên index, predicate, CHECK, thứ tự cột và enum. Kiểm tra migrate từ rỗng và nâng cấp từ bản trước, introspection không làm mất mục ngoài schema. Thử rollback, TLS và truy vấn thời gian trước khi cho dùng dữ liệu thật. Chưa tạo bất kỳ file triển khai nào.

Tham khảo [Prisma v7 indexes](https://www.prisma.io/docs/orm/v7/prisma-schema/data-model/indexes), [Preview features](https://www.prisma.io/docs/orm/v7/reference/preview-features/client-preview-features), [Database features](https://www.prisma.io/docs/orm/v7/reference/database-features), [Schema reference](https://www.prisma.io/docs/orm/v7/reference/prisma-schema-reference), [database mapping](https://www.prisma.io/docs/orm/prisma-schema/data-model/database-mapping), [referential actions](https://www.prisma.io/docs/orm/prisma-schema/data-model/relations/referential-actions) và [unsupported features](https://www.prisma.io/docs/orm/prisma-migrate/workflows/unsupported-database-features).

[↑ Mục lục database](00_DATABASE_INDEX.md)
