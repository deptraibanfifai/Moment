#!/usr/bin/env bash
# Host-only launcher for Prisma CLI migration commands using moment_migrator.
# Never exposes admin or runtime passwords, never prints connection strings.
set +x
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"

unset POSTGRES_PASSWORD MOMENT_DB_PASSWORD N8N_ENCRYPTION_KEY \
  DATABASE_URL PGPASSWORD PGUSER PGOPTIONS

infra_init
infra_check_secrets all

[[ "$POSTGRES_DB" == "moment" && "$MOMENT_MIGRATION_USER" == "moment_migrator" ]] ||
  infra_blocked 'Cần database moment và role moment_migrator.'

MOMENT_MIGRATION_PASSWORD="$(awk -F= '$1=="MOMENT_MIGRATION_PASSWORD" {print $2}' "$ENV_FILE")"
infra_env_unchanged

export MIGRATION_DATABASE_URL="postgresql://${MOMENT_MIGRATION_USER}:${MOMENT_MIGRATION_PASSWORD}@127.0.0.1:${POSTGRES_HOST_PORT}/${POSTGRES_DB}?schema=public"
export SHADOW_DATABASE_URL="postgresql://${MOMENT_MIGRATION_USER}:${MOMENT_MIGRATION_PASSWORD}@127.0.0.1:${POSTGRES_HOST_PORT}/moment_shadow?schema=public"

# Release lock before running Prisma CLI
exec {infra_fd}<&-

cd "$ROOT/backend"
exec "$@"
