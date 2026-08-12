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

BUILD_DIR=${BUILD_DIR:-$REPO_DIR/build}
DIST_DIR=${DIST_DIR:-$REPO_DIR/dist}
CACHE_DIR=${CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/chatgpt-desktop-linux}
DEB_PATH=${CHATGPT_DEB_PATH:-${HOME}/Downloads/chatgpt_amd64.deb}
DEB_URL=${CHATGPT_DEB_URL}
DEB_SHA256=${CHATGPT_DEB_SHA256}
APPIMAGETOOL_PATH=${APPIMAGETOOL:-}

info() { printf '[INFO] %s\n' "$*" >&2; }
error() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

require_command() {
    command -v "$1" >/dev/null 2>&1 || error "Missing required command: $1"
}

for command_name in ar tar xz curl sha256sum mksquashfs desktop-file-validate file; do
    require_command "$command_name"
done

download_verified() {
    local url=$1
    local digest=$2
    local output=$3
    local actual

    mkdir -p "$(dirname -- "$output")"
    if [ ! -f "$output" ]; then
        info "Downloading $(basename -- "$output")"
        curl --fail --location --retry 3 --connect-timeout 15 --max-time 600 "$url" -o "$output"
    fi
    actual=$(sha256sum "$output" | awk '{print $1}')
    [ "$actual" = "$digest" ] || {
        error "SHA-256 mismatch for $output: expected $digest, got $actual"
    }
}

resolve_deb() {
    local actual
    if [ -f "$DEB_PATH" ]; then
        actual=$(sha256sum "$DEB_PATH" | awk '{print $1}')
        [ "$actual" = "$DEB_SHA256" ] || {
            error "SHA-256 mismatch for $DEB_PATH: expected $DEB_SHA256, got $actual"
        }
        printf '%s\n' "$DEB_PATH"
        return
    fi
    DEB_PATH="$CACHE_DIR/chatgpt_${CHATGPT_VERSION}_amd64.deb"
    download_verified "$DEB_URL" "$DEB_SHA256" "$DEB_PATH"
    printf '%s\n' "$DEB_PATH"
}

resolve_appimagetool() {
    if [ -n "$APPIMAGETOOL_PATH" ]; then
        [ -x "$APPIMAGETOOL_PATH" ] || error "APPIMAGETOOL is not executable: $APPIMAGETOOL_PATH"
        printf '%s\n' "$APPIMAGETOOL_PATH"
        return
    fi

    if command -v appimagetool >/dev/null 2>&1; then
        APPIMAGETOOL_PATH=$(command -v appimagetool)
        printf '%s\n' "$APPIMAGETOOL_PATH"
        return
    fi

    APPIMAGETOOL_PATH="$CACHE_DIR/appimagetool-x86_64.AppImage"
    download_verified "$APPIMAGETOOL_URL" "$APPIMAGETOOL_SHA256" "$APPIMAGETOOL_PATH"
    chmod 0755 "$APPIMAGETOOL_PATH"
    printf '%s\n' "$APPIMAGETOOL_PATH"
}

DEB_PATH=$(resolve_deb)
APPIMAGETOOL_PATH=$(resolve_appimagetool)
mkdir -p "$BUILD_DIR" "$DIST_DIR"

APPDIR=$(mktemp -d "$BUILD_DIR/appdir.XXXXXX")
cleanup() { rm -rf "$APPDIR"; }
trap cleanup EXIT

info "Extracting official data payload"
ar p "$DEB_PATH" data.tar.xz | tar -xJf - -C "$APPDIR"

# Debian integration files cannot be applied from inside an AppImage.
rm -rf "$APPDIR/etc"
rm -f "$APPDIR/usr/share/applications/chatgpt.desktop"

[ -x "$APPDIR/usr/lib/chatgpt/ChatGPT" ] || error "Extracted ChatGPT binary is missing"
[ -x "$APPDIR/usr/lib/chatgpt/codex-launcher" ] || error "Extracted launcher is missing"
[ -f "$APPDIR/usr/share/pixmaps/chatgpt.png" ] || error "Extracted icon is missing"

mkdir -p "$APPDIR/usr/share/applications"
cp "$REPO_DIR/packaging/appimage/chatgpt-desktop.desktop" "$APPDIR/usr/share/applications/chatgpt-desktop.desktop"
cp "$REPO_DIR/packaging/appimage/chatgpt-desktop.desktop" "$APPDIR/chatgpt-desktop.desktop"
cp "$APPDIR/usr/share/pixmaps/chatgpt.png" "$APPDIR/chatgpt-desktop.png"
cp "$APPDIR/usr/share/pixmaps/chatgpt.png" "$APPDIR/.DirIcon"
cp "$REPO_DIR/packaging/appimage/AppRun" "$APPDIR/AppRun"
chmod 0755 "$APPDIR/AppRun"
chmod 0644 "$APPDIR/usr/share/applications/chatgpt-desktop.desktop"

desktop-file-validate "$APPDIR/usr/share/applications/chatgpt-desktop.desktop"

missing=$(ldd "$APPDIR/usr/lib/chatgpt/ChatGPT" 2>&1 | grep 'not found' || true)
[ -z "$missing" ] || error "Host libraries missing for the main Electron binary:\n$missing"

output="$DIST_DIR/chatgpt-desktop-${CHATGPT_VERSION}-x86_64.AppImage"
rm -f "$output"
info "Building $output"
ARCH=x86_64 VERSION="$CHATGPT_VERSION" "$APPIMAGETOOL_PATH" --no-appstream "$APPDIR" "$output"
chmod 0755 "$output"
sha256sum "$output" > "$output.sha256"
info "Built $output"
