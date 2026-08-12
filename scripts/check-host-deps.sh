#!/usr/bin/env bash
set -Eeuo pipefail

APP_ROOT=${1:-}
[ -n "$APP_ROOT" ] || {
    printf 'usage: %s extracted-AppDir\n' "$0" >&2
    exit 2
}
