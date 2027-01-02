#!/usr/bin/env bash
# Idempotent PostgreSQL provisioning for existing or new Moment volumes.
# Creates moment_shadow and enforces role isolation without leaking secrets.
set +x
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"

infra_init
infra_check_secrets all

[[ "$POSTGRES_DB" == "moment" ]] || infra_blocked "POSTGRES_DB phải là moment."
[[ "$MOMENT_DB_USER" == "moment_app" ]] || infra_blocked "MOMENT_DB_USER phải là moment_app."
[[ "$MOMENT_MIGRATION_USER" == "moment_migrator" ]] || infra_blocked "MOMENT_MIGRATION_USER phải là moment_migrator."

compose_exec() {
  infra_compose exec -T "$@"
}

# Check if moment_shadow exists
shadow_exists=$(compose_exec postgres psql -U "$POSTGRES_USER" -d postgres -tAc \
  "SELECT 1 FROM pg_database WHERE datname = 'moment_shadow'")

if [[ "$shadow_exists" != "1" ]]; then
  compose_exec postgres psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d postgres -c \
    "CREATE DATABASE moment_shadow OWNER \"${MOMENT_MIGRATION_USER}\" ENCODING 'UTF8' TEMPLATE template0;"
  echo "Created database moment_shadow owned by ${MOMENT_MIGRATION_USER}."
else
  echo "Database moment_shadow already exists."
fi

# Enforce privileges on moment_shadow (isolated from moment_app)
compose_exec postgres psql -X -1 -f - -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d moment_shadow <<SQL
REVOKE ALL ON DATABASE moment_shadow FROM PUBLIC;
REVOKE ALL ON DATABASE moment_shadow FROM "${MOMENT_DB_USER}";
GRANT CONNECT, CREATE, TEMPORARY ON DATABASE moment_shadow TO "${MOMENT_MIGRATION_USER}";
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM "${MOMENT_DB_USER}";
GRANT USAGE, CREATE ON SCHEMA public TO "${MOMENT_MIGRATION_USER}";
SQL

# Enforce privileges on moment (runtime vs migrator)
compose_exec postgres psql -X -1 -f - -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" <<SQL
REVOKE ALL ON DATABASE "${POSTGRES_DB}" FROM PUBLIC;
GRANT CONNECT ON DATABASE "${POSTGRES_DB}" TO "${MOMENT_DB_USER}", "${MOMENT_MIGRATION_USER}";
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO "${MOMENT_DB_USER}";
GRANT USAGE, CREATE ON SCHEMA public TO "${MOMENT_MIGRATION_USER}";
ALTER DEFAULT PRIVILEGES FOR ROLE "${MOMENT_MIGRATION_USER}" IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE "${MOMENT_MIGRATION_USER}" IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC;
SQL

echo "PASSED — PostgreSQL databases and roles provisioned safely."
