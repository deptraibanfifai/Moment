#!/usr/bin/env bash
# Thư viện của infra-common.sh. Không xuất secret, digest hay lỗi thô từ Docker.

infra_volume_digest() {
  local daemon volumes
  daemon="$(docker info -f '{{.ID}}' 2>/dev/null)" && [[ -n "$daemon" ]] ||
    infra_blocked 'Không đọc được định danh Docker Engine.'
  volumes="$(docker volume inspect -f '{{.Name}}|{{.CreatedAt}}|{{.Driver}}|{{.Scope}}' \
    moment_postgres_data moment_n8n_data 2>/dev/null)" ||
    infra_blocked 'Docker không đọc được hai volume dữ liệu.'
  [[ "$volumes" =~ ^moment_postgres_data\|[^|]+\|local\|local$'\n'moment_n8n_data\|[^|]+\|local\|local$ ]] ||
    infra_blocked 'Định danh volume dữ liệu không đầy đủ.'
  {
    printf 'moment-v1\n%s\n%s\n' "$daemon" "$volumes"
    LC_ALL=C grep -E '^(POSTGRES_(USER|DB|PASSWORD)|MOMENT_(DB|MIGRATION)_(USER|PASSWORD)|N8N_ENCRYPTION_KEY)=' "$ENV_FILE" |
      LC_ALL=C sort
  } | sha256sum | cut -d' ' -f1
}

infra_record_volumes() (
  # Công bố tệp đã ghi đủ bằng hard link. ln -T thất bại nếu đích đã tồn tại.
  umask 077
  local tmp
  tmp="$(mktemp "$VOLUME_RECORD.XXXXXX")"
  trap 'unlink -- "$tmp"' EXIT
  printf '%s\n' "$1" > "$tmp"
  ln -T "$tmp" "$VOLUME_RECORD" || infra_blocked 'Không thể tạo dấu volume mới.'
)

infra_check_container() {
  local service="$1" id="${INFRA_IDS[$1]}" destination mounts target file key
  case "$service" in
    postgres) destination=/var/lib/postgresql/data ;;
    n8n) destination=/home/node/.n8n ;;
  esac
  mounts="$(docker inspect -f '{{range .Mounts}}{{.Type}}|{{.Name}}|{{.Destination}}{{println}}{{end}}' "$id" 2>/dev/null)" &&
    grep -Fxq "volume|moment_${service}_data|$destination" <<< "$mounts" ||
    infra_blocked "Không xác nhận được mount dữ liệu $service."
  if [[ "$service" == postgres ]]; then
    # Kể cả khi container cũ đã dừng và chưa có dấu volume.
    local names='^(POSTGRES_(USER|DB)|MOMENT_(DB|MIGRATION)_USER)='
    docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$id" 2>/dev/null |
      grep -E "$names" | LC_ALL=C sort | cmp -s - <(grep -E "$names" "$ENV_FILE" | LC_ALL=C sort) ||
      infra_blocked 'Không xác nhận được DB và tên ba role PostgreSQL.'
  fi
  while read -r target file key; do
    [[ "$target" == "$service" ]] || continue
    if ! docker cp "$id:/run/secrets/$file" - 2>/dev/null | tar -xO 2>/dev/null |
      cmp -s - <(awk -F= -v k="$key" '$1==k {printf "%s",$2}' "$ENV_FILE"); then
      infra_blocked "Không xác nhận được $key khớp container $service. Kiểm tra bản .env gốc."
    fi
  done <<'SECRETS'
postgres admin_password POSTGRES_PASSWORD
postgres app_password MOMENT_DB_PASSWORD
postgres migration_password MOMENT_MIGRATION_PASSWORD
n8n n8n_key N8N_ENCRYPTION_KEY
SECRETS
}

infra_check_live_data() {
  # Kiểm tra cả dữ liệu đang dùng trước khi gắn dấu cho volume cũ hoặc mới.
  if [[ "$1" == postgres ]]; then
    docker exec "${INFRA_IDS[postgres]}" sh -ec '
      check_login() {
        export PGPASSWORD="$(cat "/run/secrets/$1")"
        psql -XAtw -h 127.0.0.1 -U "$2" -d "$3" -c "SELECT 1"
      }
      check_login admin_password "$1" "$4"
      check_login app_password "$2" "$4"
      check_login migration_password "$3" "$4"
    ' sh "$POSTGRES_USER" "$MOMENT_DB_USER" "$MOMENT_MIGRATION_USER" "$POSTGRES_DB" >/dev/null 2>&1 ||
      infra_blocked 'Không xác nhận được ba đăng nhập TCP vào PostgreSQL.'
  else
    docker exec "${INFRA_IDS[n8n]}" node -e '
      const fs = require("fs");
      const config = JSON.parse(fs.readFileSync("/home/node/.n8n/config"));
      if (config.encryptionKey !== fs.readFileSync("/run/secrets/n8n_key","utf8").trim()) process.exit(1)
    ' >/dev/null 2>&1 || infra_blocked 'Không xác nhận được khóa lưu trên volume n8n.'
  fi
}

infra_check_secrets() {
  local mode="${1:-check}" service digest recorded=0
  infra_env_unchanged
  if [[ -e "$VOLUME_RECORD" || -L "$VOLUME_RECORD" ]]; then
    [[ -f "$VOLUME_RECORD" && ! -L "$VOLUME_RECORD" && -O "$VOLUME_RECORD" &&
       "$(stat -c %a "$VOLUME_RECORD")" == 600 ]] || infra_blocked 'Kiểm tra chủ sở hữu và quyền 600 của .env.volumes.'
    recorded=1
  fi
  if (( ! INFRA_EXISTS && ! recorded )) && [[ "$mode" == up ]]; then return 0; fi
  (( DATA_VOLUMES == 2 )) || infra_blocked 'Thiếu volume dữ liệu Moment. Kiểm tra Docker context và bản sao lưu.'
  digest="$(infra_volume_digest)" || infra_blocked 'Không tính được dấu volume.'
  if (( recorded )); then
    printf '%s\n' "$digest" | cmp -s - "$VOLUME_RECORD" ||
      infra_blocked 'Cấu hình, Docker Engine hoặc volume khác bản ghi. Khôi phục đúng bộ dữ liệu và .env.'
  fi
  # A host runtime launcher checks the binding only. Its own query must use moment_app.
  if [[ "$mode" == runtime ]]; then
    (( recorded )) || infra_blocked 'Cần xác minh và ghi dấu volume trước khi cấp cấu hình runtime.'
    return 0
  fi
  for service in postgres n8n; do
    if [[ -z "${INFRA_IDS[$service]:-}" ]]; then
      (( recorded )) && [[ "$mode" == up ]] ||
        infra_blocked "Thiếu container $service hoặc dấu volume tin cậy. Xem hướng dẫn khôi phục."
      continue
    fi
    infra_check_container "$service"
    case "${INFRA_STATES[$service]}" in
      running) infra_check_live_data "$service" ;;
      exited|created) [[ "$mode" != record ]] || infra_blocked "Cần $service đang chạy để xác minh dữ liệu." ;;
      *) infra_blocked "Trạng thái $service chưa ổn định." ;;
    esac
  done
  if [[ "$mode" == record && "$recorded" == 0 ]]; then
    infra_env_unchanged
    infra_record_volumes "$digest"
  fi
}
