# 13 · Tương thích nền tảng và môi trường

**Mốc đối chiếu 29/12/2026**. Xác minh bằng đọc tệp, truy vấn trạng thái, metadata registry và tài liệu công khai. Không cài package, biên dịch dự án hoặc tạo thiết bị trong Phase 02. Tương thích theo ràng buộc tối thiểu chưa chứng minh toàn bộ dependency giải được hoặc chạy đúng trên thiết bị.

## Các nguồn trạng thái

| Bằng chứng | Kết quả và cách sử dụng |
|---|---|
| [Báo cáo thiết lập ban đầu](INSTALLATION_REPORT.md) | Web mẫu build được, chưa build APK. Có lúc Docker tắt và Flutter báo thiếu Linux desktop. Đây là ảnh chụp lịch sử |
| Chủ dự án cập nhật | Flutter Doctor hiện No issues found, Docker chạy, chưa có AVD hoặc điện thoại. Không chạy lại doctor trong pha tài liệu |
| Đọc lại môi trường | Flutter cache 3.50.4 stable, Dart 3.14.4 theo báo cáo. JBR 25.0.4.1. Node 24.24.0, npm 11.21.3 khi nạp phiên Moment. Docker server 29.9.1 và Compose 5.6.0, docker và nginx active. Nginx dùng 80. Không thấy TCP listener 5173, 3000, 5432, 5678, 8080 lúc kiểm tra |
| Giới hạn máy | Ubuntu 26.04.1 LTS x86_64, RAM xấp xỉ 15 GiB, ổ trống khoảng 50 GiB. Không yêu cầu Linux desktop target. Xem [ngân sách](05_SYSTEM_ARCHITECTURE.md) |

## Platform Compatibility Matrix

> **Cập nhật Phase 06.1.3 (31/12/2026) — Web-First:** Version 1.0 tập trung vào **Web Desktop, Web Mobile và Tablet Web** (Responsive Design, PWA khi trình duyệt hỗ trợ, camera trình duyệt, gallery upload, realtime, Web Notification khi được hỗ trợ). Android app và Home Screen Widget dời sang Version 1.5; iOS app và WidgetKit dời sang Version 2.0. Các cột Android/iOS vẫn được giữ lại để bảo đảm kiến trúc đa nền tảng và tương thích schema.

Các ô kết hợp khả năng nền tảng với phương án đề xuất. “Có điều kiện” phải kiểm tra lúc chạy. Không coi Web Mobile như app native. Mọi kết nối Web/API công khai dùng HTTPS/WSS. Dự án không dùng Expo.

| Khả năng | Web Desktop | Web Mobile | Android app | iOS app |
|---|---|---|---|---|
| Responsive layout | Rail, lưới và bàn phím | Một cột, thanh địa chỉ và bàn phím ảo | Safe area, xoay, Back hệ thống | Safe area, Dynamic Type và vuốt quay lại |
| Camera access | getUserMedia cần webcam, quyền và secure context | Ưu tiên camera sau, facingMode và đèn tùy browser | Plugin camera, kiểm khả năng lens/flash và lifecycle | Camera native qua plugin, khai báo mục đích, thử thiết bị thật |
| Gallery access | File picker và kéo thả tùy hỗ trợ | File input, capture chỉ là gợi ý | System Photo Picker khi có, phục hồi picker sau Activity bị hủy | System picker, giới hạn chọn, kiểm tra HEIC |
| File upload | Multipart từ byte/Blob, giải phóng URL | Giới hạn RAM, không dựa vào upload nền | Multipart từ file private, cancel/retry | File tạm, app bị suspend có thể ngắt |
| Local storage | Tùy chọn không nhạy cảm, nháp trong RAM | Bộ nhớ có thể bị thu hồi khi đóng tab | App sandbox, xóa cache theo phiên | Sandbox, App Group riêng cho thumbnail widget |
| Authentication storage | Access RAM và refresh cookie HttpOnly | Như desktop, thử giới hạn cookie trên Safari | RAM và kho mã hóa có Keystore | RAM và Keychain |
| Push notification | Web Push nếu hỗ trợ, service worker và quyền | Kiểm tra từng browser, iOS yêu cầu web app đủ điều kiện trên Home Screen | FCM trên thiết bị hỗ trợ, quyền thông báo từ API 33 | FCM qua APNs, capability, cấu hình ký và quyền |
| Background processing | Tab có thể ngủ, service worker theo sự kiện | Dễ bị đình chỉ hoặc tải lại | Tác vụ bị giới hạn bởi pin, Doze và force-stop | Background push và thời gian chạy do hệ thống quyết định |
| Home Screen Widget | Không cung cấp widget Android/iOS trong browser | PWA/lối tắt không tương đương widget ảnh native | App Widget cơ bản 1.0, Glance tùy thử nghiệm | WidgetKit và SwiftUI từ 1.5 |
| Permission management | Quyền theo origin, hướng dẫn site settings | Có cả cài đặt OS và browser | Runtime permission khi dùng tính năng, xử lý từ chối vĩnh viễn | Usage description, yêu cầu theo ngữ cảnh, liên kết Settings |
| Deep linking | Route HTTPS, back/forward và SPA fallback | HTTPS mở Web nếu không có native đã liên kết | Verified App Links, cấu hình domain và chứng thư ký | Universal Links, Associated Domains và tệp liên kết website |
| HTTPS requirements | localhost có thể được coi là an toàn để thử camera. Tích hợp dùng TLS | HTTP qua IP LAN không phải localhost. Dùng host có cert tin cậy | Không bật cleartext toàn ứng dụng. Chứng chỉ thử chỉ trong debug | Tuân thủ ATS, không bỏ kiểm tra TLS toàn cục |

## Push và hành vi khi đóng ứng dụng

- **FCM trên Flutter** — Đề xuất firebase_messaging cho Android trước. Đăng ký sau khi người dùng đồng ý, cập nhật backend khi token đổi, vô hiệu khi logout, xử lý mở từ terminated và background qua cùng router. Ở foreground ưu tiên tín hiệu socket và inbox, tránh hai banner. Nếu không có Google Play services phù hợp thì dùng inbox và refresh khi mở. [Thiết lập FCM](https://firebase.google.com/docs/cloud-messaging/flutter/client), [quyền Android](https://developer.android.com/develop/ui/views/notifications/notification-permission).
- **APNs** — Cần Apple signing, Push Notifications capability, cấu hình khóa APNs trong Firebase và chế độ nền phù hợp cho remote notification. Chờ APNs token trước các thao tác FCM phụ thuộc. Push nền có thể bị trì hoãn, gộp hoặc không đến. Sau vuốt tắt app iOS phải mở lại để nhận thông điệp nền. Android force-stop từ Settings cũng cần mở lại. Không suy luận force-stop chỉ từ vuốt recent. [Nhận tin Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive), [Apple background updates](https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app).
- **Web Push** — Chỉ xin sau thao tác chủ động. Cần secure context, worker đăng ký đúng scope, khóa VAPID khi dùng FCM Web, quản lý subscription từng trình duyệt. Không đăng ký hai worker cạnh tranh cùng scope. Trên iOS/iPadOS từ 16.4, Web Push dành cho web app thêm vào Home Screen theo [WebKit](https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/). Không mặc định mọi môi trường Web Push đều hỗ trợ Firebase SDK. Thử isSupported và kiểm tra quyền trước khi đề nghị đăng ký. Inbox và đồng bộ khi mở app là đường dự phòng.
- Payload chỉ gồm loại và tham chiếu mờ, không đưa media, email hoặc token truy cập lên màn hình khóa. Push không xác nhận người dùng đã xem. Widget có vòng đời riêng. Xem [prototype](06_FRONTEND_ARCHITECTURE.md).

## Đối chiếu stack

Phiên bản dưới đây là **quan sát** từ metadata công khai của [pub.dev](https://pub.dev/) và [npm registry](https://registry.npmjs.org/) trong buổi kiểm tra, không phải lockfile đã duyệt. Kiểm tra lại trước khi thực hiện M0.

| Nhóm | Căn cứ | Đánh giá và hành động |
|---|---|---|
| Flutter và Material 3 | Flutter 3.50.4 kèm Dart 3.14.4. Material thuộc SDK | Phù hợp cho thiết kế. Kiểm tra cả Chrome và Safari thật, không suy ra từ build mẫu |
| Riverpod, GoRouter, Dio | [flutter_riverpod 3.5.0](https://pub.dev/packages/flutter_riverpod/versions/3.5.0), [go_router 18.2.1](https://pub.dev/packages/go_router/versions/18.2.1) yêu cầu Dart ^3.12, GoRouter cần Flutter từ 3.44. [dio 5.12.0](https://pub.dev/packages/dio/versions/5.12.0) nhận Dart 3 | Đạt giới hạn SDK công bố. Kiểm tra auth redirect, cookie Web, multipart, hủy request và hot restart |
| Camera và gallery | [camera 0.12.2](https://pub.dev/packages/camera), [image_picker 1.2.4](https://pub.dev/packages/image_picker) nêu Android SDK 24+, iOS 13+ | API 36 là platform build, không thay cho minSdk. Đề xuất Android min 24 nếu mọi plugin cho phép. Chốt deployment target iOS theo mức cao nhất của toàn bộ plugin |
| Android build | Template Flutter cục bộ ghi Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20. [Gradle](https://docs.gradle.org/current/userguide/compatibility.html) chạy JDK 25 từ 9.1 | JBR 25 phù hợp Gradle template. Vẫn phải build debug và release để thử AGP, plugin, Kotlin, NDK, SDK 36. Không tự đổi Java hệ thống |
| Widget và push | [home_widget 0.11.0](https://pub.dev/packages/home_widget) yêu cầu Flutter từ 3.38.1, [firebase_messaging 17.2.0](https://pub.dev/packages/firebase_messaging) từ 3.44 | SDK Dart/Flutter đạt, cần xác minh manifest, dịch vụ Google, App Group và entitlement trên thiết bị |
| Socket.IO | [socket_io_client 3.1.6](https://pub.dev/packages/socket_io_client) cho Dart 3, [server 4.8.4](https://registry.npmjs.org/socket.io/4.8.4) | Thử handshake Web và native, transport, auth, proxy upgrade và reconnect trước khi chốt cặp |
| NestJS, TypeScript, Swagger | [Nest core 12.8.0](https://registry.npmjs.org/@nestjs/core/12.8.0) khai báo Node từ 20. [Swagger 12.2.0](https://registry.npmjs.org/@nestjs/swagger/12.2.0) nhận Nest 12 và TypeScript 5.5/6/7 | Node 24.24 đạt. Giữ common/core cùng major, kiểm tra TypeScript, decorators, module ESM và OpenAPI trong cùng một build |
| Prisma và PostgreSQL | Metadata latest cho [CLI 8.0.1](https://registry.npmjs.org/prisma/8.0.1) và client 7.10.1 khác major. [CLI 7.10.1](https://registry.npmjs.org/prisma/7.10.1) và [client 7.10.1](https://registry.npmjs.org/@prisma/client/7.10.1) cùng chấp nhận Node 24 | **Không chọn hai latest độc lập.** Ví dụ cùng 7.10.1 nếu vẫn được hỗ trợ khi triển khai. Đánh giá PostgreSQL 17, driver adapter, ESM và OpenSSL theo [Prisma](https://www.prisma.io/docs/orm/reference/system-requirements). Chưa chọn bản DB |
| Sharp | [Sharp 0.35.6](https://registry.npmjs.org/sharp/0.35.6) khai báo Node từ 20.9 | Đạt Node. Kiểm thử binary cho đúng libc và kiến trúc image, không copy node_modules từ host. [Hướng dẫn Sharp](https://sharp.pixelplumbing.com/install/) |
| n8n | [Metadata 2.50.21](https://registry.npmjs.org/n8n/2.50.21) nhận Node từ 24 | Đề xuất image chính thức ghim phiên bản với runtime riêng. Test các node, chế độ lưu execution và khả năng phục hồi trước nâng cấp |
| Docker, Compose, Caddy | Engine và Compose có sẵn. Caddy và image ứng dụng chưa được xác minh tích hợp | Kiểm tra cấu hình, healthcheck, quyền volume, TLS và socket qua 8080. Giữ Nginx 80. Không cần Redis cho n8n regular mode |
| Git và GitHub | Git 2.53.0 theo báo cáo ban đầu | Có thể quản lý monorepo, quyền remote và CI chưa kiểm thử. Chưa tạo repo |
| iOS | [Flutter iOS](https://docs.flutter.dev/platform-integration/ios/setup) cần môi trường macOS và Xcode | Chặn kiểm chứng build và signing trên Ubuntu. Không chặn thiết kế interface hoặc test logic chung |

Nguồn bổ sung về [camera Web](https://developer.mozilla.org/en-US/docs/Web/API/MediaDevices/getUserMedia) và [deep linking Flutter](https://docs.flutter.dev/ui/navigation/deep-linking). Trước khi chốt công nghệ ở M0 cần giải thử dependency trong dự án sau khi được phép, ghi lockfile, build Web/Android, kiểm tra peer dependency và chạy bài thử tích hợp. Phase này không thay đổi stack.

[↑ Mục lục](INDEX.md)
