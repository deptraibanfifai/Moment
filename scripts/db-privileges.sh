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

infra_compose exec -T postgres psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$TARGET_DB" <<SQL
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM "${MOMENT_DB_USER}";
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM "${MOMENT_DB_USER}";

-- Explicitly protect Prisma migration history
REVOKE ALL ON TABLE "_prisma_migrations" FROM "${MOMENT_DB_USER}";

-- Runtime DML on business tables (no DDL, no TRUNCATE, no REFERENCES, no TRIGGER)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  "users",
  "user_profiles",
  "user_settings",
  "devices",
  "sessions",
  "refresh_tokens",
  "verification_codes",
  "friend_requests",
  "friendships",
  "user_blocks",
  "media_assets",
  "media_variants",
  "moments",
  "moment_recipients",
  "moment_views",
  "moment_reactions",
  "notifications",
  "notification_deliveries",
  "outbox_events",
  "idempotency_keys",
  "sync_events"
TO "${MOMENT_DB_USER}";

-- Audit logs are append-only for runtime
GRANT SELECT, INSERT ON TABLE "audit_logs" TO "${MOMENT_DB_USER}";
SQL

echo "PASSED — Least-privilege runtime permissions applied on ${TARGET_DB} for ${MOMENT_DB_USER}."
