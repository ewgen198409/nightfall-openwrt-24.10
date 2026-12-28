# Installation paths for firmware builders

Nightfall is delivered as OpenWrt packages: `.ipk` for 24.10 (`opkg`) and `.apk` for 25.12 (`apk`). The signed TAR installer, `usign`, `latest.json` and APK → TAR migration are no longer used.

## 1. Packages built from the repository Makefiles (primary path)

```sh
SDK=/path/to/openwrt-sdk sh build-packages.sh
# or manually in GitHub Actions: Build Nightfall packages → Run workflow
```

The result is `dist/packages/` with `luci-theme-nightfall`, `luci-app-nightfall-monitor`, `nightfall-dns-observer` and i18n subpackages, plus `SHA256SUMS` and `manifest.json`.

On the router:

```sh
sha256sum -c SHA256SUMS
sh install.sh --dir ./packages [--activate] [--apps] [--yes]
# update:
sh install-update.sh --dir ./packages [--check|--yes]
# remove:
sh uninstall.sh [--theme-only|--wipe] [--yes]
```

Direct commands: `opkg install ./*.ipk` (24.10) or `apk add --allow-untrusted ./*.apk` (25.12). Locally built `.apk` files are not repository-signed, so `--allow-untrusted` is required.

## 2. Preinstalling files in a firmware image (for builders)

You may include the package payload directly under `files/` in a custom image. In that case the package manager does not own the files, so updates and removal are handled by rebuilding the image rather than by `opkg`/`apk`. Do not mix this approach with package installs: `install.sh`, `install-update.sh` and `uninstall.sh` rely on installed package metadata.

The file set matches the contents of `*.ipk`/`*.apk`, plus the effects of the package `preinst`/`postinst` scripts that must be reproduced at image build time (theme registration in UCI, LuCI cache cleanup, mode `755` on `/usr/libexec/nightfall-*` and `/etc/init.d/nightfall-collector`).

## Firmware dependencies

- `luci-base`, `coreutils-base64`, `ip-full`, `shadow-su`, `shadow-useradd`, `curl`, `usign`;
- for HTTP package downloads (`--url`) and the Telegram bot: `curl` (`opkg install curl` on 24.10, `apk add curl` on 25.12);
- for set integrity: `sha256sum` and `tar` (normally present in the base image); `usign` is not required.

## DNS Observer architecture

`/usr/sbin/nightfall-dns-observer` is compiled by the SDK for the target architecture and started by `/etc/init.d/nightfall-collector` when `APPS=1`, `LITE=0` and the binary is executable on `aarch64`/`arm64` or `x86_64`. On other architectures the theme, monitor and all other features work without Observer.

The theme's relative symlinks (`nightfall-dark`, `nightfall-light`, `prefs.json`, `logo.json`, `bg.json`) are created by the package Makefiles; reproduce them manually when assembling `files/`.
