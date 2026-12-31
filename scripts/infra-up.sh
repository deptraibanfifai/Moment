#!/usr/bin/env bash
# verify-infra.sh cũng gọi infra_up khi đã giữ khóa của project.
infra_up() (
  infra_ownership
  infra_check_secrets up
  infra_ports
  python3 "$ROOT/scripts/infra-web.py"

  # Không đổi manifest của image đang chạy chỉ vì BuildKit tạo attestation mới.
  image="$(infra_compose config --images backend 2>/dev/null)" && [[ -n "$image" ]] ||
    infra_blocked 'Docker không xác định được tên image backend.'
  inputs="$(
    cd backend || exit 1
    { sha256sum Dockerfile .dockerignore package*.json nest-cli.json tsconfig*.json prisma.config.ts prisma/schema.prisma || exit 1
      find src -path src/generated/prisma -prune -o -type f -name '*.ts' ! -name '*.spec.ts' -print0 |
        LC_ALL=C sort -z | xargs -0 -r sha256sum
    } | sha256sum | cut -d' ' -f1
  )"
  image_id="$(docker image ls --no-trunc --quiet "$image" 2>/dev/null)" || infra_blocked 'Docker không liệt kê được image backend.'
  label=''
  if [[ -n "$image_id" ]]; then
    label="$(docker image inspect -f '{{index .Config.Labels "io.moment.build-inputs"}}' "$image" 2>/dev/null)" ||
      infra_blocked 'Docker không đọc được image backend.'
  fi
  if [[ "$label" != "$inputs" ]]; then
    infra_compose build --build-arg "BUILD_INPUTS=$inputs" backend
  fi

  # Build có thể mất nhiều thời gian. Kiểm tra lại ngay trước khi áp dụng.
  infra_ownership
  infra_check_secrets up
  web_id="$(stat -c '%d:%i' frontend/build/web)"
  if [[ "${INFRA_STATES[caddy]:-}" == running ]]; then
    mounted="$(docker exec "${INFRA_IDS[caddy]}" stat -c '%d:%i' /srv 2>/dev/null)" &&
      [[ "$mounted" =~ ^[0-9]+:[0-9]+$ ]] ||
      infra_blocked 'Không kiểm tra được bind mount Caddy.'
    if [[ "$mounted" != "$web_id" ]]; then
      # Thư mục từng bị thay từ ngoài script, chỉ gắn lại Caddy.
      infra_compose up -d --no-deps --force-recreate --no-build caddy
    fi
  fi
  infra_compose up -d --no-build --wait --wait-timeout 180
  infra_ownership
  infra_check_secrets record
  [[ "$(docker exec "${INFRA_IDS[caddy]}" stat -c '%d:%i' /srv 2>/dev/null)" == "$web_id" ]] ||
    infra_blocked 'Caddy chưa đọc đúng thư mục Web.'
  infra_urls
)

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"
  infra_init create
  infra_up
fi
