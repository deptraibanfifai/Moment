#!/usr/bin/env bash
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"
infra_init create
infra_check_secrets
infra_ports

web=frontend/build/web
if [[ ! -s "$web/index.html" || ! -s "$web/main.dart.js" || ! -s "$web/flutter_bootstrap.js" ||
      -n "$(find frontend/{lib,assets,web,pubspec.yaml,pubspec.lock} -type f -newer "$web/main.dart.js" -print -quit)" ]]; then
  if ! command -v flutter >/dev/null; then export PATH="$HOME/development/flutter/bin:$PATH"; fi
  command -v flutter >/dev/null || infra_blocked 'Cần Flutter để build Web.'
  (cd frontend && flutter pub get --enforce-lockfile && flutter build web --no-pub)
fi
# Không đổi manifest của image đang chạy chỉ vì BuildKit tạo attestation mới.
image="$(infra_compose config --images backend)"
inputs="$(
  cd backend
  { sha256sum Dockerfile .dockerignore package*.json nest-cli.json tsconfig*.json
    find src -type f -name '*.ts' ! -name '*.spec.ts' -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum
  } | sha256sum | cut -d' ' -f1
)"
if [[ "$(docker image inspect -f '{{index .Config.Labels "io.moment.build-inputs"}}' "$image" 2>/dev/null || true)" != "$inputs" ]]; then
  infra_compose build --build-arg "BUILD_INPUTS=$inputs" backend
fi
infra_compose up -d --no-build --wait --wait-timeout 180
infra_urls
