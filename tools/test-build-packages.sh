#!/bin/sh
# Validate the output directory produced by build-packages.sh.
# No network, no SDK and no router access.
set -eu
SRC=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
OUT=${OUT:-$SRC/dist/packages}
TARGET=${TARGET:-24.10-x86_64}
case "$TARGET" in
	25.12-*) EXT=.apk ;;
	*) EXT=.ipk ;;
esac

[ -d "$OUT" ] || { echo "Нет каталога сборки: $OUT" >&2; exit 1; }
[ -s "$OUT/SHA256SUMS" ] || { echo "Нет SHA256SUMS в $OUT" >&2; exit 1; }
[ -s "$OUT/manifest.json" ] || { echo "Нет manifest.json в $OUT" >&2; exit 1; }

( cd "$OUT" && sha256sum -c SHA256SUMS ) || { echo "SHA256SUMS не совпал" >&2; exit 1; }

for token in '"format": "nightfall-packages-v1"' '"target":' '"packages":'; do
	grep -Fq "$token" "$OUT/manifest.json" || { echo "В manifest.json нет $token" >&2; exit 1; }
done

count=0
for req in luci-theme-nightfall luci-app-nightfall-monitor nightfall-dns-observer; do
	hit=$(find "$OUT" -maxdepth 1 -type f -name "${req}_*${EXT}" -size +0c | head -n1)
	[ -n "$hit" ] || { echo "Нет пакета $req ($EXT)" >&2; exit 1; }
	count=$((count + 1))
done
if find "$OUT" -maxdepth 1 -type f -name '*~*' | grep -q .; then
	echo "В именах файлов есть '~', который заменяется GitHub Releases" >&2
	exit 1
fi
printf 'Пакетный набор проверен: %s обязательных пакетов, SHA256SUMS и manifest.json корректны.\n' "$count"

# CI загружает SDK один раз в кэш Actions; сборка показывает ход работы.
grep -Fq 'actions/cache@' "$SRC/.github/workflows/build.yml" || { echo "В build.yml нет кэша SDK" >&2; exit 1; }
grep -Fq 'SDK_CACHE:' "$SRC/.github/workflows/build.yml" || { echo "В build.yml не передан SDK_CACHE" >&2; exit 1; }
for token in 'SDK_CACHE' 'SDK_SHA=' 'SDK_MIRROR=' 'run_bar' '--progress-bar' 'sha256sum -c -'; do
	grep -Fq -e "$token" "$SRC/build-packages.sh" || { echo "В build-packages.sh нет '$token'" >&2; exit 1; }
done
