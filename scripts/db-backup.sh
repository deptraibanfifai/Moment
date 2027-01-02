#!/usr/bin/env bash
# Creates a private, checksummed PostgreSQL custom-format backup outside Git.
set +x
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"

infra_init
infra_check_secrets admin

umask 077
BACKUP_DIR="${MOMENT_BACKUP_DIR:-$HOME/.local/share/moment/backups}"
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

TS="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP_FILE="${BACKUP_DIR}/${POSTGRES_DB}_${TS}.dump"

infra_compose exec -T postgres pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc > "$BACKUP_FILE"
chmod 600 "$BACKUP_FILE"
sha256sum "$BACKUP_FILE" > "${BACKUP_FILE}.sha256"
chmod 600 "${BACKUP_FILE}.sha256"

# Verify backup archive readability via container pg_restore
infra_compose exec -T postgres pg_restore --list < "$BACKUP_FILE" >/dev/null

echo "PASSED — Backup created and verified: ${BACKUP_FILE}"
