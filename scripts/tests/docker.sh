#!/usr/bin/env bash
# Docker CLI giả. Chỉ chạy trong fixture do test_infra.py tạo.
set -euo pipefail
[[ -f .fixture ]]
if [[ "${FAIL:-}" == "$1 ${2:-}" ]]; then echo "$SENTINEL" >&2; exit 1; fi
case "$1" in
  info) echo "${ENGINE:-engine1}" ;;
  ps)
    if [[ "$2" != -a ]]; then echo '127.0.0.1:5432-> 127.0.0.1:5678-> 127.0.0.1:8080->'; exit; fi
    [[ -e active ]] || exit 0
    for service in postgres n8n caddy; do
      if [[ "${MISSING:-}" == "$service" || "${MISSING:-}" == all ]]; then continue; fi
      echo "$service|$PWD/infra/docker/compose.dev.yaml|$service|${STATE:-running}"
    done ;;
  network) exit 0 ;;
  volume)
    [[ -e active ]] || exit 0
    for name in postgres_data n8n_data; do
      [[ "${ABSENT:-}" != "$name" ]] || continue
      if [[ "$2" == ls ]]; then
        echo "moment_$name|${OWNER:-moment}|$name"
      else
        echo "moment_$name|${CREATED:-2026-12-30T10:00:00Z}|local|local"
      fi
    done ;;
  inspect)
    if [[ "$3" == *Config.Env* ]]; then cat original; exit; fi
    case "$4" in
      postgres) echo "volume|${MOUNT:-moment_postgres_data}|/var/lib/postgresql/data" ;;
      n8n) echo 'volume|moment_n8n_data|/home/node/.n8n' ;;
      *) exit 1 ;;
    esac ;;
  cp)
    case "${2##*/}" in
      admin_password) k=POSTGRES_PASSWORD ;;
      app_password) k=MOMENT_DB_PASSWORD ;;
      migration_password) k=MOMENT_MIGRATION_PASSWORD ;;
      n8n_key) k=N8N_ENCRYPTION_KEY ;;
      *) exit 1 ;;
    esac
    awk -F= -v k="$k" '$1==k {printf "%s",$2}' original > secret
    tar -cf - secret ;;
  exec)
    if [[ "$2" == caddy ]]; then
      if [[ -f stale ]]; then echo '1:1'; else stat -c '%d:%i' frontend/build/web; fi
    fi ;;
  image) exit 0 ;;
  compose)
    [[ "$2" != version ]] || exit 0
    [[ ! -v POSTGRES_PASSWORD && ! -v N8N_ENCRYPTION_KEY && ! -v CADDY_PORT && ! -v COMPOSE_REMOVE_ORPHANS ]]
    shift 7
    case "$1" in
      config) if [[ "$2" == --images ]]; then echo moment-backend; fi ;;
      build) echo "$*" >> builds-backend ;;
      up)
        echo "$*" >> actions
        if [[ "$*" == *--force-recreate* ]]; then mv stale remounted; fi
        if [[ ! -e active ]]; then cp infra/docker/.env original; touch active; fi ;;
      logs) echo "plain $SENTINEL"; echo "Authorization: bearer $SENTINEL"; echo 'service ready' ;;
      *) exit 1 ;;
    esac ;;
  *) exit 1 ;;
esac
