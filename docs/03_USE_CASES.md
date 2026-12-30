# 03 · Ca sử dụng

**Xác nhận** — Khách, thành viên, bạn bè và chủ ảnh dùng cùng ứng dụng. Vai trò người gửi/người nhận phụ thuộc từng ảnh. **Đề xuất** — Tổ chức các bước và trạng thái bên dưới theo [yêu cầu](02_SOFTWARE_REQUIREMENTS.md) và [quy tắc](04_BUSINESS_RULES.md). Mã dạng AUTH 001–002 tương ứng FR-AUTH-001 đến FR-AUTH-002.

## Use Case Overview

```mermaid
flowchart LR
    K[Khách] --> A([Xác thực])
    U[Thành viên] --> F([Quản lý bạn])
    U --> P([Hồ sơ và phiên])
    S[Người gửi] --> C([Chụp và chọn người nhận])
    C --> M([Gửi Moment])
    R[Người nhận] --> H([Mở lịch sử])
    H --> E([Xem và phản hồi])
    R --> W([Mở từ widget])
    W --> E
    M --> N([Phân phối thông báo])
    N --> T[n8n và dịch vụ gửi]
```

## Danh mục hành trình

| Ca và yêu cầu | Tác nhân, điều kiện đầu | Luồng chính và kết quả | Ngoại lệ cần hiển thị |
|---|---|---|---|
| UC-01 · AUTH 001–004, PROFILE 001 | Khách có email | Đăng ký → nhập OTP → đăng nhập → chọn username → Camera Home | Chờ email, mã cũ hoặc trùng tên thì sửa ngay bước tương ứng |
| UC-02 · AUTH 005–009 | Người mất mật khẩu hoặc có nhiều thiết bị | Xin mã → đổi mật khẩu → đăng nhập lại. Từ hồ sơ xem và thu hồi từng phiên | Không tiết lộ tài khoản, phiên bị thu hồi về Login |
| UC-03 · PROFILE 002–008 | Thành viên đang hoạt động | Sửa hồ sơ, ảnh đại diện, quyền riêng tư, thiết bị và theme → lưu → đọc lại | Xung đột thì giữ bản sửa, tải lại dữ liệu gốc |
| UC-04 · FRIEND 001–005, 009–011 | An và Bình chưa là bạn | An tìm Bình → gửi → Bình chấp nhận → cả hai thấy nhau. Bản 1.5 có link/QR | Mời chéo cần xác nhận, có thể từ chối hoặc thu hồi |
| UC-05 · FRIEND 006–008 | Một bên muốn ngừng tương tác | Xác nhận hủy bạn hoặc chặn → mất quyền chéo → dọn cache → có thể bỏ chặn | Mất mạng chưa xác nhận thì ẩn cục bộ, báo chưa hoàn tất |
| UC-06 · MEDIA 001–012, MOMENT 001–006 | Thành viên có bạn | Chụp/chọn → cắt → caption → chốt tập nhận → upload → đăng → xem bài đã gửi | Không có quyền camera dùng picker. Mất phản hồi tra trạng thái. Không hợp lệ thì chọn lại |
| UC-07 · MOMENT 007–013, LIVE 003–005 | Tác giả hoặc người nhận | Mở lịch sử → lọc → mở chi tiết → người nhận thả/gỡ emoji, tác giả xem lượt xem hoặc xóa | Ảnh mất quyền biến mất, không hiện bản cũ. Lịch tháng từ 1.5 |
| UC-08 · LIVE 001–002, 006–007, NOTIFY 001–008 | Thành viên có phiên trên hai máy | Gửi bài → hộp thông báo cập nhật → socket báo thay đổi → mở push → kiểm tra quyền | Máy offline đồng bộ khi trở lại, push bị từ chối vẫn xem lịch sử được |
| UC-09 · WIDGET 001–007 | Đã cài widget trên thiết bị hỗ trợ | Chủ máy bật hiển thị → lấy ảnh gần nhất → chạm mở chi tiết | Hết hạn hay chặn hiện ô trống. Ghim và iOS ở 1.5 |
| UC-10 · AUTH 010 | Chủ tài khoản xác thực lại | Đọc hậu quả → xác nhận → khóa quyền và phiên → bắt đầu xóa dữ liệu | Xác thực sai giữ tài khoản nguyên vẹn, mất phản hồi kiểm tra trạng thái phiên |
| UC-11 · CHAT 001–005, MEM 001–008 | Cặp bạn ở 1.5 | Trả lời riêng từ ảnh, xem hội thoại, streak và album theo thời gian | Thu hồi quyền chặn trích dẫn và nhắc nhở cũ |
| UC-12 · ADV 001–009 | Ý tưởng 2.0, chưa đưa vào demo | Ví dụ đặt lịch → xem lại thời điểm → kiểm tra lại quyền lúc phát hành | Hủy khi quan hệ thay đổi. Chốt các ca còn lại trước khi triển khai backlog |

## Authentication Sequence Diagram · UC-01

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant F as Flutter
    participant A as NestJS
    participant D as PostgreSQL
    participant N as n8n
    U->>F: Nhập email và mật khẩu
    F->>A: Đăng ký qua TLS
    A->>D: Ghi tài khoản chờ và outbox
    A-->>F: Đã nhận yêu cầu
    A->>N: Tham chiếu tác vụ WF-01
    N->>A: Yêu cầu gửi mã nếu hợp lệ
    A-->>U: Gửi mã qua nhà cung cấp email
    U->>F: Nhập OTP
    F->>A: Xác minh thử thách
    alt Mã đúng và chưa dùng
        A->>D: Tiêu thụ mã và kích hoạt
        F->>A: Đăng nhập
        A->>D: Lưu phiên và hash refresh
        A-->>F: Access và refresh theo nền tảng
    else Mã sai hoặc hết hạn
        A-->>F: Lỗi an toàn và thời điểm thử lại
    end
```

Nếu n8n chưa nhận tác vụ, tài khoản vẫn ở trạng thái chờ. Không phát phiên qua email. Xem [WF-01](08_AUTOMATION_ARCHITECTURE.md) về tạo mã khi giao thư.

## Friend Request Sequence Diagram · UC-04

```mermaid
sequenceDiagram
    actor A as An
    participant S as NestJS
    participant D as PostgreSQL
    actor B as Bình
    A->>S: Mời Bình
    S->>D: Khóa cặp và kiểm tra chặn
    alt Chưa có yêu cầu
        S->>D: Lưu lời mời và outbox
        S-->>A: Đang chờ
        B->>S: Lấy lời mời đến
        B->>S: Chấp nhận theo mã lời mời
        S->>D: Kiểm tra lại và tạo quan hệ
        S-->>B: Đã là bạn
    else Đã chờ chiều ngược
        S-->>A: Mở yêu cầu đến để quyết định
    else Không được phép
        S-->>A: Không khả dụng
    end
```

## Upload Moment Sequence Diagram · UC-06

```mermaid
sequenceDiagram
    participant F as Flutter
    participant A as NestJS
    participant S as Sharp và kho private
    participant D as PostgreSQL
    F->>A: Upload với khóa U và vùng cắt
    A->>S: Kiểm tra, xoay, cắt, mã hóa lại
    S-->>A: Hai biến thể đã lưu
    A->>D: Đánh dấu media sẵn sàng
    A-->>F: mediaId
    F->>A: Đăng với khóa P và tập nhận
    A->>D: Kiểm tra media và khóa cặp theo thứ tự
    alt Hợp lệ
        A->>D: Commit bài, lượt nhận, inbox và outbox
        A-->>F: momentId và thời điểm đăng
    else Quan hệ đã thay đổi
        A-->>F: Yêu cầu chọn lại
    end
```

Mất phản hồi ở bước cuối không đồng nghĩa thất bại. Dùng lại P với cùng nội dung để lấy kết quả cũ. Nếu đổi người nhận sau lỗi đã xác định, dùng ý định mới với khóa khác. Xem [đồng bộ realtime](07_BACKEND_ARCHITECTURE.md) và [chuỗi cập nhật widget](06_FRONTEND_ARCHITECTURE.md).

[↑ Mục lục](INDEX.md)
