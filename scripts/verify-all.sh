#!/usr/bin/env bash
set -euo pipefail
scripts_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
"$scripts_dir/check-env.sh"
"$scripts_dir/verify-backend.sh"
"$scripts_dir/verify-frontend.sh"
echo 'PASSED — Moment Phase 04.'
