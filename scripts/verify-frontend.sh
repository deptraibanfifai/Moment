#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/check-env.sh"
trap 'echo "FAILED — frontend, dòng $LINENO: $BASH_COMMAND" >&2' ERR
moment_flutter
cd "$ROOT/frontend"
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter build web --no-pub
test -s build/web/index.html
test -s build/web/main.dart.js
flutter build apk --debug --no-pub
test -s build/app/outputs/flutter-apk/app-debug.apk
echo 'PASSED — Flutter, Web và APK debug.'
