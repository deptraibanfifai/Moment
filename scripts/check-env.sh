#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"

moment_require() {
  command -v "$1" >/dev/null || {
    printf 'BLOCKED — Không tìm thấy %s trong PATH.\n' "$1" >&2
    exit 2
  }
}

moment_node() {
  local version current candidate
  version="$(<"$ROOT/.nvmrc")"
  version="${version#v}"
  current="$(node --version 2>/dev/null || true)"
  if [[ "$current." != "v$version."* ]]; then
    local nvm_dir="${NVM_DIR:-$HOME/.nvm}"
    if [[ -s "$nvm_dir/nvm.sh" ]]; then
      candidate="$(export NVM_DIR="$nvm_dir"; set +u; source "$nvm_dir/nvm.sh" --no-use; nvm which "$version")" || candidate=''
      if [[ -x "$candidate" ]]; then
        export PATH="${candidate%/*}:$PATH"
      fi
    fi
  fi
  moment_require node
  moment_require npm
  current="$(node --version)"
  if [[ "$current." != "v$version."* ]]; then
    echo "BLOCKED — Cần Node $version theo .nvmrc, đang dùng $current." >&2
    exit 2
  fi
  printf 'Node %s, npm %s\n' "$current" "$(npm --version)"
}

moment_flutter() {
  if ! command -v flutter >/dev/null && [[ -x "$HOME/development/flutter/bin/flutter" ]]; then
    export PATH="$HOME/development/flutter/bin:$PATH"
  fi
  moment_require flutter
  moment_require dart
}

moment_android() {
  export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
  if [[ ! -d "$ANDROID_HOME/platforms/android-36" ]]; then
    echo 'BLOCKED — Kiểm tra ANDROID_HOME và Android SDK Platform 36.' >&2
    exit 2
  fi
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  cd "$ROOT"
  moment_require git
  git --version
  moment_node
  moment_flutter
  flutter --version
  dart --version
  if [[ -d "${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}/platforms/android-36" ]]; then
    echo 'Android SDK Platform 36 có sẵn.'
  else
    echo 'SKIPPED — Không cần SDK Android để chạy Web.'
  fi
  if command -v google-chrome >/dev/null; then
    google-chrome --version
  else
    echo 'SKIPPED — Không tìm thấy Chrome để chạy thử Web.'
  fi
  if command -v docker >/dev/null; then
    docker --version
    docker compose version || echo 'SKIPPED — Chưa có Compose.'
  else
    echo 'SKIPPED — Docker chưa cần cho Phase 04.'
  fi
fi
