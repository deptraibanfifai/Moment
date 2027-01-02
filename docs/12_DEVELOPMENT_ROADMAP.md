# 12 · Lộ trình một sinh viên

**Phạm vi xác nhận** — Ba phiên bản, không triển khai trong Phase 02. **Đề xuất** — Làm từng luồng dọc có giao diện, API, kiểm tra lưu trữ và kiểm thử. Chỉ bắt đầu sau khi chốt nghiệp vụ, thiết kế dữ liệu ở Phase 03 và được giao triển khai. Số module là tên nhóm, không bắt buộc thứ tự số học.

## Chọn phạm vi theo thời gian

> **Cập nhật Phase 06.1.3 (31/12/2026) — Chiến lược Flutter Web-First chính thức:**
> Chủ dự án chốt giữ Flutter/Dart nhưng **ưu tiên phát triển Web trước** cho Version 1.0 (Desktop Web, Mobile Web, Tablet Web, Responsive Design, PWA khi hỗ trợ, Camera trình duyệt, Gallery upload, Realtime, Web Notification khi được hỗ trợ). Android Application, Android Home Screen Widget và tích hợp native chuyển sang **Version 1.5**; iOS Application và WidgetKit sang **Version 2.0**. Lịch sử mốc ban đầu được giữ nguyên bên dưới để đối chiếu.

| Mốc | Kết quả cho người dùng | Hoãn hoặc giới hạn |
|---|---|---|
| Demo C đề xuất | Web responsive, xác minh email qua n8n, hồ sơ nhỏ, bạn bè có chặn, camera và picker, caption, gửi đúng người, lịch sử, xóa và reaction qua REST | Dùng dữ liệu thử. Chưa mở cho người dùng thật. Chưa hứa push, realtime, widget hoàn chỉnh, khôi phục và xóa tài khoản tự phục vụ |
| 1.0 · Web-First MVP (cập nhật Phase 06.1.3) | C cộng toàn bộ A của M0–M6 và M8 cho **Desktop Web, Mobile Web, Tablet Web** (Responsive, PWA khi hỗ trợ, camera trình duyệt, gallery upload, realtime Socket.IO, Web Push/notification khi hỗ trợ, n8n). Chưa yêu cầu Android app hay widget ở 1.0 | Giữ nguyên mã nguồn Android/iOS trong monorepo nhưng hoãn build/kiểm thử Android app và Home Screen Widget sang 1.5 |
| 1.5 · Android & Mở rộng | Android Application, Android Home Screen Widget (M9), Android Native Integration, M7 chat và push tin nhắn, M10 streak và memories, QR/link M3, lịch M5 | Chưa bao gồm iOS app và WidgetKit (chuyển sang 2.0) |
| 2.0 · iOS & Backlog | iOS Application, iOS Widget (WidgetKit), native features nâng cao, cùng các thử nghiệm M11 (video, hẹn giờ, Time Capsule, xem một lần, vị trí, thời tiết, đa ngôn ngữ, AI nếu phù hợp) | Cần macOS, Xcode và thiết bị thật cho iOS. Chọn từng thử nghiệm theo giá trị học tập |

Nếu thời gian chỉ đủ một học kỳ khoảng 14–16 tuần, nên chọn demo C, giữ nguyên kiểm tra quyền và bảo vệ token. Đề xuất làm prototype Android sớm nếu có thiết bị vì widget là điểm khác biệt và chứa rủi ro cao. Không gọi bản C là đã hoàn tất 1.0. Nếu hạn gấp hơn, giảm trang trí, bộ lọc và số nền tảng demo trước khi cắt an toàn dữ liệu.

## Ngân sách thời gian đề xuất

Giả định 2–3 giờ/ngày, 6 ngày/tuần, tương đương 12–18 giờ/tuần. Khoảng dưới dùng số giờ ít nhất với nhịp nhanh, khoảng trên dùng số giờ nhiều nhất với nhịp chậm. Bảng chưa gồm dự phòng. C là phần con của 1.0, không cộng hai cột.

| Nhóm | Demo C, giờ | Toàn bộ 1.0, giờ |
|---|---:|---:|
| M0 | 16–22 | 18–26 |
| M1 | 22–30 | 36–50 |
| M2 | 7–10 | 14–22 |
| M3 | 18–24 | 22–32 |
| M4 | 18–25 | 28–40 |
| M5 | 22–30 | 32–46 |
| M6 | 6–9 | 24–36 |
| M8 | 0 | 22–34 |
| M9 | 0 | 20–32 |
| **Tổng** | **109–150** | **216–318** |

- Cộng 20% cho tích hợp, sửa lỗi và tài liệu, demo C khoảng **131–180 giờ, 8–15 tuần**. Nếu làm kèm prototype M9, cộng 6–9 giờ từ ngân sách M9.
- Bản 1.0 khoảng **260–382 giờ, 15–32 tuần** sau dự phòng. Ở nhịp giữa 15 giờ/tuần và khoảng 320 giờ, dự tính 21–22 tuần. Không cộng thêm lần nữa thời gian prototype.
- 1.5 ngoài M7 và M10 cần thêm M3 QR/link 8–12 giờ, M5 Calendar 8–14 giờ, M9 nâng cao và iOS 26–44 giờ. Tổng tăng 100–162 giờ trước dự phòng nếu đã có môi trường Apple. Chưa tính thời gian mua/mượn máy hoặc xử lý quyền ký.
- 2.0 ước tính 20–50 giờ cho **một thử nghiệm**, chưa đủ căn cứ ước tính trọn bản. Nên cập nhật kế hoạch theo giờ thực sau mỗi hai module.

## Trình tự tích hợp

1. M0 → thử nhanh M9 bằng ảnh giả nếu có launcher → M1 xác minh email với WF-01 và WF-10.
2. M2 tối thiểu → M3 → M4 → M5 → phần REST của M6. Demo bằng ba tài khoản và ngắt mạng sau commit.
3. Hoàn thiện M1–M5 theo A, WF-02 và WF-08. Nối avatar sau M4, xem lượt đã mở sau M6, cài đặt thông báo sau M8. Các phần nối sau không chặn phần cốt lõi của module trước.
4. M6 realtime → M8 với WF-03–05 → M9 tích hợp → hồi quy [tiêu chí 1.0](11_TESTING_STRATEGY.md).
5. Sau 1.0 mới làm M7, M10 và các phần V theo nhu cầu. M11 sau đánh giá riêng.

## Kế hoạch chi tiết

Mọi đường dẫn và commit bên dưới là dự kiến, chưa tạo tệp nguồn hay commit. Mã TC tham chiếu [bộ kiểm thử](11_TESTING_STRATEGY.md).

### M0 · Project Foundation · 18–26 giờ

**Mục tiêu** — Chạy được lát cắt đầu tiên từ màn hình trạng thái đến API và kiểm tra kết nối DB.

- **Điều kiện và phụ thuộc** — Sau khi chủ dự án cho phép triển khai, duyệt đầu vào Phase 03. [Môi trường](ENVIRONMENT_SETUP.md) hoạt động.
- **Chức năng** — Tổ chức monorepo, biến môi trường, dependency, lint, theme, router, thành phần dùng chung, log, filter, health và OpenAPI.
- **Kiến thức và công nghệ** — Flutter Material 3, Riverpod, GoRouter, Dio, Nest DI, Prisma, PostgreSQL, Docker Compose và proxy Caddy trên 8080. Học build theo môi trường và kiểm tra dependency.
- **Tệp dự kiến** — `frontend/lib/app/router.dart`, `frontend/lib/app/theme.dart`, `backend/src/app.module.ts`, `backend/src/common/http.filter.ts`, `infra/compose.yaml`, `infra/Caddyfile`, `README.md`.
- **Kiểm thử và hoàn thành** — TC-01–02. Trình duyệt nhận trạng thái API, lỗi có requestId, build Web và Android thử được khi có toolchain.
- **Commit gợi ý** — `chore: establish Flutter and NestJS foundation`.

### M1 · Authentication · 36–50 giờ

**Mục tiêu** — Tạo tài khoản xác minh được và một phiên an toàn.

- **Điều kiện và phụ thuộc** — M0, chốt nhà cung cấp email hoặc sandbox và hợp đồng n8n.
- **Chức năng** — Đăng ký, OTP, login, refresh, logout, WF-01/10 trước. Sau đó WF-02, reset, đa thiết bị, revoke và xóa tài khoản. Mở rộng dọn nội dung khi thêm M5.
- **Kiến thức và công nghệ** — Hash, TTL, JWT, secure store, cookie, CSRF, transaction outbox, n8n webhook và adapter email.
- **Tệp dự kiến** — `frontend/lib/features/auth/application/session_controller.dart`, `backend/src/modules/auth/auth.service.ts`, `backend/src/modules/jobs/outbox.worker.ts`, `automation/specs/email.md`.
- **Kiểm thử và hoàn thành** — TC-03–06, 20, 22. Xác minh hai phiên, replay mã và n8n lỗi. Xóa khóa ngay mọi tuyến đã có.
- **Commit gợi ý** — `feat(auth): verify email and manage device sessions`.

### M2 · User Profile · 14–22 giờ

**Mục tiêu** — Cho người dùng nhận diện đúng nhau và tự kiểm soát hồ sơ.

- **Điều kiện và phụ thuộc** — M1, M0. Avatar nối M4, quản lý thông báo nối M8.
- **Chức năng** — Username, tên và theme trước. Thêm avatar, bio, privacy, thiết bị, cài đặt thông báo trong lượt tích hợp.
- **Kiến thức và công nghệ** — Dart validation, xung đột đồng thời với Prisma, Riverpod form và tải ảnh riêng.
- **Tệp dự kiến** — `frontend/lib/features/profile/presentation/edit_profile.dart`, `backend/src/modules/profiles/profile.service.ts`.
- **Kiểm thử và hoàn thành** — TC-02, 07, 19. Hai người tranh cùng tên cho một kết quả, tùy chọn lưu đúng phạm vi.
- **Commit gợi ý** — `feat(profile): add unique handles and privacy controls`.

### M3 · Friend Management · 22–32 giờ

**Mục tiêu** — Thiết lập quan hệ tin cậy hai chiều.

- **Điều kiện và phụ thuộc** — M1–2 cơ bản, quyết định về mời chéo và thu hồi.
- **Chức năng** — Tìm chính xác, gửi, nhận, từ chối, thu hồi, danh sách, hủy, chặn và bỏ chặn. QR và link để lượt 1.5.
- **Kiến thức và công nghệ** — Máy trạng thái, transaction cạnh tranh, Nest policy, pagination, Riverpod invalidation.
- **Tệp dự kiến** — `frontend/lib/features/friends/presentation/requests.dart`, `backend/src/modules/friends/friendship.policy.ts`, `backend/test/friends.e2e-spec.ts`.
- **Kiểm thử và hoàn thành** — TC-08–10. Một quan hệ mỗi cặp. Thử lại TC-10 khi có M5 và M9.
- **Commit gợi ý** — `feat(friends): enforce mutual friendship and blocking`.

### M4 · Camera & Media · 28–40 giờ

**Mục tiêu** — Từ camera hoặc gallery tới ảnh chuẩn hóa trong kho private.

- **Điều kiện và phụ thuộc** — M0–1, chốt loại file, có thiết bị để kiểm camera native.
- **Chức năng** — Preview, crop, upload, orientation, giới hạn, Sharp, thumbnail, retry. Thêm đổi lens, flash, hủy và WF-08.
- **Kiến thức và công nghệ** — Camera lifecycle, File API, Dio multipart, Sharp, giới hạn bộ nhớ, StoragePort và dọn an toàn.
- **Tệp dự kiến** — `frontend/lib/features/camera/application/capture_controller.dart`, `backend/src/modules/media/media.service.ts`, `backend/src/infrastructure/storage/local.storage.ts`.
- **Kiểm thử và hoàn thành** — TC-11–13. So sánh preview và output, mô phỏng lỗi đĩa và tệp tạm sau hủy.
- **Commit gợi ý** — `feat(media): process square photos in private storage`.

### M5 · Moment · 32–46 giờ

**Mục tiêu** — Chia sẻ và xem lại ảnh có kiểm tra quyền đầu cuối.

- **Điều kiện và phụ thuộc** — M1–4 cơ bản, policy tập nhận đã duyệt.
- **Chức năng** — Đăng, caption, emoji, chọn một/nhiều/tất cả, lịch sử, chi tiết, xóa. Sau đó màu nền/chữ, bộ lọc, xem viewers với M6. Calendar thuộc 1.5.
- **Kiến thức và công nghệ** — Transaction đa đối tượng, idempotency, cursor, múi giờ, Flutter danh sách ảnh hiệu quả.
- **Tệp dự kiến** — `frontend/lib/features/moments/application/send_controller.dart`, `frontend/lib/features/moments/presentation/history.dart`, `backend/src/modules/moments/publish.service.ts`.
- **Kiểm thử và hoàn thành** — TC-10, 13–16. Chứng minh An gửi riêng Bình và Chi không đọc được. Thử rollback, xóa và tải trang.
- **Commit gợi ý** — `feat(moments): publish private photos to selected friends`.

### M6 · Realtime & Reaction · 24–36 giờ

**Mục tiêu** — Phản hồi và hội tụ giữa hai phiên.

- **Điều kiện và phụ thuộc** — M1, M3, M5. Đăng ký socket sau khi chính sách revoke hoạt động.
- **Chức năng** — Reaction qua REST trước. Thêm lượt xem, gateway, auth socket, thông báo thay đổi, dedup, reconnect và REST sync.
- **Kiến thức và công nghệ** — Socket.IO, Dart client, version, cursor có thứ tự commit, backoff và test mất kết nối.
- **Tệp dự kiến** — `frontend/lib/features/realtime/application/sync_controller.dart`, `backend/src/modules/realtime/events.gateway.ts`, `backend/src/modules/interactions/reaction.service.ts`.
- **Kiểm thử và hoàn thành** — TC-15–18. Không lặp reaction, không hồi sinh nội dung cũ, reconnect hội tụ sau đồng bộ.
- **Commit gợi ý** — `feat(realtime): synchronize reactions and private updates`.

### M7 · Chat · 28–44 giờ

**Mục tiêu** — Mở hội thoại riêng gắn với ảnh, từ 1.5.

- **Điều kiện và phụ thuộc** — M3, M5, M6 và M8 của 1.0.
- **Chức năng** — Trả lời, tin nhắn văn bản, tham chiếu ảnh, trạng thái đọc, lịch sử và push tin nhắn.
- **Kiến thức và công nghệ** — Phân quyền hội thoại, cursor đọc, Socket.IO, Flutter danh sách đảo chiều và notification adapter.
- **Tệp dự kiến** — `frontend/lib/features/chat/presentation/thread.dart`, `backend/src/modules/chat/chat.service.ts`.
- **Kiểm thử và hoàn thành** — Hai tài khoản trò chuyện, reconnect không nhân đôi, xóa ảnh làm mất trích dẫn, chặn ngắt quyền.
- **Commit gợi ý** — `feat(chat): add private replies and read state`.

### M8 · Notifications · 22–34 giờ

**Mục tiêu** — Báo đúng người trên kênh được phép.

- **Điều kiện và phụ thuộc** — M1–3, M5–6, worker và WF-10. M7 chỉ cần khi bổ sung thông báo chat.
- **Chức năng** — Inbox đề xuất, cài đặt, Device Token, deep link, WF-03–05, FCM Android. Kiểm chứng Web Push theo browser, APNs sau macOS.
- **Kiến thức và công nghệ** — FCM, web service worker, provider receipt, n8n HTTP Request, push lifecycle.
- **Tệp dự kiến** — `frontend/lib/features/notifications/application/push_controller.dart`, `backend/src/modules/notifications/delivery.service.ts`, `automation/specs/notifications.md`.
- **Kiểm thử và hoàn thành** — TC-18–22. Tắt push đúng thiết bị, link cũ không lộ ảnh, thử provider giả và một Android thật trước khi chốt push.
- **Commit gợi ý** — `feat(notifications): deliver authorized event alerts`.

### M9 · Home Screen Widget · 20–32 giờ

**Mục tiêu** — Đưa ảnh gần nhất lên Android Home Screen có kiểm soát.

- **Điều kiện và phụ thuộc** — Prototype sau M0 cần launcher. Bản tích hợp cần M1, M4–6, bổ sung tín hiệu nền sau M8.
- **Chức năng** — Thử cache giả sớm, sau đó bật/tắt, đồng bộ ảnh thật, xóa cache, deep link và ô trống. Nhiều kích thước, ghim và iOS thuộc 1.5.
- **Kiến thức và công nghệ** — home_widget, Kotlin App Widget, đánh giá Glance, shared storage, hạn chế background. Học SwiftUI ở lượt sau.
- **Tệp dự kiến** — `frontend/android/app/src/main/kotlin/.../MomentWidget.kt`, `frontend/lib/features/widget_settings/widget_bridge.dart`, `frontend/ios/MomentWidget/Widget.swift (1.5)`.
- **Kiểm thử và hoàn thành** — TC-23–24 và [prototype](06_FRONTEND_ARCHITECTURE.md). Không nhầm tài khoản, đo độ trễ cả khi không cập nhật. Có bằng chứng launcher.
- **Commit gợi ý** — `feat(widget): show the latest permitted Android thumbnail`.

### M10 · Streak & Memories · 30–48 giờ

**Mục tiêu** — Tạo kỷ niệm theo ngày của từng cặp bạn, từ 1.5.

- **Điều kiện và phụ thuộc** — M3, M5, M6, M8, quyết định múi giờ và đồng ý nhắc.
- **Chức năng** — Streak hai chiều, reset, lịch sử, nhắc, album và thống kê, ngày này năm trước, WF-06–07.
- **Kiến thức và công nghệ** — Lịch IANA, tính lại tác vụ, Schedule Trigger n8n, truy vấn tổng hợp Prisma có kiểm quyền.
- **Tệp dự kiến** — `backend/src/modules/memories/streak.service.ts`, `frontend/lib/features/memories/presentation/album.dart`, `automation/specs/memories.md`.
- **Kiểm thử và hoàn thành** — Đồng hồ giả qua nửa đêm, DST, 29/2, quét lặp và chặn. Không tạo album chứa ảnh đã mất quyền.
- **Commit gợi ý** — `feat(memories): build consent-aware streaks and recaps`.

### M11 · Advanced Features · 20–50 giờ cho mỗi thử nghiệm đã chọn

**Mục tiêu** — Đánh giá từng thử nghiệm độc lập của backlog 2.0.

- **Điều kiện và phụ thuộc** — 1.0 ổn định, đánh giá dung lượng, quyền riêng tư, ngân sách và đồng ý cho từng tính năng.
- **Chức năng** — Chọn một nhánh mỗi lần. Hẹn giờ và WF-09, Time Capsule, xem một lần, video ngắn, recap, caption thời tiết/vị trí, đa ngôn ngữ, AI tùy chọn.
- **Kiến thức và công nghệ** — Lập lịch bền vững, FFmpeg và quota, localization Flutter, quản lý consent và hạn mức chi phí.
- **Tệp dự kiến** — `docs/experiments/scheduling.md`, `backend/src/modules/scheduling/publish_due.service.ts`, `automation/specs/scheduled.md`, `frontend/lib/l10n/app_vi.arb`.
- **Kiểm thử và hoàn thành** — Ví dụ nhánh hẹn giờ phải vượt thử hủy đồng thời, lệch giờ, chạy lặp và thu hồi quyền. Mỗi nhánh cần bộ test và duyệt riêng.
- **Commit gợi ý** — `feat(scheduling): publish due moments after access checks`.

[↑ Mục lục](INDEX.md)
