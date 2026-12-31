#!/usr/bin/env bash
# Runs the full Phase 06 database test suite against an isolated moment_test DB.
# Never modifies or resets the main moment database.
set +x
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"

infra_init
infra_check_secrets all

APP_PASSWORD="$(awk -F= '$1=="MOMENT_DB_PASSWORD" {print $2}' "$ENV_FILE")"
MIGRATION_PASSWORD="$(awk -F= '$1=="MOMENT_MIGRATION_PASSWORD" {print $2}' "$ENV_FILE")"
infra_env_unchanged

# Recreate clean isolated moment_test database
infra_compose exec -T postgres psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d postgres <<SQL
SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'moment_test' AND pid <> pg_backend_pid();
DROP DATABASE IF EXISTS moment_test;
CREATE DATABASE moment_test OWNER "${MOMENT_MIGRATION_USER}" ENCODING 'UTF8' TEMPLATE template0;
REVOKE ALL ON DATABASE moment_test FROM PUBLIC;
GRANT CONNECT ON DATABASE moment_test TO "${MOMENT_DB_USER}", "${MOMENT_MIGRATION_USER}";
SQL

exec {infra_fd}<&-

cd "$ROOT/backend"

# B & C: Test migration from empty DB and repeatability
export MOMENT_TEST_DB=moment_test
export MIGRATION_DATABASE_URL="postgresql://${MOMENT_MIGRATION_USER}:${MIGRATION_PASSWORD}@127.0.0.1:${POSTGRES_HOST_PORT}/moment_test?schema=public"

npx prisma migrate deploy
npx prisma migrate deploy
npx prisma migrate status

# Apply least-privilege runtime permissions on moment_test
bash "$ROOT/scripts/db-privileges.sh" moment_test

# Run Jest integration suite against moment_test
export NODE_ENV=test
export MOMENT_DB_HOST=127.0.0.1
export MOMENT_DB_PORT="$POSTGRES_HOST_PORT"
export MOMENT_DB_NAME=moment_test
export MOMENT_DB_USER="$MOMENT_DB_USER"
export MOMENT_DB_PASSWORD="$APP_PASSWORD"
export MOMENT_MIGRATION_PASSWORD="$MIGRATION_PASSWORD"

node --experimental-vm-modules ./node_modules/jest/bin/jest.js \
  --config ./test/jest-db.json \
  --runInBand
