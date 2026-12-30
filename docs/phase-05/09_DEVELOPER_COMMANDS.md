# 09 · Vận hành trên Ubuntu

## Lần đầu

Cần Docker Engine đang chạy và tài khoản có quyền dùng Docker, Compose hỗ trợ secrets từ môi trường, healthcheck start_interval và up --wait. Máy đã thử dùng Engine 29.9.1 và Compose 5.6.0. Các script Bash dùng Git, OpenSSL, ss và bộ lệnh GNU của Ubuntu. Phần lọc log và kiểm thử còn dùng python3, curl và jq. Cần Flutter trên PATH hoặc ở ~/development/flutter/bin nếu phải build Web. Cần mạng để tải image và các gói chưa có trong cache.

```bash
cd ~/Projects/moment
docker info --format '{{.ServerVersion}}'
docker compose version
./scripts/infra-up.sh
./scripts/infra-status.sh
```

Nếu Docker chưa chạy, khởi động dịch vụ Docker có sẵn trên máy bằng `systemctl start docker.service` và xác thực trong giao diện Ubuntu nếu được hỏi. Script không dùng sudo, không cài công cụ và không bật tự khởi động.

Mở [Flutter Web](http://localhost:8080/), [Health API](http://localhost:8080/api/health) và [n8n](http://localhost:5678/). PostgreSQL là dịch vụ TCP ở 127.0.0.1:5432. Dùng công cụ như psql, không mở cổng này bằng Chrome.

## Chọn lệnh

| Lệnh từ root | Tác dụng |
|---|---|
| `./scripts/infra-up.sh` | Kiểm daemon, quyền sở hữu tài nguyên, .env, cổng. Chuẩn bị Web và image API nếu cần, tạo hoặc bật service, chờ healthy |
| `./scripts/infra-status.sh` | Xem container, port, trạng thái và ảnh chụp CPU/RAM tức thời |
| `./scripts/infra-logs.sh backend` | Xem tối đa 100 dòng gần nhất mỗi service, có lọc dữ liệu nhạy cảm |
| `./scripts/infra-logs.sh caddy n8n` | Xem nhiều service. Không truyền tên sẽ xem cả project |
| `./scripts/infra-restart.sh` | Khởi động lại các container hiện có và chờ khỏe. Không áp biến mới |
| `./scripts/infra-stop.sh` | Dừng bốn service. Giữ container, volume, network và .env |
| `./scripts/verify-infra.sh --read-only` | Kiểm tra khi đang dùng dịch vụ, bỏ qua các bước restart, stop và chạy lại up |
| `./scripts/verify-infra.sh` | Chạy 20 phép kiểm tra tích hợp, có bước gián đoạn tạm thời |

Thư viện [infra-common.sh](../../scripts/infra-common.sh) dùng chung cho sáu lệnh, gồm tìm root, kiểm tra .env, tên project và cổng. Không cần chạy riêng. Có thể gọi từ thư mục khác bằng đường dẫn đầy đủ, ví dụ `~/Projects/moment/scripts/infra-status.sh`.

## Kiểm tra tích hợp

Khi cần giữ dịch vụ đang chạy, dùng `./scripts/verify-infra.sh --read-only`. Các bước 13–15 và 19 sẽ báo SKIPPED. Những lệnh kiểm tra vẫn phát sinh truy vấn đọc và có thể tạo access log. Script sử dụng thêm các tiện ích chuẩn tar, cmp và awk để đối chiếu file secret mà không in giá trị.

Chỉ chạy lệnh đầy đủ dưới đây trên máy phát triển khi có thể gián đoạn PostgreSQL và n8n. Không chạy xen kẽ với lệnh up, stop hoặc restart khác.

```bash
cd ~/Projects/moment
./scripts/verify-infra.sh
```

Test 13 restart PostgreSQL. Test 14 restart n8n. Test 15 dừng riêng n8n, gọi API rồi bật lại n8n. Có xử lý thoát khi gặp lỗi hoặc tín hiệu thông thường để thử khôi phục đúng service bị gián đoạn. Test 19 chạy lại up. Giới hạn kiểm tra là 300 giây, có thêm thời gian cho khôi phục nếu timeout. Trường hợp mất điện hoặc SIGKILL, kiểm tra lại bằng status và up.

Mã thoát 0 là hoàn thành. FAILED báo bước bị lỗi, BLOCKED báo thiếu điều kiện. SKIPPED dành cho dịch vụ dev hoặc Nginx vốn không chạy. Lỗi kiểm tra hoặc timeout trả mã khác 0. Để kiểm tra nhanh mà không gián đoạn, dùng status và curl.

```bash
curl -fsS http://localhost:8080/api/health
curl -fsS http://localhost:5678/healthz
curl -fsS http://localhost:5678/healthz/readiness
```

## Sau khi thay đổi

- Sửa mã API, Dockerfile hoặc lockfile rồi dùng infra-up.sh để kiểm tra lại đầu vào build.
- Sửa giao diện rồi dùng infra-up.sh. Nếu đã thay đổi giờ file, xóa hoặc đổi tên asset, chủ động chạy `(cd frontend && flutter build web)` và khởi động lại Caddy bằng infra-restart.sh để đảm bảo mount đúng thư mục.
- Khi thay đổi Caddyfile, dùng infra-restart.sh để đọc lại. Khi đổi port trong .env, dùng infra-up.sh để áp cấu hình mới.
- Dùng infra-stop.sh lúc học xong. Lệnh này không dừng Nginx, Docker daemon hay hai tiến trình phát triển trên cổng 3000 và 5173.
