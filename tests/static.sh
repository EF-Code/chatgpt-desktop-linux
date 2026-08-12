#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
bash -n "$repo_dir/scripts/build-appimage.sh" "$repo_dir/scripts/smoke-test.sh" "$repo_dir/scripts/check-host-deps.sh" "$repo_dir/packaging/appimage/AppRun"
desktop-file-validate "$repo_dir/packaging/appimage/chatgpt-desktop.desktop"

if grep -nE 'CODEX_(CLI_PATH|ELECTRON_RESOURCES_PATH|LINUX_APP_DIR)=' "$repo_dir/packaging/appimage/AppRun"; then
    printf '[ERROR] AppRun must not hard-code another installation path\n' >&2
    exit 1
fi

if grep -n 'chatgpt-desktop-linux/electron-user-data' "$repo_dir/packaging/appimage/AppRun"; then
    printf '[ERROR] AppRun must not force a separate profile by default\n' >&2
    exit 1
fi

if git -C "$repo_dir" ls-files | grep -E '\.(deb|AppImage)(\.sha256)?$'; then
    printf '[ERROR] Proprietary package or generated AppImage is tracked\n' >&2
    exit 1
fi

printf '%s\n' 'static checks passed'
