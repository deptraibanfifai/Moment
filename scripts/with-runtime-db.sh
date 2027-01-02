#!/usr/bin/env bash
# Host-only launcher. Never source or export the complete Compose environment.
set +x
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"

case "${1:-}" in
  check) command=(node dist/infrastructure/database/check.js) ;;
  seed) command=(node dist/infrastructure/database/seed.js) ;;
  dev) command=(nest start --watch) ;;
  *) infra_blocked 'Chọn check, seed hoặc dev.' ;;
esac

unset POSTGRES_PASSWORD MOMENT_MIGRATION_PASSWORD N8N_ENCRYPTION_KEY \
  DATABASE_URL MIGRATION_DATABASE_URL SHADOW_DATABASE_URL PGPASSWORD PGUSER PGOPTIONS
if [[ ! -v MOMENT_DB_PASSWORD && ! -v MOMENT_DB_PASSWORD_FILE ]]; then
  infra_init
  infra_check_secrets runtime
  [[ "$POSTGRES_DB" == moment && "$MOMENT_DB_USER" == moment_app ]] ||
    infra_blocked 'Cần database moment và role moment_app.'
  MOMENT_DB_PASSWORD="$(awk -F= '$1=="MOMENT_DB_PASSWORD" {print $2}' "$ENV_FILE")"
  infra_env_unchanged
  export MOMENT_DB_PASSWORD MOMENT_DB_USER
  export MOMENT_DB_HOST=127.0.0.1 MOMENT_DB_PORT="$POSTGRES_HOST_PORT" MOMENT_DB_NAME="$POSTGRES_DB"
  # Do not hold the Compose lock while the dev server is running.
  exec {infra_fd}<&-
fi
cd "$ROOT/backend"
exec "${command[@]}"
