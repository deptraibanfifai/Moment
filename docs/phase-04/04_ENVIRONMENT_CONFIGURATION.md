# 04 · Cấu hình môi trường

## Chọn đúng bộ công cụ

Trên máy Ubuntu này, mỗi terminal có môi trường riêng. Chạy các dòng sau trong chính terminal sẽ dùng npm.

```bash
cd ~/Projects/moment
cat .nvmrc
source ~/.config/moment/node.bash
node -v
npm -v
flutter --version
```

Tệp .nvmrc ghi `24`. Kết quả khi kiểm tra là Node v24.24.0 và npm 11.21.3. Tệp node.bash nạp tools.bash, chọn bản Node cục bộ qua nvm và tách cấu hình npm trong shell này. Nếu chỉ chạy Flutter, có thể dùng `source ~/.config/moment/tools.bash`. Không cần sửa .bashrc hoặc .npmrc. Trên máy khác, đưa SDK Flutter vào PATH, đặt ANDROID_HOME tới SDK và dùng Node 24 theo .nvmrc.

## Cấu hình NestJS

Từ root, vào `backend` trước khi chạy npm. Nếu chưa cần thay mặc định, bỏ qua bước tạo tệp. Muốn thay cổng lâu dài, có thể tạo bản riêng rồi chỉnh bằng trình soạn thảo.

```bash
cd ~/Projects/moment/backend
if [ ! -e .env ]; then cp .env.example .env; fi
```

Khi khởi động, [main.ts](../../backend/src/main.ts) tìm .env trong thư mục làm việc. Node 24 dùng process.loadEnvFile khi tệp tồn tại. Biến đã đặt trong shell được ưu tiên. [AppConfig](../../backend/src/config/app.config.ts) đọc các giá trị lúc Nest tạo provider. Khởi động lại sau khi sửa .env.

| Biến | Mặc định | Ảnh hưởng |
|---|---|---|
| `NODE_ENV` | development | Tên môi trường trong log khởi động |
| `PORT` | 3000 | Cổng nghe. Phải gồm chữ số và trong khoảng 1–65535. Nếu bỏ biến, dùng 3000. Chuỗi rỗng gây lỗi |
| `APP_NAME` | moment-api | Tên dịch vụ trong log và trường service của Health API |

Tệp [.env.example](../../backend/.env.example) chỉ có ba giá trị mẫu. Giữ .env ngoài Git. Nếu 3000 đang bận, dùng `PORT=3100 npm run start:dev` và đổi cổng khi gọi curl. Giữ nguyên Nginx ở cổng 80.

## Địa chỉ API cho Flutter trong tương lai

Bootstrap hiện không gọi API. Khi làm phần kết nối ở Phase 07 có thể truyền URL công khai ở thời điểm biên dịch và đọc bằng `const String.fromEnvironment('API_BASE_URL')`. Ví dụ chạy từ frontend sau khi triển khai phần đọc biến.

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api
```

| Nơi chạy | Giá trị minh họa | Điều cần nhớ |
|---|---|---|
| Chrome desktop cùng máy | `http://localhost:3000/api` | Cổng Web khác cổng API nên cần cấu hình CORS theo origin khi tích hợp |
| Android Emulator chuẩn | `http://10.0.2.2:3000/api` | Địa chỉ đặc biệt trỏ về máy phát triển. Kiểm tra chính sách HTTP của bản debug trước khi nối |
| Android thật | `https://dev.example.test:8080/api` | Cần hostname phân giải được trên điện thoại, máy chủ truy cập được và chứng chỉ tin cậy |
| Chrome hoặc Safari trên điện thoại | `https://dev.example.test:8080/api` | localhost trỏ tới điện thoại. Tránh tải API HTTP từ trang HTTPS. Cần cùng origin hoặc CORS phù hợp |
| Production | `https://api.example.com/api` | Thay bằng miền triển khai thật có HTTPS |

Các tên miền chỉ minh họa. Chưa có proxy HTTPS, cấu hình CORS hay địa chỉ production. Đường dẫn nghiệp vụ sẽ theo hợp đồng API khi triển khai. Nếu thay đổi dart-define, chạy hoặc build lại. Giá trị có thể đọc từ bản phân phối nên tuyệt đối không truyền mật khẩu, khóa ký, token hoặc webhook secret. Không ghi IP LAN cá nhân vào source.
