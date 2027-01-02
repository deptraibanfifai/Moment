#!/usr/bin/env bash
# Applies least-privilege runtime permissions for moment_app on a migrated database.
# Usage: ./scripts/db-privileges.sh [moment|moment_test]
set +x
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"

TARGET_DB="${1:-moment}"
[[ "$TARGET_DB" == "moment" || "$TARGET_DB" == "moment_test" ]] ||
  infra_blocked "Chỉ hỗ trợ cấp quyền cho moment hoặc moment_test."

infra_init
infra_check_secrets all

[[ "$MOMENT_DB_USER" == "moment_app" ]] || infra_blocked "MOMENT_DB_USER phải là moment_app."
[[ "$MOMENT_MIGRATION_USER" == "moment_migrator" ]] || infra_blocked "MOMENT_MIGRATION_USER phải là moment_migrator."

infra_compose exec -T postgres psql -X -1 -f - -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$TARGET_DB" < "$ROOT/scripts/db-runtime-grants.sql"

echo "PASSED — Least-privilege runtime permissions applied on ${TARGET_DB} for ${MOMENT_DB_USER}."
