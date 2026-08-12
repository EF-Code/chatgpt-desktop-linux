# ChatGPT Desktop Linux AppImage builder

This repository builds a user-runnable AppImage for the official ChatGPT desktop Linux package on x86_64 Linux systems, including Manjaro and other Arch-based distributions. The GitHub project is named `chatgpt-desktop-linux`; the bundled application remains the official OpenAI package.

The repository does **not** contain or redistribute OpenAI's application binary. The build downloads the official Debian package from OpenAI's package repository, verifies its pinned SHA-256 digest, extracts the payload into an AppImage directory, and packages that local copy.

## Build locally

Requirements:

- x86_64 Linux
- `ar`, `tar`, `xz`, `curl`, `sha256sum`, `mksquashfs`, and `desktop-file-validate`
- a working GTK/Chromium Linux runtime for the smoke test

On Manjaro, the usual host runtime is:

```bash
sudo pacman -Syu --needed gtk3 libnotify nss xdg-utils at-spi2-core libdrm mesa libxcb glib2 alsa-lib cairo cups dbus expat gcc-libs gdk-pixbuf2 libglvnd pango libx11 libxcomposite libxdamage libxext libxfixes libxkbcommon libxrandr
```

Build and verify:

```bash
./scripts/build-appimage.sh
./scripts/smoke-test.sh dist/chatgpt-desktop-26.803.81509-x86_64.AppImage
```

The builder reuses `~/Downloads/chatgpt_amd64.deb` when it is present. To use another authorized copy:

```bash
CHATGPT_DEB_PATH=/path/to/chatgpt_amd64.deb ./scripts/build-appimage.sh
```

Run the result without installing it:

```bash
chmod +x dist/chatgpt-desktop-26.803.81509-x86_64.AppImage
./dist/chatgpt-desktop-26.803.81509-x86_64.AppImage
```

The AppImage defaults to `--disable-gpu-compositing` because Electron's GPU process can fail from an AppImage mount on some Wayland/Intel systems even when the same payload works extracted. To try hardware compositing, run:

```bash
CODEX_LINUX_DISABLE_GPU_COMPOSITING=0 ./dist/chatgpt-desktop-26.803.81509-x86_64.AppImage
```

If the host does not provide FUSE, use the AppImage runtime fallback:

```bash
./dist/chatgpt-desktop-26.803.81509-x86_64.AppImage --appimage-extract-and-run
```

The AppImage still uses host GTK, graphics, audio, DBus, and desktop-integration libraries. It is not a promise of universal binary compatibility, and OpenAI does not provide support for this repackaging.

The official Debian package installs the `chatgpt` launcher and `chatgpt.desktop` entry. This wrapper keeps that bundled payload and launcher behavior, while using the distinct `chatgpt-desktop` AppImage and desktop-entry names so it can coexist with a Debian installation. By default the launcher leaves Electron's normal profile selection intact, so an existing ChatGPT/Codex login can be reused without signing in again. It removes stale CLI, resource, profile, and launcher overrides inherited from another installation while preserving the user's normal session directory. For an intentionally isolated profile, set `CODEX_LINUX_USER_DATA_DIR=/path/to/profile` or pass Electron's `--user-data-dir` option.

## Provenance and updates

The current pin is in [`versions.env`](versions.env). Update it only after obtaining a package from the official download flow and verifying the corresponding official repository index entry. The builder refuses a digest mismatch.

The AppImage tool is also pinned by SHA-256. Its continuous-build URL is a build dependency, not part of this repository's distributed payload.

GitHub Actions builds and smoke-tests the AppImage but deliberately does not upload or publish the generated binary. This keeps the repository source-only; build locally from an authorized copy of the official package.

## Scope and license

This is an unofficial community wrapper and is not affiliated with OpenAI. ChatGPT, Codex, OpenAI names, trademarks, services, application code, binaries, and assets remain the property of OpenAI or their respective owners. Users must obtain and use the application in accordance with applicable OpenAI terms.

The MIT license in this repository applies only to this wrapper's source code, packaging logic, documentation, and tests. It does not grant rights to OpenAI software or services.
