# 01 · Cấu trúc monorepo

Một thư mục .git tại root, nhánh main. Dùng riêng công cụ chuẩn của Flutter và NestJS, không thêm trình điều phối monorepo. Tệp .nvmrc chọn nhánh Node 24. Cây rút gọn bỏ qua file IDE, dependency, output và chi tiết template nền tảng.

```text
moment/
├── .editorconfig  .gitattributes  .gitignore  .nvmrc
├── README.md
├── frontend/
│   ├── android/  ios/  web/
│   ├── assets/{images,icons,fonts}/
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/app.dart
│   │   ├── core/  shared/
│   │   └── features/bootstrap/bootstrap_screen.dart
│   ├── test/widget_test.dart
│   ├── analysis_options.yaml
│   └── pubspec.yaml  pubspec.lock  README.md
├── backend/
│   ├── src/
│   │   ├── main.ts  app.module.ts
│   │   ├── common/configure-app.ts
│   │   ├── config/app.config.ts  config/app.config.spec.ts
│   │   └── modules/health/
│   │       ├── health.module.ts
│   │       ├── health.controller.ts
│   │       └── health.controller.spec.ts
│   ├── test/health.e2e-spec.ts  test/jest-e2e.json
│   ├── .env.example  .prettierrc  eslint.config.mjs
│   ├── jest.config.json  nest-cli.json
│   ├── tsconfig.json  tsconfig.build.json
│   └── package.json  package-lock.json  README.md
├── automation/
│   ├── workflows/  examples/
│   └── README.md
├── infra/
│   ├── docker/  caddy/
│   └── README.md
├── docs/
│   ├── INDEX.md và tài liệu Phase 01–02
│   ├── database/
│   └── phase-04/
└── scripts/
    ├── check-env.sh
    ├── verify-frontend.sh
    ├── verify-backend.sh
    └── verify-all.sh
```

**Flutter** tổ chức theo feature. Bootstrap là tính năng duy nhất. core dành cho nền tảng kỹ thuật và shared cho thành phần dùng lại sau này. Các thư mục dự trữ có .gitkeep để Git giữ cấu trúc.

**Backend** chạy một Nest application ở standard mode. HealthModule là biên module đầu tiên. Mọi lớp cấu hình môi trường và xử lý HTTP ở đây đều phục vụ kiểm tra khởi động.

**Automation và infra** chỉ có [quy ước n8n](../../automation/README.md), [quy ước hạ tầng](../../infra/README.md) và vị trí dự kiến. Không có file vận hành. [Rà soát thiết kế](DATABASE_REVIEW.md) không sửa schema hay tài liệu database gốc.
