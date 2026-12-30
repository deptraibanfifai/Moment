# Báo cáo môi trường Moment

Kiểm tra ngày 29/12/2026 theo giờ Việt Nam. Xem [hướng dẫn sử dụng](ENVIRONMENT_SETUP.md) để kích hoạt Node, kiểm tra giấy phép và hoàn tất các bước cần quyền quản trị.

## Hiện trạng trước khi cài đặt

| Phân loại | Kết quả |
|---|---|
| [INSTALLED] | Ubuntu 26.04.1 LTS x86_64, Bash, Intel Core i5-12500H 12 nhân 16 luồng, RAM 14,8 GiB, swap 4 GiB, ổ gốc trống 61 GiB |
| [INSTALLED] | Git 2.53.0, curl 8.18.0, unzip 6.0, xz-utils 5.8.3, zip 3.0, libglu1-mesa 9.0.2, wget 1.25.0, ca-certificates 20261130, build-essential 12.12ubuntu2.26.04.2 |
| [INSTALLED] | VS Code 1.151.1, Chrome 155.0.8059.84, OpenJDK và javac 17.0.21.1, Docker CLI và dockerd 29.9.1, Compose 5.6.0 |
| [MISSING] | Flutter, Dart, Android Studio, SDK và công cụ Android, quy tắc udev cho ADB, NVM, Node 24 và 8 extension |
| [NEEDS CONFIGURATION] | Docker service và socket không hoạt động, tài khoản đã thuộc docker và plugdev |
| [INCOMPATIBLE] | Node 22.22.1 không đúng nhánh 24 yêu cầu. npm 10.9.11 dùng prefix cá nhân xung đột với nvm use |

Cổng TCP 80 đang lắng nghe trên 0.0.0.0. Không thấy socket lắng nghe trên 443, 3000, 5432, 5678, 8080. Giữ nguyên dịch vụ đang chạy.

## Android và thiết bị

Đã cài API 36 revision 2, Build-Tools 36.0.0, Command-line Tools 24.0, Android CLI 1.1.17205650, Platform-Tools 37.0.3, ADB 1.0.41, NDK 28.2.13676358 và CMake 3.22.1. CLI tự ghi tệp giấy phép trong quá trình cài đặt, không có câu trả lời tương tác. Người dùng cần đọc điều khoản theo hướng dẫn.

ADB khởi động được trên cổng 5037. Danh sách thiết bị trống. Gói udev chưa có, mô phỏng apt cho thấy chỉ cần thêm android-sdk-platform-tools-common và android-udev-rules. sudo yêu cầu xác thực tương tác.

VT-x có sẵn. Mở /dev/kvm để đọc ghi và truy vấn phiên bản KVM API thành công (12). RAM khả dụng lúc đầu khoảng 9,7 GiB. Dung lượng đủ cho một thiết bị ảo nhỏ, nhưng RAM hạn chế nếu mở Studio, Chrome và Docker cùng lúc. Ưu tiên điện thoại thật. Chưa cài emulator, tạo AVD hay tải system image.

## Node và Docker

Đã kiểm tra NVM 0.42.0, Node 24.24.0 và npm 11.21.3 trong phiên Moment. NVM xác minh checksum khi tải. Alias mặc định là system. Bash mới vẫn dùng Node 22.22.1 và npm 10.9.11.

Docker daemon đang inactive và disabled. Không có /var/run/docker.sock. docker ps, docker info và docker network ls không kết nối được. Chưa thể xác minh phiên bản server, danh sách container, network hay quyền truy cập khi daemon chạy. Không thay đổi nhóm, dịch vụ hoặc dữ liệu Docker.

## VS Code

Các extension đã kiểm tra bằng CLI sau khi cài. Bảng dưới phản ánh lần kiểm tra cuối.

| Extension | Phiên bản | Trạng thái |
|---|---|---|
| dart-code.dart-code | 3.150.0 | Đã cài thêm |
| dart-code.flutter | 3.150.0 | Đã cài thêm |
| dbaeumer.vscode-eslint | 3.0.34 | Đã cài thêm |
| esbenp.prettier-vscode | 12.4.0 | Đã cài thêm |
| humao.rest-client | 0.25.1 | Đã cài thêm |
| ms-azuretools.vscode-containers | 2.5.3 | Đã cài thêm |
| nicolasdschmidt.lunar-pink | 1.4.0 | Có sẵn |
| openai.chatgpt | 26.1218.102019 | Có sẵn |
| prisma.prisma | 31.13.0 | Đã cài thêm |
| usernamehw.errorlens | 3.30.0 | Đã cài thêm |

Lần đầu có 9 extension. Ngay sau khi cài thêm, CLI liệt kê đủ 17. Lúc 21 giờ 46 phút 47 giây, nhật ký VS Code ghi nhận việc gỡ nhóm Java khỏi profile. Lần cuối còn 10 extension. Bảy mục biến mất gồm redhat.java 1.59.0 và các extension vscjava gồm vscode-gradle 3.19.0, vscode-java-debug 0.60.1, vscode-java-dependency 0.27.7, vscode-java-pack 0.31.2, vscode-java-test 0.47.0 và vscode-maven 0.46.0. Không có lệnh gỡ trong quá trình thiết lập Moment. Chưa xác định nguồn yêu cầu gỡ nên không đảo ngược thay đổi đồng thời này.

## Kết quả cuối

- Flutter Stable 3.50.4, Dart 3.14.4, DevTools 2.61.0. SDK thuộc tài khoản hiện tại. Đã bật Android và Web, chạy precache và kiểm tra SHA-256 của các bản tải Flutter và Android Studio. Đã chuyển sang tải tiếp Studio từ dl.google.com khi máy chủ ban đầu tải chậm.
- Android Studio Rabbit 3 2026.2.3 Patch 1 đã giải nén. Flutter nhận đúng JBR 25.0.4.1. Chưa chạy GUI hoặc build APK.
- flutter doctor -v đạt Flutter, Android, Chrome, thiết bị và mạng. Chỉ Linux Desktop thiếu công cụ ngoài phạm vi. flutter devices thấy Chrome và Linux.
- flutter build web --no-wasm-dry-run thành công trong thư mục tạm. Đã xóa ứng dụng thử nghiệm và các tệp nén tải thủ công. Còn khoảng 51 GiB trống.
- Có thể bắt đầu Module 0 với Flutter Web và Node. Cần bật và kiểm tra Docker trước các tác vụ container. Android cần người dùng xem điều khoản và kết nối thiết bị để kiểm thử thực tế.
