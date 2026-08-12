#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
bash -n "$repo_dir/scripts/build-appimage.sh" "$repo_dir/scripts/smoke-test.sh" "$repo_dir/scripts/check-host-deps.sh" "$repo_dir/packaging/appimage/AppRun"
desktop-file-validate "$repo_dir/packaging/appimage/codex-linux.desktop"

if git -C "$repo_dir" ls-files | grep -E '\.(deb|AppImage)(\.sha256)?$'; then
    printf '[ERROR] Proprietary package or generated AppImage is tracked\n' >&2
    exit 1
fi

printf '%s\n' 'static checks passed'
