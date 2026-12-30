# 08 · Cấu hình và bí mật

Tệp được lưu trong Git là [.env.example](../../infra/docker/.env.example). Bản thật `infra/docker/.env` chỉ dùng trên máy và có quyền 600. Không sao chép giá trị CHANGE_ME để chạy. Hãy để infra-up.sh tạo tệp khi chưa tồn tại. Mỗi mật khẩu và khóa riêng được tạo từ 32 byte ngẫu nhiên của OpenSSL. Script giữ lại tệp cũ khi chạy lần sau.

| Biến | Dùng ở đâu |
|---|---|
| COMPOSE_PROJECT_NAME | Project cố định là moment. Script truyền -p moment tương đương |
| POSTGRES_DB, POSTGRES_USER | Tên DB và role bootstrap PostgreSQL |
| MOMENT_DB_USER, MOMENT_MIGRATION_USER | Tạo hai role trong cluster PostgreSQL mới |
| POSTGRES_PASSWORD, MOMENT_DB_PASSWORD, MOMENT_MIGRATION_PASSWORD | Ba Compose secrets của postgres, lần lượt là admin_password, app_password và migration_password |
| POSTGRES_HOST_PORT | Cổng host PostgreSQL. Cổng nội bộ 5432 |
| APP_NAME, NODE_ENV | Tên và môi trường NestJS. PORT nội bộ cố định 3000 |
| N8N_ENCRYPTION_KEY | Secret n8n_key cho n8n qua N8N_ENCRYPTION_KEY_FILE |
| TZ, GENERIC_TIMEZONE | Múi giờ của n8n, tách với PostgreSQL luôn dùng UTC |
| N8N_PORT, CADDY_PORT | Cổng host. n8n dùng thêm cổng host trong URL editor |

Tệp chỉ hỗ trợ các dòng KEY=value đơn giản, không cần nháy hoặc dấu cách. Không source tệp vào shell. Dùng mật khẩu dạng hex do script sinh. Mặc định chỉ mount file secret đúng nơi cần, không truyền cả .env sang container. Dùng Compose hỗ trợ [secrets từ biến môi trường](https://docs.docker.com/reference/compose-file/secrets/). Các tệp bên dưới /run/secrets chỉ dành cho service được chỉ định. Người có quyền Docker vẫn có thể đọc dữ liệu trong container.

## Kiểm tra an toàn

```bash
stat -c '%a %n' infra/docker/.env{,.volumes}
git check-ignore -v infra/docker/.env{,.volumes}
docker compose -p moment --env-file infra/docker/.env -f infra/docker/compose.dev.yaml config --quiet
```

Dùng config --quiet, tránh đưa toàn bộ cấu hình đã nội suy, dump môi trường hoặc log thô lên Git hay chat. Không bật set -x khi xử lý bí mật. Kiểm tra theo mẫu không thay thế việc đọc diff.

## Dấu đối chiếu volume

Trước khi up, restart hoặc verify, script kiểm tra nhãn Compose, mount và bốn file secret trong container còn tồn tại, kể cả khi đã dừng. Khi dịch vụ chạy, script thử đăng nhập TCP vào DB bằng ba role và đối chiếu khóa trong cấu hình n8n. Sau khi up hoặc restart thành công và xác minh được cả hai dịch vụ, script tạo `infra/docker/.env.volumes` nếu chưa có. Tệp này có quyền 600 và được Git bỏ qua theo mẫu `.env.*`.

Với cụm cũ đang chạy đủ dịch vụ, có thể tạo dấu lần đầu từ root mà không cần restart. Lệnh dưới chỉ ghi tệp cục bộ nếu chưa có và tất cả kiểm tra đều đạt.

```bash
(source scripts/infra-common.sh && infra_init && infra_check_secrets record)
```

Tệp chứa một SHA-256 gắn bốn secret, tên DB, tên role với Docker Engine và hai volume. Khi container đã mất, `infra-up.sh` chỉ sử dụng lại hai volume nếu dấu khớp. Nếu có sai lệch, dừng để [xác minh bản sao và khôi phục](13_FINAL_HARDENING.md). Giữ bản sao dấu trong nơi an toàn. Không thể phục hồi secret từ dấu này. `verify-infra.sh --read-only` không tạo hoặc sửa dấu.

## Khi cần đổi biến

Có thể sửa cổng host rồi chạy infra-up.sh. Port của backend trong Docker vẫn là 3000, trùng số với backend dev nhưng nằm trong namespace mạng khác. Tệp backend/.env phục vụ tiến trình dev độc lập.

Sao lưu .env bằng phương tiện bảo mật tách biệt với volume. Không tự sinh lại nếu đã có volume và mất tệp. Mật khẩu PostgreSQL đổi trong .env sẽ không tự đổi role hiện hữu. Với n8n cần quy trình xoay khóa có kiểm tra khôi phục. Khôi phục đúng khóa gốc trước khi chạy, tránh tạo config khác khóa. Không commit credential thật vào repository công khai.
