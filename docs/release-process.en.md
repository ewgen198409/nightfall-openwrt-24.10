# Building Nightfall packages

Nightfall is delivered **only as OpenWrt packages**: `.ipk` for 24.10 (`opkg`) and `.apk` for 25.12 (`apk`). Signed `nightfall-root.tar.gz`, `usign`, `latest.json`, the `NIGHTFALL_SIGN_KEY` secret and automatic tag-triggered releases are not used.

## 1. Preparation

- The version in `luci-theme-nightfall/htdocs/luci-static/nightfall/version.json` should match the top section of `CHANGELOG.md`. When CSS or JS changes, update the shared cache parameter `?v=…` in `luci-theme-nightfall/ucode/template/themes/nightfall/header.ut`.
- Run checks before building: `sh tools/check.sh` and `sh tools/test-package-scripts.sh`.
- A local build needs an OpenWrt SDK matching your router's version and target, plus host tools (`make`, `tar`, `sha256sum`, `node`, `curl`, `zstd/unzstd`). The SDK download is checked against a pinned SHA256 with a mirror fallback; an already downloaded tarball can be supplied via `SDK_CACHE`.

## 2. Local build

```sh
SDK=/path/to/openwrt-sdk sh build-packages.sh
```

If `SDK` is omitted, the script downloads the official SDK for `TARGET` and verifies its checksum:

```sh
TARGET=24.10-x86_64 sh build-packages.sh            # .ipk, opkg
TARGET=25.12-mediatek-filogic sh build-packages.sh  # .apk, apk
```

The script:
1. assembles the generated theme and monitor module bundles (`modules/build.sh`) and verifies them;
2. links `luci-theme-nightfall`, `luci-app-nightfall-monitor` and `nightfall-dns-observer` into the SDK without overwriting foreign files;
3. runs `make package/nightfall/<package>/compile` for the three packages (i18n packages are built as LuCI subpackages);
4. collects fresh `.ipk` **or** `.apk` files in `dist/packages/`, writes `SHA256SUMS` and `manifest.json`, and verifies checksums.

Verify the result:

```sh
sh tools/test-build-packages.sh
( cd dist/packages && sha256sum -c SHA256SUMS )
cat dist/packages/manifest.json
```

## 3. Manual build in GitHub Actions

**Actions → “Build Nightfall packages” → Run workflow:**

| Input | Meaning |
| --- | --- |
| `target` | `24.10-x86_64` (`.ipk`) or `25.12-mediatek-filogic` (`.apk`) |
| `version` | optional version label for `manifest.json` (defaults to `version.json`) |
| `jobs` | parallel `make` jobs (`2` or `4`) |
| `publish` | publish a GitHub Release (default `true`) |
| `notes` | short release notes appended to the description (optional) |

The workflow runs **only on manual dispatch** (`workflow_dispatch`), needs no secrets and pushes nothing. The OpenWrt SDK archive is cached between runs (`actions/cache`), so repeated builds do not re-download ~250 MB; progress bars show download, extraction, feeds and compilation. `dist/packages` is uploaded as an Actions artifact retained for 14 days, and with `publish: true` it creates tag `v<version>-<target>-b<run>` and a GitHub Release with packages, `SHA256SUMS`, `manifest.json` and `install.sh`, `install-update.sh`, `uninstall.sh`.

## 4. Install or update from a release

By default `install.sh` and `install-update.sh` find the latest GitHub Release containing packages for the router's format (`.ipk` or `.apk`), verify `SHA256SUMS` and show the `opkg`/`apk` plan:

```sh
curl -fsSL https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install.sh | sh -s -- --yes --activate --apps
curl -fsSL https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install-update.sh | sh -s -- --yes
```

Use `--release TAG` for a specific release, `--dir ./packages` for a local directory, or `--url BASE_URL` for an HTTP directory. Direct install: `opkg install ./*.ipk` (24.10) / `apk add --allow-untrusted ./*.apk` (25.12). Removal: `sh uninstall.sh [--theme-only|--wipe] [--yes]`.

`/usr/libexec/nightfall-update` (updates from LuCI and the Telegram bot) defaults to the latest compatible release (`release:auto`); installing from a release saves `release:<tag>` in `/etc/nightfall-packages`. Override via `/etc/nightfall-packages` or `uci set nightfall.packages_url=...; uci commit`.

## 5. Post-build checks

- `sha256sum -c SHA256SUMS` passes;
- `manifest.json` contains version, target and package list;
- on the router, `opkg status` / `apk info -e` lists all three core packages;
- `/etc/init.d/nightfall-collector status` reports `running`;
- with `APPS=1`, `LITE=0` and `/usr/sbin/nightfall-dns-observer` present, the `dns-observer` procd instance starts (check with `ubus call service list '{"name":"nightfall-collector"}'`).
