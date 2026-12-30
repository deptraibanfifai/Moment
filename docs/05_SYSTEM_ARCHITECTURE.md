# 05 · Kiến trúc hệ thống

**Xác nhận** — Flutter feature-first, NestJS Modular Monolith, PostgreSQL qua Prisma, lưu file private, Socket.IO, n8n tự lưu trữ, Docker Compose và Caddy trên Ubuntu. **Đề xuất** — Một API và worker chạy chung tiến trình ban đầu, một nguồn quyết định quyền, một cụm PostgreSQL. Chưa cần Redis, Kafka, Kubernetes hoặc microservices.

## System Context Diagram

```mermaid
flowchart LR
    U[Người dùng Web và Mobile] --> M[Moment]
    W[Widget Android và iOS] <-->|Cache và liên kết qua ứng dụng| M
    M -->|Sự kiện tối thiểu| N[n8n tự lưu trữ]
    N -->|Lệnh nội bộ| M
    M --> E[Nhà cung cấp email]
    M --> P[Cổng push FCM]
    P --> A[APNs và thiết bị hỗ trợ]
    P --> B[Trình duyệt hỗ trợ]
```

Ca đặc biệt là email OTP. n8n điều phối thời điểm, NestJS tạo mã và chuyển trực tiếp cho dịch vụ email để n8n không nhận mã. Với push, n8n gọi adapter gửi của NestJS bằng tham chiếu, adapter mới kết nối FCM. FCM kết nối APNs cho ứng dụng iOS. Trên Web, khả năng đăng ký cần kiểm tra riêng theo trình duyệt.

## System Architecture Diagram

```mermaid
flowchart TB
    F[Flutter và adapter nền tảng] -->|REST và Socket.IO| G[Caddy]
    G --> A[Controllers và Gateway]
    subgraph App["NestJS Modular Monolith"]
        A --> U[Use cases và policy]
        U --> R[Repositories Prisma]
        U --> I[Sharp và StoragePort]
        J[Worker outbox] --> R
        J --> A
        T[Internal controller] --> U
        U --> X[Adapter email và push]
    end
    R --> D[(PostgreSQL)]
    I --> L[(File private)]
    J -->|Webhook| N[n8n]
    N -->|HTTP có xác thực| T
    X --> V[Email và FCM]
```

### Vì sao chọn cách này

- Một transaction có thể kiểm tra tình bạn, ghi lượt nhận và outbox. Một sinh viên chỉ phải theo dõi một vòng đời phát hành backend. Đổi lại, Sharp có thể tranh CPU/RAM với request nên giới hạn đồng thời và đo trước khi tách worker.
- REST giữ trạng thái chuẩn. Socket.IO báo nhanh, push đánh thức khi nền tảng cho phép. Worker ghi kết quả theo đích độc lập để lỗi automation không làm chậm hiển thị trong app.
- Local storage tiết kiệm chi phí và dễ demo. Phải sao lưu đồng bộ DB và file, không thể nhân bản API sang máy khác tùy ý. Chỉ cân nhắc adapter S3 khi cần chia sẻ kho giữa máy hoặc chạm ngưỡng dung lượng.

## Deployment Architecture Diagram · Đề xuất môi trường dev tích hợp

```mermaid
flowchart LR
    B[Trình duyệt trên Ubuntu] -->|localhost 8080| C
    H[Điện thoại thử nghiệm] -->|HTTPS tin cậy 8080| C
    subgraph Host["Ubuntu"]
        G[Nginx hiện có cổng 80]
        subgraph Net["Compose riêng của Moment"]
            C[Caddy 8080] -->|Giao diện đã build| S[File Web tĩnh]
            C -->|API và Socket.IO| A[NestJS 3000]
            A --> D[(PostgreSQL 5432)]
            A --> L[(Volume media private)]
            A <-->|Mạng nội bộ| N[n8n 5678]
            N --> Q[(Dữ liệu cấu hình n8n riêng)]
        end
    end
```

Không có kết nối từ Caddy tới Nginx, DB, file private hay endpoint nội bộ. Mô hình trên dùng bản Web đã build. Khi lập trình nhanh có thể chạy Flutter và Nest trên host, dịch vụ còn lại trong Compose. Phân biệt địa chỉ host, DNS nội bộ container và địa chỉ LAN mà điện thoại truy cập được. Không dùng localhost máy tính trong cấu hình điện thoại.

| Cổng | Vai trò dự kiến | Ranh giới |
|---|---|---|
| 5173 | Flutter dev server trên host | Loopback, chỉ lúc phát triển. Nếu truy cập API khác origin phải cấu hình origin và credentials chính xác |
| 3000 | NestJS | Nội bộ hoặc loopback debug. Không công bố tuyến internal qua Caddy |
| 5432 | PostgreSQL | Ưu tiên chỉ trong mạng Compose, nếu cần dev trên host chỉ bind loopback |
| 5678 | n8n editor và webhook | Chỉ nội bộ, editor loopback khi cần cấu hình. Không định tuyến từ frontend |
| 8080 | Caddy | Ưu tiên cùng origin cho Web, /api/v1 và /socket.io. Chỉ mở LAN có chủ đích, chứng chỉ tin cậy trên máy thử |
| 80 | Nginx có sẵn | Để nguyên. Không publish 80/443 cho Moment, tránh redirect hoặc ACME mặc định đòi cổng 80 |

Thiết kế listener 8080 chỉ dùng HTTP khi thử loopback không có dữ liệu thật hoặc TLS với chứng chỉ local đã tin cậy khi thử camera trên LAN. Không tắt kiểm tra chứng chỉ. Khi dùng cookie Secure và kiểm thử tích hợp, chọn HTTPS. Cấu hình rewrite về index cho route SPA sau khi tách API và socket. Đối chiếu [Caddy Automatic HTTPS](https://caddyserver.com/docs/automatic-https) và [reverse proxy](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy).

## Phân lớp và lỗi

| Lớp | Trách nhiệm | Không vượt ranh giới |
|---|---|---|
| Presentation | Flutter nhận hành động, Riverpod phát trạng thái. Controller kiểm tra DTO, gateway xác thực kết nối | Không dùng trạng thái client làm chứng cứ quyền |
| Business | Use case, kiểm tra quyền, quyết định chuyển trạng thái và biên transaction | Không phụ thuộc trực tiếp HTTP, đường dẫn đĩa hoặc node n8n |
| Data access | Repository được inject qua provider, Prisma quản lý transaction. StoragePort xử lý byte | Không giao ORM hoặc khóa lưu trữ cho UI |
| Phân phối | Worker lease có hạn, retry hữu hạn, n8n điều phối | Không yêu cầu người gửi đợi email hoặc push |
| Quan sát | Exception filter phân loại lỗi, log có requestId, eventId, độ trễ, chỉ số queue | Không ghi token, dữ liệu cá nhân hoặc body |

PostgreSQL lỗi thì dừng thao tác cần xác minh quyền và từ chối đọc ảnh. Kho file lỗi thì chưa công bố bài. n8n lỗi chỉ làm chậm side effect. Mất cache cục bộ có thể tải lại khi đủ quyền. [Rủi ro và ngưỡng can thiệp](14_TECHNICAL_RISKS.md).

## Monorepo dự kiến, chưa tạo

```text
moment/
├── frontend/             Flutter, gồm android, ios, web, lib, test
├── backend/              NestJS, các module, hợp đồng và test
├── automation/           Đặc tả, sau này chứa bản xuất đã loại bí mật
├── infra/                Compose, Caddy và vận hành theo môi trường
├── docs/                 Tài liệu, quyết định và hướng dẫn
├── scripts/              Kiểm tra, sao lưu và công cụ phát triển
├── .nvmrc                Nhánh Node của Moment
└── README.md             Hướng dẫn khởi động và liên kết docs
```

## Quy ước cho M0

- Dùng tên miền nghiệp vụ nhất quán giữa API, thuật ngữ giao diện và test. Dart theo dart format, tên file snake_case. TypeScript theo formatter/linter thống nhất, file kebab-case kèm vai trò như profile.service.ts. DTO và lớp dùng PascalCase, biến dùng camelCase. Không trả trực tiếp model Prisma cho client.
- Phân biệt dev, test và production. Kiểm tra kiểu, giá trị bắt buộc và URL khi khởi động. Chỉ đưa cấu hình công khai vào Flutter. Bản mẫu cấu hình chỉ mô tả tên biến cho URL API, kết nối DB, TTL, kho private, định danh dịch vụ và khóa. Bí mật phải được cấp khi chạy từ nguồn riêng, luân phiên được.
- Ghim cặp phiên bản tương thích, giữ lockfile ứng dụng, nâng từng nhóm nhỏ sau kiểm thử. Trước khi merge, kiểm tra format, lint, type, test và thay đổi hợp đồng OpenAPI. Commit dự kiến theo Conventional Commits, không kèm dữ liệu cá nhân hoặc thiết lập máy riêng.

## Tài nguyên và vận hành

Ngân sách thử ban đầu cho máy 14,8 GiB RAM, còn 50 GiB đĩa. Đề xuất giới hạn API và Sharp 1,5 GiB, PostgreSQL 1 GiB, n8n 1 GiB, Caddy 128 MiB. Theo dõi RSS và swap thay vì coi các con số này là đo đạc. Chạy một job ảnh mỗi lần, bắt đầu với một batch outbox 20 mục và hai HTTP call đồng thời. Khi chỉ làm UI có thể tắt các thành phần thử nghiệm của riêng Moment.

Ví dụ 5.000 ảnh với hai biến thể tổng trung bình 600 KiB mỗi ảnh chiếm khoảng 2,86 GiB, chưa tính backup, build cache hoặc bản tạm. Đo kích thước thật, cảnh báo khi còn dưới 10 GiB, từ chối upload mới dưới 5 GiB. Sao lưu mã hóa ra vị trí độc lập. Không dùng chung volume, secret, tài khoản DB hay thao tác dọn Docker toàn máy.

[↑ Mục lục](INDEX.md)
