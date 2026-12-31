#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/check-env.sh"
trap 'echo "FAILED — backend, dòng $LINENO: $BASH_COMMAND" >&2' ERR
cd "$ROOT/backend"
moment_node
if [[ ! -x node_modules/.bin/nest ]]; then
  echo 'BLOCKED — Cần chạy npm ci trong backend trước.' >&2
  exit 2
fi
npm ls --depth=0
npm run prisma:validate
npm run prisma:generate
npm run format:check
npm run lint
npm run typecheck
npm run build
npm test -- --runInBand
npm run test:e2e -- --runInBand
echo 'PASSED — NestJS, unit và e2e.'
