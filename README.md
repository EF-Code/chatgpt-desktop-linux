# Codex Linux AppImage builder

This repository builds a user-runnable AppImage for the official ChatGPT desktop Linux package on x86_64 Linux systems, including Manjaro and other Arch-based distributions.

The repository does **not** contain or redistribute OpenAI's application binary. The build downloads the official Debian package from OpenAI's package repository, verifies its pinned SHA-256 digest, extracts the payload into an AppImage directory, and packages that local copy.

## Build locally

Requirements:
