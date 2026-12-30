# 10 · Xử lý sự cố

Bắt đầu bằng `./scripts/infra-status.sh` và xem log đúng service. Không đưa log chưa rà soát lên nơi công khai. Không dùng lệnh dọn Docker toàn hệ thống hay xóa volume để xử lý lỗi khởi động.

| Triệu chứng | Kiểm tra và khắc phục |
|---|---|
| Cannot connect to Docker daemon | Xem `systemctl is-active docker`, `docker context show` và `docker info`. Nếu dịch vụ đang tắt, dùng thao tác khởi động Docker trong [hướng dẫn](09_DEVELOPER_COMMANDS.md). Không nới quyền socket |
| Project moment dùng file Compose khác | Xác nhận đúng thư mục và bản sao repository. Kiểm tra nhãn com.docker.compose.project.config_files trước khi thao tác. Không chiếm tài nguyên trùng tên |
| Port already in use | Xem `ss -ltnp`. Giữ nguyên ứng dụng khác, đổi một trong POSTGRES_HOST_PORT, N8N_PORT hoặc CADDY_PORT rồi chạy up. Tránh 80, 443, 3000 và 5173 |
| Thiếu .env khi đã có volume | Khôi phục đúng bản .env cũ bằng phương thức an toàn. Xác nhận quyền 600. Không tạo khóa mới cho dữ liệu cũ |
| Dấu volume khác hoặc thiếu container | Kiểm tra Docker context, tên, nhãn, thời điểm tạo volume và bộ sao lưu tương ứng theo [quy trình khôi phục](13_FINAL_HARDENING.md). Không xóa dấu để bỏ qua lỗi |
| Docker không liệt kê hoặc inspect được tài nguyên | Kiểm tra daemon, context và quyền Docker. Không suy ra volume đã mất từ lỗi CLI |
| PostgreSQL healthy nhưng role bị từ chối | Kiểm test 02 và [đăng nhập TCP](03_POSTGRESQL_SETUP.md). Init chỉ chạy khi data directory trống. Xác minh DB, role và mật khẩu tương ứng với lần khởi tạo |
| Web trống hoặc thiếu asset | Kiểm tra dung lượng đĩa, Flutter, Python, rsync và quyền đọc. Chạy infra-up.sh để đối chiếu toàn bộ output, sau đó verify-infra.sh --read-only. Kiểm tra base href và mạng khi trình duyệt cần tải tài nguyên ngoài |
| Caddy trả 502 | Kiểm tra backend healthy và cùng mạng edge. Dùng backend:3000 và giữ /api. Cổng 3000 trên Ubuntu là tiến trình khác |
| API lạ trả index.html | Kiểm thứ tự route trong Caddyfile. Phải từ chối namespace API sau các route cho phép và trước SPA. Khởi động lại Caddy rồi chạy test 08–09 |
| n8n chưa ready | Lần đầu n8n tạo cấu trúc SQLite riêng. Chờ xong trước khi mở editor. Kiểm dung lượng volume, khóa mã hóa và quyền nếu quá lâu |
| n8n yêu cầu secure cookie | Dùng đúng http://localhost:5678/ trên Chrome cùng máy. Khi triển khai ngoài loopback cần HTTPS, không vô hiệu hóa kiểm tra bảo mật |
| Cảnh báo Python runner hoặc runner nội bộ sắp thay đổi | Phiên bản hiện tại không kèm Python 3. Chưa có Code node Python trong Phase 05. Nếu có nhu cầu, đánh giá [external task runners](https://docs.n8n.io/hosting/configuration/task-runners/) cho giai đoạn riêng |
| Lỗi TLS outbound | Đối chiếu đúng hostname, chứng chỉ, DNS và kết quả từ máy Ubuntu. Không bỏ xác thực TLS hoặc tin chứng chỉ chưa xác minh. Lần thử example.com trên mạng này trả chứng chỉ khác tên miền, hai đích n8n và npm hoạt động |
| Image backend hiện bằng SHA cũ | Chạy lại infra-up.sh. Script chỉ build khi dấu SHA-256 của đầu vào đổi. Khi cần xử lý image bị thay tag thủ công, kiểm tra ID đang chạy trước khi tạo lại riêng backend |
| Container thoát mã 137 | Xem giới hạn RAM và OOMKilled bằng định dạng rút gọn ở dưới. Đo tải trước khi thay giới hạn |

```bash
docker ps -a --filter label=com.docker.compose.project=moment
docker inspect --format '{{.Name}} {{.State.Status}} OOM={{.State.OOMKilled}}' \
  $(docker ps -aq --filter label=com.docker.compose.project=moment)
docker system df
df -h /
free -h
```

Bốn service không cần tài khoản quản trị Ubuntu trong script. Giữ nguyên credential, dữ liệu và dịch vụ bên ngoài Moment khi điều tra.
