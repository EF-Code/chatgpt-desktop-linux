#!/usr/bin/env bash
set -Eeuo pipefail

APP_ROOT=${1:-}
[ -n "$APP_ROOT" ] || {
    printf 'usage: %s extracted-AppDir\n' "$0" >&2
    exit 2
}

binary="$APP_ROOT/usr/lib/chatgpt/ChatGPT"
[ -x "$binary" ] || { printf '[ERROR] Missing %s\n' "$binary" >&2; exit 1; }

printf '%s\n' '--- host architecture ---'
uname -m
printf '%s\n' '--- missing libraries ---'
missing=$(ldd "$binary" 2>&1 | grep 'not found' || true)
if [ -n "$missing" ]; then
    printf '%s\n' "$missing"
    exit 1
fi
printf '%s\n' 'none'
printf '%s\n' 'main Electron dependencies resolve on this host'
