# 10 · Camera và xử lý ảnh

[CameraPage](../../frontend/lib/features/camera/camera.dart) vào màn hình với ảnh có nhãn mẫu. Nút chụp trong trạng thái này đưa ảnh mẫu sang Editor. Chỉ nút **Bật camera** gọi getUserMedia. Cho phép camera trên localhost hoặc HTTPS. Trình duyệt không được yêu cầu microphone.

1. [media.js](../../frontend/web/media.js) mở video theo facingMode, kiểm tra số nguồn hình và khả năng torch của track. Chỉ hiện nút chuyển camera hoặc đèn khi trình duyệt báo có khả năng. Đóng video, rời màn hình, ẩn tab hoặc rời trang sẽ dừng các track. Số phiên yêu cầu loại bỏ kết quả xin quyền trả về muộn.
2. [Adapter](../../frontend/lib/core/platform_web.dart) kết nối video HTML với Flutter. Lỗi quyền, không tìm thấy camera, bận, môi trường không an toàn hoặc thiếu API có thông báo tương ứng. Có thể chọn từ máy hoặc dùng ảnh mẫu.
3. File picker và kéo thả nhận JPEG, PNG, WebP tĩnh. Kiểm tra loại, chữ ký, tối đa 10 MiB, loại hoạt ảnh APNG/WebP. Giới hạn 20 triệu điểm ảnh được kiểm tra sau khi trình duyệt giải mã. Tránh dùng ảnh nén có kích thước giải nén quá lớn trên máy ít RAM. Tệp lấy từ máy được vẽ lại qua canvas và thu về cạnh dài tối đa 2400 px, avatar 480 px và khung video 1600 px. Hủy URL blob sau khi đọc.
4. [Crop](../../frontend/lib/features/editor/crop.dart) dùng chung hàm paint cho hình xem trước và đầu ra. Giới hạn dịch chuyển trong khung, xoay theo góc 90 độ, lật ngang, zoom 1–3×. PictureRecorder tạo PNG vuông tối đa 1600 px và 10 MiB. Lưới căn chỉ nằm trên preview. Giải phóng codec, picture và ui.Image sau khi dùng.
5. Tổng byte ảnh tự gửi trong một phiên giới hạn 32 MiB. Đó là giới hạn dữ liệu đã mã hóa. RAM thực tế còn có bộ giải mã và image cache. Lịch sử giải mã thumbnail theo kích thước cần thiết. Không tự đồng bộ file, ảnh hay caption sang dịch vụ ngoài.

## Kiểm tra thủ công với phần cứng

Mở demo, kiểm tra đèn camera tắt trước khi bấm nút. Cho phép, chụp và xác minh đèn tắt khi vào Editor. Thử lại với quyền bị chặn, ẩn tab khi đang xem trước, chọn ảnh thay thế. Thử camera trước/sau và đèn trên thiết bị hỗ trợ. Trong lần nghiệm thu này chỉ dùng nguồn video giả lập của Chrome.
