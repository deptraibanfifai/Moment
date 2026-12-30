# 02 · Docker Compose

[compose.dev.yaml](../../infra/docker/compose.dev.yaml) là mô tả duy nhất cho project `moment`. Docker Compose đọc YAML để tạo container, mạng và volume tương ứng. Dùng tên service trong lệnh, để Docker sinh tên container. Không dùng thuộc tính version kiểu cũ.

| Service | Image | Giới hạn RAM | Dấu hiệu sẵn sàng |
|---|---|---|---|
| postgres | postgres:17.12-bookworm | 1 GiB | pg_isready qua TCP |
| backend | moment-backend:0.1.0-dev | 1 GiB | fetch nội bộ nhận 200 và status ok |
| n8n | docker.n8n.io/n8nio/n8n:3.7.6 | 1 GiB | /healthz/readiness nhận 200 |
| caddy | caddy:2.11.9-alpine | 256 MiB | wget đọc /index.html |

**Healthcheck** là phép thử định kỳ bên trong container. Trạng thái có thể chuyển từ starting sang healthy hoặc unhealthy. Chu kỳ 10 giây, timeout 5 giây, 6 lần lỗi, thời gian khởi động 20 giây và riêng n8n 90 giây. Compose kiểm tra sớm mỗi 2 giây khi khởi động. Script chờ tối đa 180 giây sau khi tạo dịch vụ. Test riêng kiểm tra nội dung HTTP và quyền ứng dụng sâu hơn.

## Trình tự khởi động

```mermaid
flowchart TD
    A[Kiểm tra Docker, biến và cổng] --> B[Chuẩn bị Web và image API]
    B --> P[PostgreSQL]
    B --> N[n8n]
    B --> S[NestJS]
    S -->|healthy| C[Caddy]
    P --> W[Compose đợi bốn healthcheck]
    N --> W
    C --> W
    S --> W
    W --> U[In URL hoặc báo lỗi]
```

Backend có thể khởi động khi n8n chưa sẵn sàng. Caddy đợi backend healthy ở bước khởi tạo. Sau đó, sự cố backend có thể làm API trả 502 dù Caddy vẫn phục vụ file tĩnh.

**Restart policy** `on-failure:3` cho phép Docker thử khởi động lại tối đa ba lần nếu tiến trình thoát với mã lỗi. Healthcheck thất bại đơn thuần không tự khởi động lại container. Khi đã chủ động dừng hoặc sau khi khởi động lại Docker, dùng lại infra-up.sh. Log json-file giới hạn 10 MiB mỗi file và tối đa ba file mỗi container. Các giới hạn bộ nhớ là trần, không đặt trước RAM hay giới hạn CPU.

## Dữ liệu bền vững

```mermaid
flowchart LR
    P[postgres] -->|đọc ghi| PV[(moment_postgres_data)]
    N[n8n] -->|đọc ghi| NV[(moment_n8n_data)]
    C[caddy] --> CV[(moment_caddy_data)]
    C --> CF[(moment_caddy_config)]
    W[frontend/build/web] -->|chỉ đọc| C
    F[Caddyfile.dev] -->|chỉ đọc| C
    I[postgres/init] -->|chỉ đọc| P
```

**Named volume** là nơi lưu do Docker quản lý tách khỏi phần ghi của container. Thay container có thể dùng lại dữ liệu khi cùng tên volume. **Bind mount** ánh xạ một đường dẫn trên Ubuntu vào container. Ví dụ Caddy đọc thư mục Web từ máy chủ qua /srv. Nếu xóa bản build trên máy, Caddy không còn file để phục vụ. Dừng bằng infra-stop.sh giữ các volume. Volume nằm trên cùng máy vẫn cần sao lưu.
