# 06 · Kiểm tra Git trước commit đầu tiên

Cả dự án dùng chung một repository ở root, nhánh main. Frontend và backend là thư mục bình thường. Không chạy git init bên trong chúng. Chưa có commit hoặc remote.

## Phân biệt tệp dự án và tệp cục bộ

| Giữ trong Git | Để ngoài Git |
|---|---|
| Mã nguồn, test, script, README và docs | node_modules, dist, build, .dart_tool, coverage, log, cache Gradle |
| .nvmrc, .editorconfig, .gitattributes, .gitignore, cấu hình lint, TypeScript và Flutter | Thiết lập IDE cá nhân, Android local.properties, thư mục Xcode phát sinh |
| package.json, package-lock.json, pubspec.yaml, pubspec.lock | .env thật, khóa, chứng chỉ, keystore, webhook và credential |
| .env.example với mặc định công khai | Ảnh tải lên, dữ liệu PostgreSQL, bản dump, dữ liệu chạy n8n |
| gradlew, gradlew.bat, gradle-wrapper.jar và gradle-wrapper.properties | APK, tệp ký phát hành và bản build Web |

[.gitignore](../../.gitignore) và các tệp ignore của Flutter lọc đường dẫn chưa được theo dõi. Chúng không tự loại bỏ tệp đã nằm trong Git. Luôn đọc danh sách trước khi thêm. [.gitattributes](../../.gitattributes) chuẩn hóa LF cho văn bản, CRLF cho .bat và giữ nguyên tệp nhị phân. [.editorconfig](../../.editorconfig) đặt UTF-8, xuống dòng cuối file và mặc định thụt hai dấu cách. Trình định dạng của từng ngôn ngữ có thể áp quy tắc riêng.

## Tự kiểm tra

```bash
cd ~/Projects/moment
git rev-parse --show-toplevel
git branch --show-current
find . -name .git -print
git status --short --branch --untracked-files=all
git ls-files --others --exclude-standard
git check-ignore -v backend/.env backend/node_modules frontend/android/local.properties frontend/build/web/index.html
git diff --check
git diff --cached --check
git remote -v
```

Kỳ vọng chỉ thấy `./.git`. Dòng `??` là tệp chưa được đưa vào vùng chờ commit. `git check-ignore -v` cho biết quy tắc khớp. Muốn kiểm tra riêng một tệp, dùng `git check-ignore -q frontend/pubspec.lock`. Với tệp chưa được theo dõi, mã 1 cho biết tệp không bị bỏ qua, mã 0 cho biết bị bỏ qua.

`git diff --check` chỉ kiểm tra thay đổi chưa stage trên tệp được theo dõi. `git diff --cached --check` kiểm tra phần đã stage. Cả hai có thể trống ở repo mới. Vì thế phải đọc cả danh sách untracked, đặc biệt các tệp .env, ảnh, credential và khóa cá nhân. Khi tự chuẩn bị commit, xem cả `git diff --cached --stat` và `git diff --cached` trước khi xác nhận.

Gợi ý thông điệp cho lần commit đầu sau khi bạn duyệt nội dung.

```text
chore: initialize Moment monorepo with Flutter and NestJS health API
```
