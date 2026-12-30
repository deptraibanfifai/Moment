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
stat -c '%a %n' infra/docker/.env
git check-ignore -v infra/docker/.env
docker compose -p moment --env-file infra/docker/.env -f infra/docker/compose.dev.yaml config --quiet
```

Dùng config --quiet, tránh đưa toàn bộ cấu hình đã nội suy, dump môi trường hoặc log thô lên Git hay chat. Không bật set -x khi xử lý bí mật. Kiểm tra theo mẫu không thay thế việc đọc diff.

## Khi cần đổi biến

Trước khi up, restart hoặc verify, script đối chiếu bốn secret trong .env với file tương ứng trong các container còn tồn tại, kể cả khi đã dừng. Nếu không khớp hoặc không đọc được, script trả BLOCKED. Kiểm tra lại bản .env gốc và quyền truy cập Docker. Bước này không xác minh mật khẩu đã lưu trong catalog PostgreSQL. Khi chỉ còn volume và không còn container để đối chiếu, phải giữ đúng bộ khóa gốc.

Có thể sửa cổng host rồi chạy infra-up.sh. Port của backend trong Docker vẫn là 3000, trùng số với backend dev nhưng nằm trong namespace mạng khác. Tệp backend/.env phục vụ tiến trình dev độc lập.

Sao lưu .env bằng phương tiện bảo mật tách biệt với volume. Không tự sinh lại nếu đã có volume và mất tệp. Mật khẩu PostgreSQL đổi trong .env sẽ không tự đổi role hiện hữu. Với n8n cần quy trình xoay khóa có kiểm tra khôi phục. Khôi phục đúng khóa gốc trước khi chạy, tránh tạo config khác khóa. Không commit credential thật vào repository công khai.
