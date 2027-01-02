#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/check-env.sh"
source "$ROOT/scripts/infra-common.sh"
infra_lock
trap 'echo "FAILED — frontend, dòng $LINENO: $BASH_COMMAND" >&2' ERR
moment_flutter
cd "$ROOT/frontend"
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
python3 "$ROOT/scripts/infra-web.py" --force
test -s build/web/index.html
test -s build/web/main.dart.js
echo 'PASSED — Flutter và Web.'
if [[ "${1:-}" == --android ]]; then
  moment_android
  flutter build apk --debug --no-pub
  test -s build/app/outputs/flutter-apk/app-debug.apk
  echo 'PASSED — APK debug.'
fi
