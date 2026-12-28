#!/bin/sh
# Build Nightfall IPK (OpenWrt 24.10) or APK (OpenWrt 25.12) packages with an
# OpenWrt SDK. The result is a self-contained directory with SHA256SUMS and
# manifest.json suitable for install.sh / install-update.sh.
#
#   SDK=/path/to/openwrt-sdk sh build-packages.sh
#   TARGET=25.12-mediatek-filogic sh build-packages.sh
#   sh build-packages.sh --check-only
#
# Environment: SDK, TARGET (24.10-x86_64|25.12-mediatek-filogic), VERSION,
# OUT (default dist/packages), JOBS, SDK_SHA (optional pinned SDK checksum),
# TMPDIR, PO2LMO.

set -eu

SRC=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
cd "$SRC"
TARGET=${TARGET:-24.10-x86_64}
VERSION=${VERSION:-}
OUT=${OUT:-$SRC/dist/packages}
JOBS=${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)}
SDK=${SDK:-}
SDK_SHA=${SDK_SHA:-}
TMP=${TMPDIR:-/tmp}
CHECK_ONLY=0
KEEP_SDK=0

die() { printf 'ОШИБКА: %s\n' "$*" >&2; exit 1; }
for a in "$@"; do
	case "$a" in
		--check-only) CHECK_ONLY=1 ;;
		--keep-sdk) KEEP_SDK=1 ;;
		-h|--help)
			cat <<EOT
Nightfall package builder
  SDK=PATH            use an existing OpenWrt SDK (no download)
  TARGET=NAME         24.10-x86_64 (default) or 25.12-mediatek-filogic
  VERSION=LABEL       version label for manifest.json
  OUT=PATH            output directory (default dist/packages)
  JOBS=N              parallel make jobs
  --check-only        print resolved configuration and exit
  --keep-sdk          keep downloaded SDK in TMPDIR
  -h, --help          this help
EOT
			exit 0 ;;
		*) die "Неизвестный параметр: $a (--help)" ;;
	esac
done

case "$TARGET" in
	24.10-x86_64)
		SDK_NAME=openwrt-sdk-24.10.6-x86-64_gcc-13.3.0_musl.Linux-x86_64.tar.zst
		SDK_BASE=https://downloads.openwrt.org/releases/24.10.6/targets/x86/64
		EXT=.ipk ;;
	25.12-mediatek-filogic)
		SDK_NAME=openwrt-sdk-25.12.6-mediatek-filogic_gcc-14.3.0_musl.Linux-x86_64.tar.zst
		SDK_BASE=https://downloads.openwrt.org/releases/25.12.6/targets/mediatek/filogic
		# Official sha256sums entry for the pinned 25.12.6 SDK.
		SDK_SHA=${SDK_SHA:-1c04ac47bdfc361d6aab299eb520d570e368013dedcb8d29cf39dc7168ae642e}
		EXT=.apk ;;
	*) die "Неизвестная цель: $TARGET (ожидается 24.10-x86_64 или 25.12-mediatek-filogic)" ;;
esac

if [ -z "$VERSION" ] && [ -f "$SRC/luci-theme-nightfall/htdocs/luci-static/nightfall/version.json" ]; then
	VERSION=$(node -p "require('$SRC/luci-theme-nightfall/htdocs/luci-static/nightfall/version.json').version" 2>/dev/null || :)
fi
[ -n "$VERSION" ] || VERSION=$(git -C "$SRC" describe --tags --always 2>/dev/null || echo dev)

if [ "$CHECK_ONLY" = 1 ]; then
	printf 'Target: %s\nPackage type: %s\nVersion: %s\nOutput: %s\nSDK: %s\n' \
		"$TARGET" "$EXT" "$VERSION" "$OUT" "${SDK:-download:$SDK_BASE/$SDK_NAME}"
	exit 0
fi

command -v make >/dev/null 2>&1 || die 'Требуется make'
command -v tar >/dev/null 2>&1 || die 'Требуется tar'
command -v sha256sum >/dev/null 2>&1 || die 'Требуется sha256sum'

# 1. Assemble generated module bundles and verify them before invoking the SDK.
sh "$SRC/luci-theme-nightfall/modules/build.sh" || exit 1
sh "$SRC/luci-app-nightfall-monitor/modules/build.sh" || exit 1
sh "$SRC/tools/test-module-build.sh" || exit 1

WORK=$(mktemp -d "$TMP/nightfall-build.XXXXXXXX") || exit 1
DOWNLOADED=0
trap 'if [ "$DOWNLOADED" = 1 ] && [ "$KEEP_SDK" = 1 ]; then echo "SDK сохранён в $WORK"; else rm -rf "$WORK"; fi' EXIT

if [ -n "$SDK" ]; then
	[ -d "$SDK" ] && [ -f "$SDK/Makefile" ] || die "Некорректный SDK: $SDK"
	SDK_DIR=$(CDPATH= cd -- "$SDK" && pwd)
else
	command -v curl >/dev/null 2>&1 || die 'Для загрузки SDK требуется curl'
	command -v unzstd >/dev/null 2>&1 || command -v zstd >/dev/null 2>&1 || die 'Для распаковки SDK требуется zstd/unzstd'
	DOWNLOADED=1
	printf 'Загружаю SDK: %s/%s\n' "$SDK_BASE" "$SDK_NAME"
	curl -fsSL --retry 3 "$SDK_BASE/$SDK_NAME" -o "$WORK/$SDK_NAME" ||
		die 'Не удалось загрузить SDK'
	if [ -z "$SDK_SHA" ]; then
		curl -fsSL --retry 3 "$SDK_BASE/sha256sums" -o "$WORK/sha256sums" ||
			die 'Не удалось загрузить sha256sums SDK'
		SDK_SHA=$(awk -v n="$SDK_NAME" '$2 == n || $2 == "*"n { print $1; exit }' "$WORK/sha256sums")
		[ -n "$SDK_SHA" ] || die "В sha256sums нет контрольной суммы для $SDK_NAME"
	fi
	printf '%s  %s\n' "$SDK_SHA" "$SDK_NAME" | (cd "$WORK" && sha256sum -c -) ||
		die 'Контрольная сумма SDK не совпала'
	if command -v unzstd >/dev/null 2>&1; then
		tar --use-compress-program=unzstd -xf "$WORK/$SDK_NAME" -C "$WORK" || die 'Не удалось распаковать SDK'
	else
		tar --zstd -xf "$WORK/$SDK_NAME" -C "$WORK" || die 'Не удалось распаковать SDK'
	fi
	SDK_DIR=$(find "$WORK" -maxdepth 1 -mindepth 1 -type d -name 'openwrt-sdk-*' -print -quit)
	[ -n "$SDK_DIR" ] && [ -x "$SDK_DIR/scripts/feeds" ] || die 'В распакованном SDK не найден scripts/feeds'
	# The official SDK tarball ships feeds.conf.default but not the checked-out feeds.
	( cd "$SDK_DIR" && ./scripts/feeds update -a && ./scripts/feeds install -a ) > "$WORK/feeds.log" 2>&1 ||
		{ tail -n 40 "$WORK/feeds.log" >&2; die 'Не удалось обновить feeds SDK'; }
fi

# 2. Link the three Nightfall packages into the SDK without overwriting foreign files.
link_pkg() {
	name=$1
	want=$SRC/$name
	link=$SDK_DIR/package/nightfall/$name
	if [ -L "$link" ]; then
		actual=$(readlink "$link")
		[ "$actual" = "$want" ] || die "Симлинк $link указывает на '$actual', ожидалось '$want'"
		return 0
	fi
	if [ -e "$link" ]; then
		die "Путь $link уже существует и не является симлинком"
	fi
	mkdir -p "$SDK_DIR/package/nightfall"
	ln -s "$want" "$link"
}
link_pkg luci-theme-nightfall
link_pkg luci-app-nightfall-monitor
link_pkg nightfall-dns-observer

# Select our packages in the SDK config (idempotent).
for p in luci-theme-nightfall luci-app-nightfall-monitor nightfall-dns-observer \
         luci-i18n-nightfall-zh-cn luci-i18n-nightfall-monitor-zh-cn; do
	if ! grep -Eq "^CONFIG_PACKAGE_$p=m$" "$SDK_DIR/.config" 2>/dev/null; then
		printf 'CONFIG_PACKAGE_%s=m\n' "$p" >> "$SDK_DIR/.config"
	fi
done
# A freshly downloaded SDK has no .config; defconfig completes it without menuconfig.
make -C "$SDK_DIR" defconfig > "$WORK/defconfig.log" 2>&1 ||
	{ tail -n 40 "$WORK/defconfig.log" >&2; die 'Не удалось подготовить .config SDK'; }

printf 'Сборка пакетов (%s, %s)…\n' "$TARGET" "$EXT"
build_log="$WORK/sdk-build.log"
if ! make -C "$SDK_DIR" -j"$JOBS" V=s \
	package/nightfall/luci-theme-nightfall/compile \
	package/nightfall/luci-app-nightfall-monitor/compile \
	package/nightfall/nightfall-dns-observer/compile > "$build_log" 2>&1; then
	grep -iE 'error:|failed|no such file|missing or empty|not found|permission denied|no space left' "$build_log" | tail -n 40 >&2
	tail -n 30 "$build_log" >&2
	die 'Сборка пакетов в SDK завершилась ошибкой'
fi
grep -E '^Готово:|package/nightfall/' "$build_log" | tail -n 10 || :

# 3. Collect fresh artifacts, including LuCI i18n subpackages built by luci.mk.
rm -rf "$OUT"
mkdir -p "$OUT"
found=0
for f in $(find "$SDK_DIR/bin/packages" -type f -name "*$EXT" -size +0c | sort); do
	case "$(basename "$f")" in
		luci-theme-nightfall_*|luci-app-nightfall-monitor_*|nightfall-dns-observer_*|luci-i18n-nightfall-*)
			# GitHub Releases replaces '~' with '.' in asset names; normalize now
			# so published files always match SHA256SUMS and manifest.json.
			dst=$(basename "$f" | tr '~' '.')
			cp "$f" "$OUT/$dst"
			found=$((found + 1)) ;;
	esac
done
[ "$found" -gt 0 ] || die "Не найдены собранные пакеты $EXT в $SDK_DIR/bin/packages"

: > "$OUT/SHA256SUMS"
for f in $(ls "$OUT"/*"$EXT" | sort); do
	sum=$(sha256sum "$f")
	printf '%s  %s\n' "${sum%% *}" "$(basename "$f")" >> "$OUT/SHA256SUMS"
done
( cd "$OUT" && sha256sum -c SHA256SUMS ) || die 'Проверка SHA256SUMS не прошла'

printf '{\n  "format": "nightfall-packages-v1",\n  "version": "%s",\n  "target": "%s",\n  "built_at": "%s",\n  "packages": [' \
	"$VERSION" "$TARGET" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$OUT/manifest.json"
first=1
for f in $(ls "$OUT"/*"$EXT" | sort); do
	[ "$first" = 1 ] || printf ',' >> "$OUT/manifest.json"
	first=0
	printf '\n    "%s"' "$(basename "$f")" >> "$OUT/manifest.json"
done
printf '\n  ]\n}\n' >> "$OUT/manifest.json"

printf 'Готово: %s (%s пакетов, %s)\n' "$OUT" "$found" "$TARGET"
