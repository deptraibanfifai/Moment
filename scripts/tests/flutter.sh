#!/usr/bin/env bash
set -euo pipefail
[[ -f ../.fixture ]]
case "$1" in
  --version)
    printf '{"frameworkVersion":"3","frameworkRevision":"1","engineRevision":"%s","dartSdkVersion":"3"}\n' "${SDK:-1}" ;;
  pub) [[ "$*" == 'pub get --enforce-lockfile' ]] ;;
  build)
    [[ "$*" == 'build web --no-pub --release --no-web-resources-cdn --output='* ]]
    out="${6#--output=}"
    [[ "$out" == "$PWD"/build/.moment-*/web ]]
    mkdir -p "$out"
    echo build >> builds
    wc -l < builds > "$out/index.html"
    if [[ "${FAIL:-}" == flutter ]]; then exit 1; fi
    if [[ "${FAIL:-}" == incomplete ]]; then exit 0; fi
    if [[ "${FAIL:-}" == change ]]; then echo changed >> lib/main.dart; fi
    cp lib/main.dart "$out/main.dart.js"
    echo bootstrap > "$out/flutter_bootstrap.js"
    cp -r assets "$out/" ;;
  *) exit 1 ;;
esac
