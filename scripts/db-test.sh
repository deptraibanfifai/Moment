#!/usr/bin/env bash
# Each invocation owns a fresh tmpfs cluster. Never connect to Compose for tests.
set +x
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
unset DATABASE_URL SHADOW_DATABASE_URL PGOPTIONS
export MOMENT_DB_PASSWORD="$(openssl rand -hex 32)"
export MOMENT_MIGRATION_PASSWORD="$(openssl rand -hex 32)"
export POSTGRES_PASSWORD="$(openssl rand -hex 32)"
cluster="$(docker run -d --pull=never --tmpfs /var/lib/postgresql/data:rw --memory 512m \
  -p 127.0.0.1::5432 -e POSTGRES_PASSWORD postgres:17.12-bookworm)"
trap 'docker rm -f "$cluster" >/dev/null' EXIT
for ((attempt=0; attempt<60; attempt++)); do
  if docker exec "$cluster" pg_isready -h 127.0.0.1 -q; then break; fi
  sleep 1
done
admin_sql() {
  docker exec -i "$cluster" psql -X -v ON_ERROR_STOP=1 -U postgres "$@"
}
admin_sql -d postgres >/dev/null <<SQL
CREATE ROLE moment_app LOGIN PASSWORD '${MOMENT_DB_PASSWORD}';
CREATE ROLE moment_migrator LOGIN PASSWORD '${MOMENT_MIGRATION_PASSWORD}';
CREATE DATABASE moment_test OWNER moment_migrator;
CREATE DATABASE moment_shadow OWNER moment_migrator;
REVOKE ALL ON DATABASE moment_shadow FROM PUBLIC;
SQL
export MOMENT_DB_PORT="$(docker port "$cluster" 5432/tcp | cut -d: -f2)"
export NODE_ENV=test MOMENT_TEST_DB=moment_test MOMENT_DB_NAME=moment_test MOMENT_DB_USER=moment_app MOMENT_DB_HOST=127.0.0.1
export MIGRATION_DATABASE_URL="postgresql://moment_migrator:${MOMENT_MIGRATION_PASSWORD}@127.0.0.1:${MOMENT_DB_PORT}/moment_test?schema=public"
cd "$ROOT/backend"
for operation in deploy deploy status; do
  ./node_modules/.bin/prisma migrate "$operation"
done
admin_sql -1 -f - -d moment_test < "$ROOT/scripts/db-runtime-grants.sql"
node --experimental-vm-modules ./node_modules/jest/bin/jest.js --config ./test/jest-db.json --runInBand
