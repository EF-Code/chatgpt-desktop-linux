#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
# shellcheck disable=SC1091
. "$REPO_DIR/versions.env"

ARCH=$(uname -m)
[ "$ARCH" = x86_64 ] || {
    printf '[ERROR] The official Linux package is currently x86_64-only (found %s).\n' "$ARCH" >&2
    exit 1
}
