# 09 · Vận hành trên Ubuntu

## Lần đầu

Cần Docker Engine đang chạy và tài khoản có quyền dùng Docker, Compose hỗ trợ secrets từ môi trường, healthcheck start_interval và up --wait. Máy đã thử dùng Engine 29.9.1 và Compose 5.6.0. Các script Bash dùng Git, OpenSSL, flock, ss và bộ lệnh GNU của Ubuntu. Kiểm tra và build Web cần Python 3.11+, rsync và Flutter trên PATH hoặc ở ~/development/flutter/bin. Phần kiểm thử tích hợp cần thêm curl và jq. Cần mạng để tải image và các gói chưa có trong cache.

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
| `python3 scripts/tests/test_infra.py` | Chạy hồi quy trong thư mục tạm bằng Docker CLI và Flutter giả, dùng rsync thật |

Thư viện [infra-common.sh](../../scripts/infra-common.sh) dùng chung cho các lệnh, gồm tìm root, kiểm tra .env, tên project và cổng. Các lệnh hạ tầng và verify-frontend.sh khóa thư mục infra/docker bằng flock. Nếu gặp BLOCKED do lệnh khác đang chạy, chờ lệnh đó xong. Lệnh Compose hoặc Flutter gọi trực tiếp ngoài script không dùng khóa này. Với cụm từ Phase 05.2, [tạo dấu volume](08_ENVIRONMENT_AND_SECRETS.md) trước khi bỏ container cũ.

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
- Sửa giao diện rồi dùng infra-up.sh. Lần đầu sau nâng cấp sẽ build một lần. Những lần sau script so sánh SHA-256 của đầu vào, SDK và bản Web đã xuất. Dùng verify-frontend.sh khi muốn kiểm thử và buộc biên dịch lại. Cả hai lệnh đều giữ thư mục Caddy đang đọc.
- Khi thay đổi Caddyfile, dùng infra-restart.sh để đọc lại. Khi đổi port trong .env, dùng infra-up.sh để áp cấu hình mới.
- Dùng infra-stop.sh lúc học xong. Lệnh này không dừng Nginx, Docker daemon hay hai tiến trình phát triển trên cổng 3000 và 5173.
