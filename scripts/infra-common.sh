#!/usr/bin/env bash
set +x
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"
ENV_FILE="$ROOT/infra/docker/.env"
COMPOSE_FILE="$ROOT/infra/docker/compose.dev.yaml"
SERVICES=(postgres backend n8n caddy)

infra_blocked() {
  printf 'BLOCKED — %s\n' "$*" >&2
  exit 2
}

infra_compose() {
  docker compose --project-name moment --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"
}

infra_create_env() (
  umask 077
  set -C
  local line random
  local -a lines=()
  command -v openssl >/dev/null || infra_blocked 'Cần OpenSSL để tạo khóa ngẫu nhiên.'
  if docker volume inspect moment_postgres_data >/dev/null 2>&1 ||
     docker volume inspect moment_n8n_data >/dev/null 2>&1; then
    infra_blocked 'Đã có volume. Khôi phục .env gốc để giữ đúng khóa.'
  fi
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
  local paths id file kind name owner
  paths="$(docker ps -a --filter label=com.docker.compose.project=moment --format '{{.ID}}|{{.Label "com.docker.compose.project.config_files"}}')"
  while IFS='|' read -r id file; do
    [[ -z "$id" || "$file" == "$COMPOSE_FILE" ]] || infra_blocked 'Container moment thiếu nhãn hoặc dùng Compose file khác.'
  done <<< "$paths"
  for kind in network volume; do
    paths="$(docker "$kind" ls --format '{{.Name}} {{.Label "com.docker.compose.project"}}')"
    while read -r name owner; do
      case "$name" in
        moment_edge|moment_data|moment_automation|moment_postgres_data|moment_n8n_data|moment_caddy_data|moment_caddy_config)
          [[ "$owner" == moment ]] || infra_blocked "$kind $name không thuộc project moment." ;;
      esac
    done <<< "$paths"
  done
}

infra_init() {
  unset COMPOSE_REMOVE_ORPHANS
  command -v docker >/dev/null && docker compose version >/dev/null &&
    timeout 10 docker info >/dev/null 2>&1 || infra_blocked 'Cần Docker Engine đang chạy và Docker Compose.'
  infra_ownership
  git check-ignore -q -- infra/docker/.env || infra_blocked 'Kiểm tra .gitignore cho infra/docker/.env.'
  [[ ! -L "$ENV_FILE" ]] || infra_blocked '.env không được là symlink.'
  if [[ ! -e "$ENV_FILE" && "${1:-}" == create ]]; then infra_create_env; fi
  [[ -f "$ENV_FILE" && -O "$ENV_FILE" ]] || infra_blocked 'Cần .env cục bộ. Chạy infra-up.sh lần đầu.'
  [[ "$(stat -c %a "$ENV_FILE")" == 600 ]] || infra_blocked 'Cần chmod 600 infra/docker/.env.'
  # Không source nội dung .env và không để biến trong shell ghi đè cấu hình.
  local key value
  local -A seen=()
  while IFS='=' read -r key value || [[ -n "$key" ]]; do
    [[ -n "$key" && "$key" != \#* ]] || continue
    [[ "$key" =~ ^[A-Z_0-9]+$ ]] && grep -q "^$key=" "$ENV_FILE.example" ||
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
  infra_compose config --quiet
}

# Compose không tự đồng bộ mật khẩu DB và khóa n8n đã lưu khi đổi .env.
infra_check_secrets() {
  local service id target file key
  for service in postgres n8n; do
    id="$(infra_compose ps --all --quiet "$service")"
    [[ -n "$id" ]] || continue
    while read -r target file key; do
      [[ "$target" == "$service" ]] || continue
      if ! docker cp "$id:/run/secrets/$file" - | tar -xO |
        cmp -s - <(awk -F= -v k="$key" '$1==k {printf "%s",$2}' "$ENV_FILE"); then
        infra_blocked "Không xác nhận được $key khớp container $service. Kiểm tra bản .env gốc trước khi tiếp tục."
      fi
    done <<'SECRETS'
postgres admin_password POSTGRES_PASSWORD
postgres app_password MOMENT_DB_PASSWORD
postgres migration_password MOMENT_MIGRATION_PASSWORD
n8n n8n_key N8N_ENCRYPTION_KEY
SECRETS
  done
}

infra_ports() {
  local service port active listeners
  local -A ports=([postgres]="$POSTGRES_HOST_PORT" [n8n]="$N8N_PORT" [caddy]="$CADDY_PORT")
  local -A used=()
  for service in postgres n8n caddy; do
    port="${ports[$service]}"
    [[ -z "${used[$port]:-}" ]] || infra_blocked "Trùng cổng $port trong .env."
    used[$port]=1
    active="$(docker ps --filter label=com.docker.compose.project=moment --filter "label=com.docker.compose.service=$service" --format '{{.Ports}}')"
    [[ "$active" == *"127.0.0.1:$port->"* ]] && continue
    listeners="$(ss -Hltn "sport = :$port")" || infra_blocked "Không kiểm tra được cổng $port bằng ss."
    [[ -z "$listeners" ]] || infra_blocked "Cổng $port đã được dùng bên ngoài $service."
  done
}

infra_urls() {
  printf 'Web http://localhost:%s/\nHealth http://localhost:%s/api/health\nn8n http://localhost:%s/\nPostgreSQL 127.0.0.1:%s\n' \
    "$CADDY_PORT" "$CADDY_PORT" "$N8N_PORT" "$POSTGRES_HOST_PORT"
}
