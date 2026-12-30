# 13 · Phase 05.3 — Kiểm tra volume và cập nhật Flutter Web

Ngày 30/12/2026 trên Ubuntu, nhánh `feature/phase-05-infrastructure`, đầu vào `4e8c2d4`. Cây làm việc ban đầu sạch và đồng bộ với GitHub. Docker Engine 29.9.1, Compose 5.6.0, Flutter 3.50.4, Python 3.14.4 và rsync 3.5.2.

**Đánh giá merge** — Đủ điều kiện đưa vào review để merge vào `main` cho môi trường phát triển cục bộ. Trước khi bỏ container của các bản cài cũ, cần [ghi dấu volume](08_ENVIRONMENT_AND_SECRETS.md) khi cả hai dịch vụ còn hoạt động. Việc merge, triển khai production và Phase 06 nằm ngoài đợt này.

## Kết quả review

| Mức ảnh hưởng trước sửa | Nguyên nhân và tác động | Thay đổi |
|---|---|---|
| Cao | Mất container thì không còn file secret để so với .env. Dùng nhầm mật khẩu hoặc khóa có thể làm ứng dụng mất quyền truy cập DB hoặc credential n8n | Kiểm tra cả hai volume và dấu SHA-256 cục bộ. Chặn khi thiếu bằng chứng, sai cấu hình hoặc sai volume |
| Cao | Lỗi inspect từng được xử lý như chưa có volume khi tạo .env. Có thể sinh bộ khóa mới cho dữ liệu cũ | Kiểm mã thoát khi liệt kê và inspect. Xác nhận đúng nhãn project, tên logic, đường dẫn Compose, mount, chủ tệp và quyền |
| Trung bình | Thời gian sửa không thể hiện file đã xóa, đổi tên hoặc khôi phục từ bản cũ. Thay cả thư mục làm Caddy có thể tiếp tục đọc thư mục trước đó | Băm đường dẫn và nội dung, kiểm bản xuất, build tách biệt rồi đồng bộ tại chỗ. Đối chiếu device và inode của mount |
| Trung bình | Hai lệnh có thể cùng tác động vào Web hoặc container. .env cũng có thể đổi trong lúc build | Dùng flock chung trên thư mục infra/docker, kiểm lại .env trước lệnh Compose và xác minh lại tài nguyên sau build |
| Trung bình | Lỗi đọc image từng dẫn tới build mới. Fixture cho thấy stderr từ CLI và dòng log chứa khóa hex cũ có thể lọt qua bộ lọc | Tách lỗi CLI khỏi kết quả rỗng, báo lỗi theo thao tác. Che thêm chuỗi hex 64 ký tự khi xem log |
| Thấp | Bộ kiểm thử frontend gọi Flutter ghi trực tiếp vào thư mục đang phục vụ | Dùng cùng cơ chế build tạm và cùng khóa với lệnh up |

Đã rà Dockerfile và .dockerignore, Compose, Caddyfile và SQL init. Giữ thiết kế build nhiều giai đoạn, runtime Node không chạy bằng root, các cổng loopback, healthcheck, mạng, volume, quyền PostgreSQL và allowlist của Caddy. Các phép kiểm tra runtime, đăng nhập, định tuyến, tài sản tĩnh và giới hạn tài nguyên đều đạt. infra-stop.sh và infra-status.sh nhận kiểm tra quyền sở hữu và khóa qua thư viện chung. Không cần sửa trực tiếp những tệp này.

## Dữ liệu và bí mật

`infra/docker/.env.volumes` là tệp cục bộ quyền 600, được Git bỏ qua. Dấu gộp bao gồm phiên bản định dạng, ID Docker Engine, tên, thời điểm tạo, driver và scope của hai volume, DB, ba tên role, ba mật khẩu cùng khóa n8n. Tệp chỉ chứa một SHA-256. Cổng host có thể đổi độc lập. Tạo tệp bằng hard link từ tệp tạm đã ghi đủ, không ghi đè đích có sẵn.

| Trạng thái trước up | Xử lý |
|---|---|
| Chưa có tài nguyên Moment hay dấu | Cho phép tạo .env lần đầu khi còn thiếu. Ghi dấu sau khi cả hai dịch vụ được xác minh |
| Container đang chạy | Kiểm tra mount, bốn file secret, tên DB và role. Thử SELECT 1 qua TCP cho cả ba role, đối chiếu khóa trong cấu hình n8n |
| Container đã dừng | Đọc file secret bằng docker cp và kiểm tra cấu hình. Kiểm tiếp dữ liệu thực sau khi khởi động thành công |
| Mất một hoặc cả hai container dữ liệu | Chỉ up khi còn hai volume đúng nhãn và dấu khớp. Kiểm tra thêm mọi container còn lại |
| Thiếu một volume, dấu hỏng hoặc khác, thiếu .env trên cụm cũ, Docker không đọc được tài nguyên | BLOCKED. Không sinh khóa thay thế, ghi đè dấu hoặc tự sửa dữ liệu |

Đợt này đã tạo dấu cục bộ cho cụm đang chạy theo [quy trình cho cụm cũ](08_ENVIRONMENT_AND_SECRETS.md). Đã chạy lại để xác nhận dấu khớp. Không thay .env, mật khẩu, khóa hoặc tài khoản n8n.

## Build và phục vụ Web

- `scripts/infra-web.py` duyệt có sắp xếp cây lib, assets, web, hai tệp pubspec, cấu hình overrides, l10n và build nếu có. Băm cả tên tương đối, nội dung, tham số build và phiên bản Flutter, engine, Dart. Bỏ qua thư mục sinh tự động và cache. Dấu đầu ra riêng kiểm tra toàn bộ file trong bản xuất.
- Nếu thiếu dấu, thiếu file hay nội dung khác, tạo bản mới dưới frontend/build bằng `flutter build web --no-pub --output=...` sau khi kiểm tra lockfile. Xác nhận index.html, main.dart.js và flutter_bootstrap.js có nội dung và đầu vào vẫn khớp.
- Đồng bộ bằng rsync có checksum, trì hoãn cập nhật và xóa file thừa. Giữ thư mục gốc của mount. Chỉ thay `frontend/build/.moment-web.sha256` sau khi đối chiếu toàn bộ đầu ra. Nếu mount đã lệch từ trước, up chỉ tạo lại riêng Caddy để sửa mount, sau đó kiểm tra lại. Build thông thường không đòi restart.
- Build thật trong lần kiểm tra này diễn ra trong bản sao tạm. Thư mục Web đang phục vụ giữ nguyên. Lần infra-up.sh tiếp theo trên workspace sẽ build nếu chưa có dấu.

## Bằng chứng kiểm thử

| Kiểm tra | Kết quả | Quan sát |
|---|---|---|
| `python3 scripts/tests/test_infra.py` | PASSED 19/19 | Thư mục tạm, khóa ngẫu nhiên giả, Docker CLI và Flutter giả, rsync thật. Bao gồm cài mới, chạy lặp, container dừng hoặc mất, mất .env, sửa từng secret, đổi DB, sai volume, đổi Engine, lỗi CLI, quyền, symlink, tranh khóa, biến shell và log |
| Các ca Web trong cùng bộ | PASSED | Sửa với mtime cũ, thêm, đổi tên, xóa Dart, thêm/xóa asset có khoảng trắng, đổi SDK, manifest, lockfile, cấu hình Web, cache, thiếu/hỏng artifact, build lỗi hoặc đổi nguồn giữa chừng, sửa mount lệch |
| Flutter thật và Caddy tạm | PASSED | Dùng binary Caddy từ image đang chạy, cổng loopback tạm, giữ thư mục qua file descriptor. Cùng tiến trình đọc đúng index và ba file JS/manifest sau build, file cũ trả 404. Chạy lại bỏ qua build |
| `bash -n` và `docker compose … config --quiet` | PASSED | 14 tệp Bash, kể cả mock. Compose hợp lệ |
| `./scripts/verify-infra.sh --read-only` | PASSED 16, SKIPPED 4 | Bỏ qua 13–15 và 19 để giữ dịch vụ hoạt động. Đã đọc dấu role, SQLite và khóa. .env và dấu volume giữ nguyên trong suốt phép kiểm tra |
| HTTP trực tiếp | PASSED 5/5 | localhost trên 8080/, 8080/api/health, 5678/, 5173/ và 3000/api/health đều trả 200. Hai API cùng trả status ok, service moment-api, version 0.1.0 |
| ShellCheck | SKIPPED | Không có sẵn trên máy |
| FAILED / BLOCKED | 0 / 0 | Các ca cố ý đưa dữ liệu sai đạt khi script từ chối đúng và giữ dữ liệu |

Bốn container đều healthy, cùng ID và thời điểm khởi động trước và sau kiểm tra. Backend `0627a6003ec4`, Caddy `e5b33b80234d`, n8n `13a36444ec1c` và PostgreSQL `d4136f12ebe3`. Vẫn có bốn volume của Moment. Caddy thật nhìn thấy cùng thư mục với host và trả đúng năm asset trong kiểm tra tích hợp. Không chạy lại bộ có restart trên cụm thật.

## Khôi phục sau lỗi

1. Khi gặp BLOCKED, giữ nguyên dữ liệu. Xem `docker context show`, `docker info --format '{{.ServerVersion}}'` và `docker volume ls --filter label=com.docker.compose.project=moment`. Đối chiếu tên và thời điểm tạo bằng lệnh bên dưới. Sửa lỗi kết nối hoặc quyền Docker trước khi kết luận mất volume.
2. Khi mất hoặc sửa nhầm .env, khôi phục bản gốc từ kho sao lưu bảo mật, đúng chủ tệp và quyền 600. Nếu còn volume gốc và mất container, khôi phục cả dấu tương ứng trước khi up. Nếu chỉ mất dấu và cả hai container vẫn chạy, dùng quy trình [xác minh và ghi dấu](08_ENVIRONMENT_AND_SECRETS.md).
3. Khi dấu khác, không xóa hoặc chỉnh dấu để qua kiểm tra. Khi restore sang Engine hoặc volume mới, giữ bản gốc tách biệt. Khôi phục trên môi trường cô lập, xác minh nguồn backup, quyền ba role, khóa n8n và khả năng đọc dữ liệu. Chỉ ghi dấu cho bản phục hồi đã được xác minh trong workspace riêng có đủ container. Nếu mất cả container lẫn dấu, cần khôi phục bộ sao lưu đáng tin cậy hoặc xác minh thủ công trên bản sao trước khi sử dụng.
4. Khi build lỗi, sửa đầu vào, SDK, dung lượng hoặc quyền ghi rồi chạy lại `./scripts/infra-up.sh`. Nếu rsync bị ngắt, kiểm tra lại đầu ra bằng lệnh up và `./scripts/verify-infra.sh --read-only`. Không xóa thư mục đang mount.

```bash
docker volume inspect --format '{{.Name}} {{.CreatedAt}} {{.Driver}}' \
  moment_postgres_data moment_n8n_data
```

## Giới hạn còn lại

- Dấu xác minh cấu hình và định danh Docker. Restore đè nội dung trong cùng volume có thể giữ nguyên định danh. Khi container bị mất hoặc dừng, kiểm tra đăng nhập và cấu hình đang dùng phải chờ dịch vụ chạy. Chưa thử phục hồi dữ liệu thật hoặc giải mã credential người dùng. Dấu cũng không chống được người có quyền sửa cả tệp cục bộ và Docker.
- flock chỉ phối hợp các script cùng workspace. So sánh device và inode dành cho Docker Engine cục bộ trên Linux. rsync thay từng file, có thể xuất hiện khoảng ngắn lẫn hai phiên bản nếu đọc đúng lúc công bố. Nếu thêm đường dẫn asset hoặc dependency cục bộ ngoài tập hiện tại, cập nhật danh sách đầu vào.
- Lọc log theo mẫu có thể che cả digest hợp lệ và vẫn có thể bỏ sót bí mật ở định dạng khác. Tiếp tục giữ log riêng. Các giới hạn về runner n8n và quyền cho migration trong [review 05.1](12_INFRASTRUCTURE_REVIEW.md) vẫn còn.

## Danh sách tệp thay đổi

| Nhóm | Tệp |
|---|---|
| Vận hành | `scripts/infra-common.sh`, `scripts/infra-volumes.sh`, `scripts/infra-logs.sh`, `scripts/infra-restart.sh`, `scripts/infra-up.sh`, `scripts/infra-web.py` |
| Kiểm tra | `scripts/verify-frontend.sh`, `scripts/verify-infra.sh`, `scripts/tests/docker.sh`, `scripts/tests/flutter.sh`, `scripts/tests/test_infra.py` |
| Mục lục | `README.md`, `docs/INDEX.md`, `docs/phase-05/00_INDEX.md` |
| Tài liệu trong docs/phase-05 | `06_CADDY_REVERSE_PROXY.md`, `08_ENVIRONMENT_AND_SECRETS.md`, `09_DEVELOPER_COMMANDS.md`, `10_TROUBLESHOOTING.md`, `13_FINAL_HARDENING.md` |
