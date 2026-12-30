# 07 · Mạng Docker

Docker Network nối các container cùng mạng. **Service discovery** cho phép tìm địa chỉ qua tên service bằng DNS của Docker. Khi tạo lại container, IP có thể đổi. Ứng dụng dùng tên service và cổng trong container. Xem [Networking in Compose](https://docs.docker.com/compose/how-tos/networking/).

## Kiến trúc mạng

```mermaid
flowchart LR
    C[caddy] --- E((moment_edge))
    E --- B[backend]
    B --- D((moment_data))
    D --- P[postgres]
    B --- A((moment_automation))
    A --- N[n8n]
    N -->|HTTPS outbound| I[Internet]
```

Ba bridge do Compose tạo riêng. Caddy chỉ cùng mạng với backend. PostgreSQL chỉ nối data. n8n chỉ nối automation và vẫn có đường ra ngoài. Backend có mặt trên cả ba. Không có Docker socket, network host hoặc external network. Phân tách bridge không thay thế xác thực ứng dụng hay firewall cho production.

## Từ máy host và từ container

| Dịch vụ | Trình duyệt hoặc công cụ trên Ubuntu | Từ service cùng mạng |
|---|---|---|
| Caddy | `http://localhost:8080` | `http://caddy:8080` |
| NestJS Docker | Qua `http://localhost:8080/api/health` | `http://backend:3000` |
| PostgreSQL | `127.0.0.1:5432` | `postgres:5432` |
| n8n | `http://localhost:5678` | `http://n8n:5678` |

**Port mapping** dạng `127.0.0.1:8080:8080` lần lượt chỉ IP lắng nghe ở host, cổng host, cổng bên trong. Khi đổi CADDY_PORT, chỉ cổng bên ngoài đổi. Nếu docker ps in `80/tcp` hoặc `443/tcp` mà không có mũi tên ánh xạ, các cổng đó chỉ được image khai báo.

localhost luôn trỏ tới nơi chương trình đang chạy. Trong n8n, localhost là container n8n. Trên Ubuntu, `localhost:3000` trỏ tới tiến trình phát triển ngoài Docker. Trên điện thoại, localhost trỏ tới điện thoại. Không dùng IP container làm cấu hình.

## Tự đối chiếu

```bash
docker network ls --filter label=com.docker.compose.project=moment
docker network inspect moment_edge moment_data moment_automation \
  --format '{{.Name}} {{range .Containers}}{{.Name}} {{end}}'
```

Có thể kiểm tra từng lượt gọi bằng [bộ kiểm thử](../../scripts/verify-infra.sh). Test 04, 06 và 12 kiểm tra lưu lượng thực, tên service cùng membership của cả ba mạng.
