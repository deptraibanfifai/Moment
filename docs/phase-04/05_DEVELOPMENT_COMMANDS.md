# 05 · Lệnh phát triển

Mỗi khối dưới đây bắt đầu bằng cách vào đúng thư mục trên máy Ubuntu hiện tại. Hai ứng dụng chạy độc lập. Chạy bước cài lần đầu và khi lockfile thay đổi.

## Chuẩn bị

```bash
cd ~/Projects/moment
source ~/.config/moment/node.bash
node -v
npm -v
./scripts/check-env.sh
(cd backend && npm ci)
(cd frontend && flutter pub get --enforce-lockfile)
```

Hai cặp ngoặc giữ terminal ở root. npm ci tạo lại node_modules theo package-lock.json. Flutter dùng pubspec.lock để chọn phiên bản đã kiểm tra. Lần đầu cần mạng để lấy các gói còn thiếu.

## Terminal 1 · NestJS

```bash
cd ~/Projects/moment/backend
source ~/.config/moment/node.bash
node -v
npm -v
npm run start:dev
```

Giữ terminal mở. Chế độ watch tự biên dịch lại khi sửa mã. Dừng bằng Ctrl+C trong terminal này. Nếu đang có ứng dụng khác ở cổng 3000, dùng `PORT=3100 npm run start:dev`. Chỉ đổi cổng của Moment.

## Terminal 2 · Kiểm tra API và chạy Flutter Web

```bash
cd ~/Projects/moment/frontend
source ~/.config/moment/tools.bash
curl --fail --show-error -i http://127.0.0.1:3000/api/health
flutter run -d chrome --web-port 5173
```

Nếu đã đổi cổng ở terminal 1, sửa URL tương ứng. Mong đợi HTTP 200 và JSON có status, service, version, timestamp. Chrome mở màn hình Moment. Khi đang chạy, nhấn `r` để nạp lại thay đổi giao diện hoặc `q` để thoát. Có thể chỉ chạy Flutter và bỏ qua curl.

## Chạy Android thay cho Web

Khởi động máy ảo Android hoặc kết nối máy thật đã cho phép gỡ lỗi USB. Chọn đúng ID ở cột thiết bị Android mà Flutter liệt kê.

```bash
cd ~/Projects/moment/frontend
source ~/.config/moment/tools.bash
flutter devices
read -r -p "Android device ID > " device_id
flutter run -d "$device_id"
```

Nếu chưa có thiết bị, vẫn có thể build APK theo mục sau. Không thể chạy iOS trên Ubuntu.

## Kiểm tra và tạo bản build

Sau khi dừng watch, dùng một lệnh để kiểm tra toàn bộ hoặc chạy từng script khi cần khoanh vùng lỗi.

```bash
cd ~/Projects/moment
./scripts/verify-all.sh
```

| Script | Thao tác |
|---|---|
| `check-env.sh` | Kiểm Git, Node, npm, Flutter, Dart, SDK Android. In phiên bản Chrome, Docker CLI và Compose nếu có |
| `verify-backend.sh` | Kiểm dependency đã cài, định dạng, lint, kiểu, build, unit và e2e |
| `verify-frontend.sh` | Giải dependency theo lockfile, kiểm định dạng, phân tích, test, build Web và APK debug, kiểm file đầu ra |
| `verify-all.sh` | Gọi lần lượt ba script trên. Kiểm tra HTTP thực và Chrome là các bước riêng |

Mã thoát 0 là đạt. Script trả 2 nếu thiếu điều kiện được kiểm tra trước, lỗi công cụ sẽ dừng quy trình với mã khác 0. Script không cài phần mềm hệ thống hoặc khởi động hạ tầng.

Để chạy thủ công từng lệnh Flutter, dùng khối sau. Bỏ hai cờ sau `dart format` nếu muốn ghi lại định dạng thay vì chỉ kiểm tra.

```bash
cd ~/Projects/moment/frontend
source ~/.config/moment/tools.bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web
flutter build apk --debug
```

Web ở `build/web/`, APK ở `build/app/outputs/flutter-apk/app-debug.apk` tính từ frontend. Có thể xem bản Web đã build bằng `python3 -m http.server 5173 --bind 127.0.0.1 --directory build/web`, mở http://127.0.0.1:5173 và nhấn Ctrl+C để dừng máy chủ. Cổng này cần trống.

Để chạy thủ công từng lệnh NestJS, dùng khối sau. `npm run format` là lệnh riêng khi muốn Prettier ghi lại định dạng.

```bash
cd ~/Projects/moment/backend
source ~/.config/moment/node.bash
node -v
npm -v
npm run format:check
npm run lint
npm run typecheck
npm run build
npm test -- --runInBand
npm run test:e2e -- --runInBand
npm run test:cov -- --runInBand
```

`--runInBand` cho Jest chạy tuần tự. Sau build, có thể chạy `node dist/main.js` để kiểm tra bản JavaScript đã biên dịch. Dừng bằng Ctrl+C khi xong.
