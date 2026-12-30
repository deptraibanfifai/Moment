#!/usr/bin/env bash
set +x
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"
ENV_FILE="$ROOT/infra/docker/.env"
VOLUME_RECORD="$ENV_FILE.volumes"
COMPOSE_FILE="$ROOT/infra/docker/compose.dev.yaml"
SERVICES=(postgres backend n8n caddy)
declare -A INFRA_IDS=() INFRA_STATES=()

infra_blocked() {
  printf 'BLOCKED — %s\n' "$*" >&2
  exit 2
}

infra_lock() {
  # Khóa thư mục ổn định, không tạo lockfile trong lần kiểm tra chỉ đọc.
  exec {infra_fd}< "$ROOT/infra/docker"
  flock -n "$infra_fd" || infra_blocked 'Lệnh hạ tầng Moment khác đang chạy hoặc không khóa được thư mục.'
}

infra_env_unchanged() {
  [[ ! -L "$ENV_FILE" && -O "$ENV_FILE" && "$(stat -c %a "$ENV_FILE")" == 600 &&
     "$(sha256sum < "$ENV_FILE")" == "$ENV_DIGEST" ]] || infra_blocked '.env đã thay đổi. Kiểm tra rồi chạy lại.'
}

infra_compose() {
  infra_env_unchanged
  docker compose --project-name moment --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"
}

infra_create_env() (
  umask 077
  set -C
  local line random
  local -a lines=()
  command -v openssl >/dev/null || infra_blocked 'Cần OpenSSL để tạo khóa ngẫu nhiên.'
  [[ "$INFRA_EXISTS" == 0 && ! -e "$VOLUME_RECORD" && ! -L "$VOLUME_RECORD" ]] ||
    infra_blocked 'Đã có tài nguyên hoặc dấu volume. Khôi phục .env gốc để giữ đúng khóa.'
  while IFS= read -r line; do
    if [[ "$line" == *=CHANGE_ME ]]; then
      random="$(openssl rand -hex 32)" || infra_blocked 'Không tạo được khóa. Chưa ghi .env.'
      [[ "$random" =~ ^[a-f0-9]{64}$ ]] || infra_blocked 'Khóa ngẫu nhiên sai định dạng.'
      line="${line%=*}=$random"
    fi
    lines+=("$line")
  done < "$ENV_FILE.example"
  printf '%s\n' "${lines[@]}" > "$ENV_FILE"
)

infra_ownership() {
  local paths id file service state kind name owner logical
  INFRA_EXISTS=0
  DATA_VOLUMES=0
  INFRA_IDS=()
  INFRA_STATES=()
  paths="$(docker ps -a --no-trunc --filter label=com.docker.compose.project=moment \
    --format '{{.ID}}|{{.Label "com.docker.compose.project.config_files"}}|{{.Label "com.docker.compose.service"}}|{{.State}}' 2>/dev/null)" ||
    infra_blocked 'Docker không liệt kê được container.'
  while IFS='|' read -r id file service state; do
    [[ -n "$id" ]] || continue
    [[ "$file" == "$COMPOSE_FILE" && "$service" =~ ^(postgres|backend|n8n|caddy)$ && -z "${INFRA_IDS[$service]:-}" ]] ||
      infra_blocked 'Container moment trùng service, sai nhãn hoặc dùng Compose file khác.'
    INFRA_EXISTS=1
    INFRA_IDS[$service]="$id"
    INFRA_STATES[$service]="$state"
  done <<< "$paths"
  for kind in network volume; do
    paths="$(docker "$kind" ls --format '{{.Name}}|{{.Label "com.docker.compose.project"}}|{{.Label "com.docker.compose.'"$kind"'"}}' 2>/dev/null)" ||
      infra_blocked "Docker không liệt kê được $kind."
    while IFS='|' read -r name owner logical; do
      case "$kind/$name" in
        network/moment_edge|network/moment_data|network/moment_automation|\
        volume/moment_postgres_data|volume/moment_n8n_data|volume/moment_caddy_data|volume/moment_caddy_config)
          [[ "$owner" == moment && "$logical" == "${name#moment_}" ]] ||
            infra_blocked "$kind $name không đúng nhãn Compose của Moment."
          INFRA_EXISTS=1
          if [[ "$logical" == postgres_data || "$logical" == n8n_data ]]; then ((++DATA_VOLUMES)); fi ;;
      esac
    done <<< "$paths"
  done
}

infra_init() {
  infra_lock
  unset COMPOSE_REMOVE_ORPHANS COMPOSE_ENV_FILES COMPOSE_DISABLE_ENV_FILE
  command -v docker >/dev/null && docker compose version >/dev/null 2>&1 &&
    timeout 10 docker info >/dev/null 2>&1 || infra_blocked 'Cần Docker Engine đang chạy và Docker Compose.'
  infra_ownership
  git check-ignore -q -- "$ENV_FILE" && git check-ignore -q -- "$VOLUME_RECORD" ||
    infra_blocked 'Kiểm tra .gitignore cho .env và .env.volumes.'
  [[ ! -L "$ENV_FILE" ]] || infra_blocked '.env không được là symlink.'
  if [[ ! -e "$ENV_FILE" && "${1:-}" == create ]]; then infra_create_env; fi
  [[ -f "$ENV_FILE" && -O "$ENV_FILE" ]] || infra_blocked 'Cần .env cục bộ. Chạy infra-up.sh lần đầu.'
  [[ "$(stat -c %a "$ENV_FILE")" == 600 ]] || infra_blocked 'Cần chmod 600 infra/docker/.env.'
  ENV_DIGEST="$(sha256sum < "$ENV_FILE")"
  # Không source nội dung .env và không để biến trong shell ghi đè cấu hình.
  local line key value
  local -A seen=()
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -n "$line" && "$line" != \#* ]] || continue
    key="${line%%=*}"
    value="${line#*=}"
    [[ "$line" == *=* && "$key" =~ ^[A-Z_0-9]+$ ]] && grep -q "^$key=" "$ENV_FILE.example" ||
      infra_blocked 'Biến không hợp lệ trong .env.'
    [[ -z "${seen[$key]:-}" && "$value" =~ ^[A-Za-z0-9_./-]+$ ]] ||
      infra_blocked "Kiểm tra dòng $key trong .env."
    seen[$key]=1
    unset "$key"
    case "$key" in
      *_PASSWORD|N8N_ENCRYPTION_KEY)
        [[ ${#value} -ge 32 ]] || infra_blocked "Cần giá trị riêng cho $key." ;;
      *_PORT)
        [[ "$value" =~ ^[1-9][0-9]{0,4}$ ]] && ((value < 65536)) ||
          infra_blocked "Cổng sai ở $key."
        printf -v "$key" %s "$value" ;;
      POSTGRES_DB|*_USER)
        [[ "$value" =~ ^[a-z][a-z0-9_]{0,62}$ ]] || infra_blocked "Tên sai ở $key."
        printf -v "$key" %s "$value" ;;
      COMPOSE_PROJECT_NAME) [[ "$value" == moment ]] || infra_blocked 'Project phải là moment.' ;;
      APP_NAME) printf -v "$key" %s "$value" ;;
    esac
  done < "$ENV_FILE"
  while IFS='=' read -r key _; do
    [[ "$key" != [A-Z]* || -n "${seen[$key]:-}" ]] || infra_blocked "Thiếu $key trong .env."
  done < "$ENV_FILE.example"
  [[ "$MOMENT_DB_USER" != "$MOMENT_MIGRATION_USER" && "$MOMENT_DB_USER" != "$POSTGRES_USER" &&
     "$MOMENT_MIGRATION_USER" != "$POSTGRES_USER" && "$POSTGRES_DB" != postgres && "$POSTGRES_DB" != template[01] ]] ||
    infra_blocked 'Dùng DB riêng và ba role khác nhau.'
  infra_compose config --quiet 2>/dev/null || infra_blocked 'Docker Compose config không hợp lệ.'
}

source "$ROOT/scripts/infra-volumes.sh"

infra_ports() {
  local service port active listeners
  local -A ports=([postgres]="$POSTGRES_HOST_PORT" [n8n]="$N8N_PORT" [caddy]="$CADDY_PORT")
  local -A used=()
  for service in postgres n8n caddy; do
    port="${ports[$service]}"
    [[ -z "${used[$port]:-}" ]] || infra_blocked "Trùng cổng $port trong .env."
    used[$port]=1
    active="$(docker ps --filter label=com.docker.compose.project=moment --filter "label=com.docker.compose.service=$service" --format '{{.Ports}}' 2>/dev/null)" ||
      infra_blocked "Docker không kiểm tra được cổng $service."
    [[ "$active" == *"127.0.0.1:$port->"* ]] && continue
    listeners="$(ss -Hltn "sport = :$port")" || infra_blocked "Không kiểm tra được cổng $port bằng ss."
    [[ -z "$listeners" ]] || infra_blocked "Cổng $port đã được dùng bên ngoài $service."
  done
}

infra_urls() {
  printf 'Web http://localhost:%s/\nHealth http://localhost:%s/api/health\nn8n http://localhost:%s/\nPostgreSQL 127.0.0.1:%s\n' \
    "$CADDY_PORT" "$CADDY_PORT" "$N8N_PORT" "$POSTGRES_HOST_PORT"
}
