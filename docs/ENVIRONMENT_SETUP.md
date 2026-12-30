# Môi trường phát triển Moment trên Ubuntu

## Mở phiên làm việc

Mở Terminal Bash mới dành riêng cho Moment. Nếu dùng terminal tích hợp, đóng và mở lại VS Code để nhận PATH mới.

```bash
cd ~/Projects/moment
source ~/.config/moment/node.bash
node -v
npm -v
nvm current
```

File `.nvmrc` chọn nhánh 24. Script trên dùng `nvm which` để lấy đường dẫn Node đã cài, đưa thư mục bin lên đầu PATH và đặt `NPM_CONFIG_USERCONFIG=/dev/null` trong phiên này. npm sẽ bỏ qua toàn bộ cấu hình người dùng, kể cả registry riêng nếu có. Đóng terminal này khi chuyển dự án. Terminal mới vẫn dùng Node hệ thống. Tránh `nvm use --delete-prefix` vì lệnh đó có thể sửa cấu hình npm dùng chung.

## Đường dẫn

Bash nạp `~/.config/moment/tools.bash` từ dòng bổ sung cuối `~/.bashrc`. Với shell Bash không tương tác, chạy `source ~/.config/moment/tools.bash`. Script nạp NVM bằng `--no-use`.

| Thành phần | Vị trí |
|---|---|
| Flutter và Dart | `$HOME/development/flutter/bin` trong PATH |
| Android Studio | `$HOME/development/android-studio/bin/studio` |
| Java của Studio | `$HOME/development/android-studio/jbr` |
| ANDROID_HOME | `$HOME/Android/Sdk` |
| Android CLI và ADB | `$ANDROID_HOME/cmdline-tools/latest/bin` và `$ANDROID_HOME/platform-tools` trong PATH |
| NVM_DIR | `$HOME/.nvm` |

Không đặt JAVA_HOME toàn hệ thống. Mở Studio bằng `~/development/android-studio/bin/studio`. Trong Setup Wizard, chọn SDK hiện có ở `~/Android/Sdk`, kiểm tra các điều khoản trước khi tiếp tục và bỏ chọn thiết bị ảo nếu được đề xuất. Từ màn hình Welcome, chọn More Actions → SDK Manager để kiểm tra API 36 và SDK Tools.

## Điện thoại Android

Tài khoản đã thuộc plugdev. Cài bộ quy tắc udev bằng Terminal tại máy nếu cần kết nối USB.

```bash
sudo apt-get install android-sdk-platform-tools-common
sudo udevadm control --reload-rules
```

Trên điện thoại, chạm 7 lần vào Số bản dựng trong phần Giới thiệu điện thoại, bật USB debugging trong Tùy chọn nhà phát triển. Rút và cắm lại cáp dữ liệu, mở khóa điện thoại và xác nhận khóa RSA của máy này. Chạy `adb devices -l` rồi `flutter devices`. Trạng thái mong đợi là `device`. Nếu thấy `unauthorized`, kiểm tra hộp thoại trên điện thoại.

## Docker

Docker đang tắt. Trước khi bật, lưu ý các container cũ có chính sách tự khởi động có thể chạy lại. Khi phù hợp, chạy tại máy.

```bash
sudo systemctl start docker
systemctl is-active docker
docker ps
docker network ls
docker compose version
ss -lntu
```

Giữ nguyên chính sách khởi động của hệ thống. Kiểm tra lại cổng trước khi cấu hình dịch vụ. Cổng 80 đã bận trong lần kiểm tra đầu.

## Kiểm tra lại

```bash
flutter --version
dart --version
flutter doctor -v
flutter devices
adb version
node -v
npm -v
nvm --version
docker --version
docker compose version
git --version
code --list-extensions --show-versions
```

## Tài liệu chính thức

- [Flutter Android](https://docs.flutter.dev/platform-integration/android/setup) và [Flutter Web](https://docs.flutter.dev/platform-integration/web/setup)
- [Android Studio](https://developer.android.com/studio/install) và [kết nối USB](https://developer.android.com/studio/run/device)
- [Node 24](https://nodejs.org/dist/latest-v24.x/), [NVM](https://github.com/nvm-sh/nvm), [NestJS](https://docs.nestjs.com/first-steps) và [Prisma](https://www.prisma.io/docs/orm/reference/system-requirements)
- [Docker daemon](https://docs.docker.com/engine/daemon/start/)

## Giấy phép Android

Đọc [điều khoản Android SDK của Google](https://developer.android.com/studio/terms) trước khi sử dụng. Chạy các lệnh sau trong terminal.

```bash
flutter doctor --android-licenses
flutter doctor -v
```

Nếu có lời nhắc, đọc từng điều khoản và chỉ nhập `y` nếu đồng ý. Command-line Tools 24.0 chuyển sang Android CLI. Khi cài gói, CLI đã tự tạo `$ANDROID_HOME/licenses/android-sdk-license` dù đầu vào đã đóng. Lệnh `sdkmanager --licenses` báo tùy chọn này không còn cần thiết, nên Flutter có thể không hỏi lại. Trạng thái công cụ không xác nhận bạn đã tự đọc điều khoản. Nếu không đồng ý, hãy dừng sử dụng SDK.
