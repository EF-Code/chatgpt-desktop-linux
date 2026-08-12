#!/usr/bin/env bash
set -Eeuo pipefail

APPIMAGE=${1:-}
[ -n "$APPIMAGE" ] || {
    printf 'usage: %s path/to/chatgpt-desktop.AppImage\n' "$0" >&2
    exit 2
}
[ -f "$APPIMAGE" ] || { printf '[ERROR] Missing AppImage: %s\n' "$APPIMAGE" >&2; exit 1; }
[ -x "$APPIMAGE" ] || { printf '[ERROR] AppImage is not executable: %s\n' "$APPIMAGE" >&2; exit 1; }

file "$APPIMAGE" | grep -q 'ELF' || {
    printf '[ERROR] File is not an ELF AppImage: %s\n' "$APPIMAGE" >&2
    exit 1
}

printf '%s\n' '--- AppImage runtime ---'
"$APPIMAGE" --appimage-version
printf '%s\n' '--- bundled application version ---'
direct_error=$(mktemp)
if version_output=$(timeout 30s "$APPIMAGE" --version 2>"$direct_error"); then
    :
else
    if grep -Eiq 'fuse|fusermount|cannot mount AppImage' "$direct_error"; then
        printf '%s\n' 'FUSE is unavailable; using --appimage-extract-and-run'
        version_output=$(timeout 30s "$APPIMAGE" --appimage-extract-and-run --version)
    else
        cat "$direct_error" >&2
        rm -f "$direct_error"
        exit 1
    fi
fi
rm -f "$direct_error"
printf '%s\n' "$version_output"
[ -n "$version_output" ] || { printf '[ERROR] Application returned no version output\n' >&2; exit 1; }
printf '%s\n' 'smoke test passed'
